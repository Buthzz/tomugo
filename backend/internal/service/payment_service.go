// Layanan bisnis pembayaran online Duitku (Inquiry, Callback, Status)
package service

import (
	"context"
	"fmt"
	"strconv"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/infrastructure/payment"
	"tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

// PaymentService mendefinisikan interface bisnis untuk transaksi pembayaran online.
type PaymentService interface {
	CreateInvoice(ctx context.Context, req request.CreateInvoiceRequest) (*response.CreateInvoiceResponse, error)
	ProcessCallback(ctx context.Context, payload request.DuitkuCallbackPayload) error
	CheckStatus(ctx context.Context, merchantOrderId string) (*response.CheckStatusResponse, error)
	VerifyOrderPayment(ctx context.Context, orderID uuid.UUID, confirmSandbox ...bool) (*response.CheckStatusResponse, error)
	VerifyOrderPaymentForCaller(ctx context.Context, orderID uuid.UUID, callerID uuid.UUID, callerRole entity.UserRole, confirmSandbox ...bool) (*response.CheckStatusResponse, error)
	GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error)
}

type paymentServiceImpl struct {
	duitkuClient payment.DuitkuClient
	orderRepo    repository.OrderRepository
	stockRepo    repository.StockRepository
}

// NewPaymentService membuat instance PaymentService baru.
func NewPaymentService(client payment.DuitkuClient, orderRepo repository.OrderRepository, stockRepo repository.StockRepository) PaymentService {
	return &paymentServiceImpl{
		duitkuClient: client,
		orderRepo:    orderRepo,
		stockRepo:    stockRepo,
	}
}

// CreateInvoice memvalidasi data dan memanggil API pembuatan invoice Duitku.
func (s *paymentServiceImpl) CreateInvoice(ctx context.Context, req request.CreateInvoiceRequest) (*response.CreateInvoiceResponse, error) {
	if req.PaymentAmount < 1000 {
		return nil, errors.BadRequest(errors.ErrCodeInvalidRequest, "nominal pembayaran minimal adalah Rp 1.000")
	}
	if req.MerchantOrderId == "" {
		return nil, errors.BadRequest(errors.ErrCodeInvalidRequest, "merchantOrderId wajib diisi")
	}

	logger.Info("membuat invoice Duitku baru",
		"orderId", req.MerchantOrderId,
		"amount", req.PaymentAmount,
		"method", req.PaymentMethod,
	)

	resp, err := s.duitkuClient.CreateInvoice(ctx, req)
	if err != nil {
		return nil, err
	}

	// Update metode pembayaran dan referensi invoice Duitku di data pesanan jika tersedia
	if s.orderRepo != nil && resp != nil {
		var orderID uuid.UUID
		if id, pErr := uuid.Parse(req.MerchantOrderId); pErr == nil {
			orderID = id
		} else if ord, oErr := s.orderRepo.FindByOrderNumber(ctx, req.MerchantOrderId); oErr == nil && ord != nil {
			orderID = ord.ID
		}
		if orderID != uuid.Nil {
			_ = s.orderRepo.UpdatePaymentInfo(ctx, orderID, req.PaymentMethod, resp.Reference)
		}
	}

	return resp, nil
}

// ProcessCallback memproses webhook notifikasi dari Duitku dengan verifikasi keamanan ketat.
func (s *paymentServiceImpl) ProcessCallback(ctx context.Context, payload request.DuitkuCallbackPayload) error {
	logger.Info("menerima notifikasi callback Duitku",
		"orderId", payload.MerchantOrderId,
		"resultCode", payload.ResultCode,
		"amount", payload.Amount,
		"reference", payload.Reference,
	)

	// 1. Verifikasi tanda tangan digital (signature) & merchant code
	if err := s.duitkuClient.ValidateCallback(payload); err != nil {
		logger.Warn("verifikasi webhook Duitku gagal",
			"orderId", payload.MerchantOrderId,
			"error", err,
		)
		return err
	}

	// 2. Evaluasi status transaksi dan mutasi status pesanan di basis data
	if s.orderRepo != nil {
		var order *entity.Order
		if orderUUID, parseErr := uuid.Parse(payload.MerchantOrderId); parseErr == nil {
			order, _ = s.orderRepo.FindByID(ctx, orderUUID)
		}
		if order == nil {
			order, _ = s.orderRepo.FindByOrderNumber(ctx, payload.MerchantOrderId)
		}

		if order != nil {
			switch payload.ResultCode {
			case "00":
				// Transaksi Berhasil (Settlement/Paid) -> Otomatis mutasi status ke 'paid' (PPL-20 / TMG-62)
				if order.Status == entity.OrderStatusPendingPayment {
					note := fmt.Sprintf("Pembayaran online terverifikasi otomatis via Duitku (Ref: %s)", payload.Reference)
					if err := s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusPaid, note); err != nil {
						logger.Error("gagal memutakhirkan status pesanan ke paid", "orderId", order.ID, "err", err)
					} else {
						logger.Info("status pesanan berhasil dimutakhirkan ke paid otomatis", "orderId", order.ID, "orderNumber", order.OrderNumber)
					}
					_ = s.orderRepo.UpdatePaymentInfo(ctx, order.ID, payload.PaymentCode, payload.Reference)
				}
			case "01":
				// Transaksi Pending
				logger.Info("pembayaran Duitku dalam status pending",
					"orderId", payload.MerchantOrderId,
				)
			default:
				// Transaksi Gagal atau Kedaluwarsa (02/03) -> Batalkan pesanan dan kembalikan stok secara atomik (TMG-63)
				if order.Status == entity.OrderStatusPendingPayment {
					note := fmt.Sprintf("Pembayaran online gagal/kedaluwarsa (kode: %s)", payload.ResultCode)
					if err := s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusCancelled, note); err != nil {
						logger.Error("gagal memutakhirkan status pesanan ke cancelled", "orderId", order.ID, "err", err)
					}

					// Pengembalian stok atomik (Atomic Stock Rollback)
					if s.stockRepo != nil && len(order.Items) > 0 {
						for _, it := range order.Items {
							mov := &entity.StockMovement{
								ID:            uuid.New(),
								ProductID:     it.ProductID,
								Type:          entity.MovementTypeIn,
								Quantity:      it.Quantity,
								ReferenceType: "order_cancellation",
								ReferenceID:   &order.ID,
								Notes:         fmt.Sprintf("Rollback stok pembayaran gagal Duitku No: %s", order.OrderNumber),
								CreatedAt:     time.Now(),
							}
							_ = s.stockRepo.AddStockAtomic(ctx, it.ProductID, it.Quantity, mov)
						}
						logger.Info("stok pesanan berhasil di-rollback secara atomik", "orderNumber", order.OrderNumber)
					}
				}
			}
		} else {
			logger.Warn("pesanan tidak ditemukan untuk callback Duitku", "orderId", payload.MerchantOrderId)
		}
	}

	return nil
}

// CheckStatus memeriksa status terkini pesanan ke server Duitku.
func (s *paymentServiceImpl) CheckStatus(ctx context.Context, merchantOrderId string) (*response.CheckStatusResponse, error) {
	if merchantOrderId == "" {
		return nil, errors.BadRequest(errors.ErrCodeInvalidRequest, "merchantOrderId tidak boleh kosong")
	}
	return s.duitkuClient.CheckTransactionStatus(ctx, merchantOrderId)
}

// VerifyOrderPayment melakukan verifikasi pembayaran pesanan ke Duitku atau konfirmasi Sandbox (khusus non-production) dan memutasi status pesanan.
func (s *paymentServiceImpl) VerifyOrderPayment(ctx context.Context, orderID uuid.UUID, confirmSandbox ...bool) (*response.CheckStatusResponse, error) {
	wantSandboxConfirm := len(confirmSandbox) > 0 && confirmSandbox[0]
	return s.verifyOrderPaymentInternal(ctx, orderID, nil, "", wantSandboxConfirm)
}

// VerifyOrderPaymentForCaller mengeksekusi verifikasi/konfirmasi pembayaran dengan penegakan kepemilikan pesanan (BOLA/RBAC).
func (s *paymentServiceImpl) VerifyOrderPaymentForCaller(ctx context.Context, orderID uuid.UUID, callerID uuid.UUID, callerRole entity.UserRole, confirmSandbox ...bool) (*response.CheckStatusResponse, error) {
	wantSandboxConfirm := len(confirmSandbox) > 0 && confirmSandbox[0]
	return s.verifyOrderPaymentInternal(ctx, orderID, &callerID, callerRole, wantSandboxConfirm)
}

func (s *paymentServiceImpl) verifyOrderPaymentInternal(ctx context.Context, orderID uuid.UUID, callerID *uuid.UUID, callerRole entity.UserRole, wantSandboxConfirm bool) (*response.CheckStatusResponse, error) {
	if s.orderRepo == nil {
		return nil, errors.Internal(errors.ErrCodeDatabaseError, "repositori pesanan belum tersedia", nil)
	}
	order, err := s.orderRepo.FindByID(ctx, orderID)
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeDatabaseError, "gagal mengambil data pesanan", err)
	}
	if order == nil {
		return nil, errors.NotFound(errors.ErrCodeOrderNotFound, "pesanan tidak ditemukan")
	}

	if callerID != nil {
		normRole := entity.NormalizeRole(callerRole)
		if normRole != entity.RolePemilik && normRole != entity.RoleKasir && order.BuyerID != *callerID {
			return nil, errors.Forbidden(errors.ErrCodeOrderAccessForbidden, "anda tidak memiliki izin untuk memverifikasi pembayaran pesanan ini")
		}
	}

	merchantOrderID := order.OrderNumber
	if merchantOrderID == "" {
		merchantOrderID = order.ID.String()
	}

	// Idempotensi: pesanan yang sudah terbayar atau diproses lanjut langsung mengembalikan status sukses.
	switch order.Status {
	case entity.OrderStatusPaid,
		entity.OrderStatusProcessing,
		entity.OrderStatusShipped,
		entity.OrderStatusDelivered:
		return &response.CheckStatusResponse{
			MerchantOrderId: merchantOrderID,
			Reference:       order.PaymentRef,
			Amount:          strconv.FormatInt(order.TotalAmount, 10),
			StatusCode:      "00",
			StatusMessage:   "SUCCESS",
		}, nil
	}

	if wantSandboxConfirm {
		if s.duitkuClient == nil || s.duitkuClient.Env() == "production" {
			return nil, errors.Forbidden(errors.ErrCodeForbidden, "konfirmasi pembayaran sandbox tidak diizinkan pada mode produksi")
		}
		if order.Status != entity.OrderStatusPendingPayment {
			return nil, errors.BadRequest(errors.ErrCodeInvalidOrderTransition, fmt.Sprintf("pesanan dengan status '%s' tidak dapat dikonfirmasi lunas", order.Status))
		}

		ref := order.PaymentRef
		if ref == "" {
			ref = fmt.Sprintf("SBX-%s", merchantOrderID)
		}
		note := fmt.Sprintf("Pembayaran dikonfirmasi melalui Duitku Sandbox (Ref: %s)", ref)
		if err := s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusPaid, note); err != nil {
			return nil, errors.Internal(errors.ErrCodeDatabaseError, "gagal memperbarui status pembayaran pesanan", err)
		}
		if ref != "" && ref != order.PaymentRef {
			if err := s.orderRepo.UpdatePaymentInfo(ctx, order.ID, order.PaymentMethod, ref); err != nil {
				logger.Warn("gagal menyimpan referensi sandbox ke pesanan", "order_id", order.ID.String(), "error", err)
			}
		}

		return &response.CheckStatusResponse{
			MerchantOrderId: merchantOrderID,
			Reference:       ref,
			Amount:          strconv.FormatInt(order.TotalAmount, 10),
			StatusCode:      "00",
			StatusMessage:   "SUCCESS",
		}, nil
	}

	statusResp, err := s.duitkuClient.CheckTransactionStatus(ctx, merchantOrderID)
	if err != nil {
		return nil, err
	}

	if statusResp != nil && order.Status == entity.OrderStatusPendingPayment {
		switch statusResp.StatusCode {
		case "00":
			note := fmt.Sprintf("Pembayaran terverifikasi via CheckStatus fallback (Ref: %s)", statusResp.Reference)
			if err := s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusPaid, note); err != nil {
				return nil, errors.Internal(errors.ErrCodeDatabaseError, "gagal memperbarui status pembayaran pesanan", err)
			}
			if statusResp.Reference != "" {
				_ = s.orderRepo.UpdatePaymentInfo(ctx, order.ID, order.PaymentMethod, statusResp.Reference)
			}
		case "02", "03":
			note := fmt.Sprintf("Pembayaran gagal/kedaluwarsa via CheckStatus fallback (kode: %s)", statusResp.StatusCode)
			_ = s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusCancelled, note)
			if s.stockRepo != nil {
				for _, it := range order.Items {
					mov := &entity.StockMovement{
						ID:            uuid.New(),
						ProductID:     it.ProductID,
						Type:          entity.MovementTypeIn,
						Quantity:      it.Quantity,
						ReferenceType: "order_cancellation",
						ReferenceID:   &order.ID,
						Notes:         fmt.Sprintf("Rollback stok pembayaran gagal/expired No: %s", order.OrderNumber),
						CreatedAt:     time.Now(),
					}
					_ = s.stockRepo.AddStockAtomic(ctx, it.ProductID, it.Quantity, mov)
				}
			}
		}
	}

	return statusResp, nil
}

// GetPaymentMethods mengambil saluran pembayaran yang aktif untuk nominal tertentu.
func (s *paymentServiceImpl) GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error) {
	if amount <= 0 {
		amount = 10000
	}
	return s.duitkuClient.GetPaymentMethods(ctx, amount)
}
