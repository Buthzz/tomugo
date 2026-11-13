// Layanan bisnis pembayaran online Duitku (Inquiry, Callback, Status)
package service

import (
	"context"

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
	GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error)
}

type paymentServiceImpl struct {
	duitkuClient payment.DuitkuClient
}

// NewPaymentService membuat instance PaymentService baru.
func NewPaymentService(client payment.DuitkuClient) PaymentService {
	return &paymentServiceImpl{
		duitkuClient: client,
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

	return s.duitkuClient.CreateInvoice(ctx, req)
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

	// 2. Evaluasi status transaksi
	switch payload.ResultCode {
	case "00":
		// Transaksi Berhasil (Settlement/Paid)
		logger.Info("pembayaran berhasil dikonfirmasi oleh Duitku",
			"orderId", payload.MerchantOrderId,
			"reference", payload.Reference,
			"amount", payload.Amount,
		)
		// Di sini logika update status pesanan / transaksi ke database
	case "01":
		// Transaksi Pending
		logger.Info("pembayaran Duitku dalam status pending",
			"orderId", payload.MerchantOrderId,
		)
	default:
		// Transaksi Gagal / Expired
		logger.Warn("pembayaran Duitku gagal atau kedaluwarsa",
			"orderId", payload.MerchantOrderId,
			"resultCode", payload.ResultCode,
		)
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

// GetPaymentMethods mengambil saluran pembayaran yang aktif untuk nominal tertentu.
func (s *paymentServiceImpl) GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error) {
	if amount <= 0 {
		amount = 10000
	}
	return s.duitkuClient.GetPaymentMethods(ctx, amount)
}
