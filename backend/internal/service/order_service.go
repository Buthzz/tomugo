// Implementasi use case / service pesanan online dan manajemen status (TMG-58, TMG-59)
package service

import (
	"context"
	"fmt"
	"math"
	"math/rand"
	"strings"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

type orderService struct {
	orderRepo       repository.OrderRepository
	productRepo     repository.ProductRepository
	stockRepo       repository.StockRepository
	userRepo        repository.UserRepository
	shippingUsecase usecase.ShippingUsecase
}

// NewOrderService membuat instance baru service manajemen pesanan online.
func NewOrderService(
	orderRepo repository.OrderRepository,
	productRepo repository.ProductRepository,
	stockRepo repository.StockRepository,
	userRepo repository.UserRepository,
) usecase.OrderUsecase {
	return &orderService{
		orderRepo:   orderRepo,
		productRepo: productRepo,
		stockRepo:   stockRepo,
		userRepo:    userRepo,
	}
}

// NewOrderServiceWithShipping membuat service pesanan dengan integrasi verifikasi tarif & kuotasi Biteship (TMG-74).
func NewOrderServiceWithShipping(
	orderRepo repository.OrderRepository,
	productRepo repository.ProductRepository,
	stockRepo repository.StockRepository,
	userRepo repository.UserRepository,
	shippingUsecase usecase.ShippingUsecase,
) usecase.OrderUsecase {
	return &orderService{
		orderRepo:       orderRepo,
		productRepo:     productRepo,
		stockRepo:       stockRepo,
		userRepo:        userRepo,
		shippingUsecase: shippingUsecase,
	}
}

// CreateOrder memproses pembuatan pesanan baru oleh pembeli, memotong stok secara atomik, dan menerbitkan nomor pesanan unik.
func (s *orderService) CreateOrder(ctx context.Context, buyerID uuid.UUID, req request.CreateOrderRequest) (*entity.Order, error) {
	if len(req.Items) == 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeEmptyCart, "keranjang pesanan tidak boleh kosong")
	}

	// Validasi alamat jika metode pengantaran memerlukan alamat (PPL-17)
	if req.DeliveryType == entity.DeliveryTypeStoreDelivery || req.DeliveryType == entity.DeliveryTypeCourier {
		if strings.TrimSpace(req.ShippingAddress) == "" {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "alamat pengantaran wajib diisi untuk layanan antar")
		}
	}

	// Ambil data profil pembeli untuk snapshot kontak & validasi wajib nomor telepon penerima
	buyerName := strings.TrimSpace(req.BuyerName)
	buyerPhone := normalizePhoneDigits(req.BuyerPhone)
	buyerEmail := ""
	var fetchedUser *entity.User
	if s.userRepo != nil {
		user, err := s.userRepo.FindByID(ctx, buyerID)
		if err == nil && user != nil {
			fetchedUser = user
			if buyerName == "" {
				buyerName = strings.TrimSpace(user.Name)
			}
			if buyerPhone == "" {
				buyerPhone = normalizePhoneDigits(user.Phone)
			}
			buyerEmail = user.Email
		}
	}
	if buyerName == "" {
		buyerName = "Pelanggan"
	}

	digitCount := len(strings.TrimPrefix(buyerPhone, "+"))
	if buyerPhone == "" || digitCount < 10 || digitCount > 15 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "nomor telepon penerima wajib diisi dengan benar (10-15 digit)")
	}

	// Sinkronkan nomor telepon ke profil pengguna bila sebelumnya masih kosong agar JOIN orders->users konsisten
	if fetchedUser != nil && strings.TrimSpace(fetchedUser.Phone) == "" && s.userRepo != nil {
		fetchedUser.Phone = buyerPhone
		_ = s.userRepo.Update(ctx, fetchedUser)
	}

	orderID := uuid.New()
	now := time.Now()
	orderNumber := fmt.Sprintf("ORD-%s-%04d", now.Format("20060102150405"), rand.Intn(10000))

	var orderItems []entity.OrderItem
	var subtotal int64 = 0
	var totalWeightGram int = 0

	// Validasi seluruh produk dan ketersediaan stok
	for _, it := range req.Items {
		prod, err := s.productRepo.FindByID(ctx, it.ProductID)
		if err != nil {
			return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data produk", err)
		}
		if prod == nil {
			return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, fmt.Sprintf("produk dengan ID %s tidak ditemukan", it.ProductID))
		}
		if !prod.IsActive {
			return nil, appErrors.BadRequest(appErrors.ErrCodeProductInvalidInput, fmt.Sprintf("produk '%s' sedang tidak aktif / tidak dijual", prod.Name))
		}
		if prod.Stock < it.Quantity {
			return nil, appErrors.BadRequest(
				appErrors.ErrCodeInsufficientStock,
				fmt.Sprintf("stok untuk produk '%s' tidak mencukupi (sisa: %d, diminta: %d)", prod.Name, prod.Stock, it.Quantity),
			)
		}

		w, _, _, _ := prod.EffectiveDimensions()
		totalWeightGram += w * it.Quantity

		itemSubtotal := int64(prod.SellPrice) * int64(it.Quantity)
		subtotal += itemSubtotal

		orderItems = append(orderItems, entity.OrderItem{
			ID:                uuid.New(),
			OrderID:           orderID,
			ProductID:         prod.ID,
			ProductName:       prod.Name,
			ProductUnit:       prod.Unit,
			Quantity:          it.Quantity,
			UnitPrice:         int64(prod.SellPrice),
			CostPriceSnapshot: int64(math.Round(prod.BuyPrice)),
			Subtotal:          itemSubtotal,
		})
	}

	// Hitung & verifikasi biaya pengantaran (Zero-Trust Payload TMG-74)
	var shippingCost int64 = 0
	var resolvedQuote *entity.RateQuote
	if s.shippingUsecase != nil {
		var shipErr error
		resolvedQuote, shippingCost, shipErr = s.shippingUsecase.ResolveCheckoutShipping(ctx, req, totalWeightGram)
		if shipErr != nil {
			return nil, shipErr
		}
	} else {
		if req.ClientShippingCost != nil {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "nominal ongkos kirim tidak boleh dikirim langsung oleh klien")
		}
		switch req.DeliveryType {
		case entity.DeliveryTypePickup:
			shippingCost = 0
		case entity.DeliveryTypeStoreDelivery:
			shippingCost = 0 // Gratis antar satu desa sesuai konfirmasi wawancara pemilik toko (Q20 / TMG-113)
		case entity.DeliveryTypeCourier:
			if entity.RequiresCoordinatesService(req.CourierServiceCode) &&
				(req.DestinationLatitude == 0 || req.DestinationLongitude == 0) {
				return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "layanan kurir instant/same_day wajib menyertakan koordinat lokasi tujuan (latitude & longitude)")
			}
			shippingCost = 10000 // Tarif flat kurir luar desa sesuai spike TMG-112
		}
	}

	totalAmount := subtotal + shippingCost

	// Potong stok produk secara atomik & rekam mutasi reservasi pesanan
	if s.stockRepo != nil {
		for _, it := range orderItems {
			mov := &entity.StockMovement{
				ID:            uuid.New(),
				ProductID:     it.ProductID,
				Type:          entity.MovementTypeOut,
				Quantity:      it.Quantity,
				ReferenceType: "order",
				ReferenceID:   &orderID,
				Notes:         fmt.Sprintf("Pemesanan daring No: %s", orderNumber),
				CreatedBy:     buyerID,
				CreatedAt:     now,
			}
			if err := s.stockRepo.DeductStockAtomic(ctx, it.ProductID, it.Quantity, mov); err != nil {
				return nil, appErrors.BadRequest(appErrors.ErrCodeInsufficientStock, fmt.Sprintf("gagal mereservasi stok produk: %v", err))
			}
		}
	}

	courierCode := strings.TrimSpace(req.CourierCode)
	courierServiceCode := strings.TrimSpace(req.CourierServiceCode)
	courierName := ""
	rateQuoteID := strings.TrimSpace(req.RateQuoteID)
	destinationPostal := strings.TrimSpace(req.DestinationPostalCode)
	if resolvedQuote != nil {
		if courierCode == "" {
			courierCode = resolvedQuote.CourierCode
		}
		if courierServiceCode == "" {
			courierServiceCode = resolvedQuote.CourierServiceCode
		}
		if destinationPostal == "" {
			destinationPostal = resolvedQuote.DestinationPostalCode
		}
		courierName = resolvedQuote.CourierName
	}

	order := entity.Order{
		ID:                    orderID,
		OrderNumber:           orderNumber,
		BuyerID:               buyerID,
		BuyerName:             buyerName,
		BuyerPhone:            buyerPhone,
		BuyerEmail:            buyerEmail,
		Status:                entity.OrderStatusPendingPayment,
		DeliveryType:          req.DeliveryType,
		ShippingAddress:       req.ShippingAddress,
		DestinationPostalCode: destinationPostal,
		DestinationDistrict:   req.DestinationDistrict,
		DestinationLatitude:   req.DestinationLatitude,
		DestinationLongitude:  req.DestinationLongitude,
		CourierCode:           courierCode,
		CourierServiceCode:    courierServiceCode,
		CourierName:           courierName,
		RateQuoteID:           rateQuoteID,
		Subtotal:              subtotal,
		ShippingCost:          shippingCost,
		TotalAmount:           totalAmount,
		PaymentMethod:         strings.TrimSpace(req.PaymentMethod),
		Notes:                 req.Notes,
		Items:                 orderItems,
		CreatedAt:             now,
		UpdatedAt:             now,
	}

	if err := s.orderRepo.Create(ctx, &order); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan data pesanan", err)
	}

	return &order, nil
}

func normalizePhoneDigits(raw string) string {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" {
		return ""
	}
	hasPlus := strings.HasPrefix(trimmed, "+")
	var b strings.Builder
	for _, r := range trimmed {
		if r >= '0' && r <= '9' {
			b.WriteRune(r)
		}
	}
	digits := b.String()
	if digits == "" {
		return ""
	}
	if hasPlus {
		return "+" + digits
	}
	return digits
}

// GetOrderByID mengambil detail pesanan dengan penegakan isolasi hak akses peran (PPL-14 Kriteria 3).
func (s *orderService) GetOrderByID(ctx context.Context, id uuid.UUID, userID uuid.UUID, userRole entity.UserRole) (*entity.Order, error) {
	order, err := s.orderRepo.FindByID(ctx, id)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil detail pesanan", err)
	}
	if order == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeOrderNotFound, "pesanan tidak ditemukan")
	}

	// Pembeli dan peran non-staf hanya diizinkan melihat pesanan miliknya sendiri (PPL-14 Kriteria 3)
	normRole := entity.NormalizeRole(userRole)
	if normRole != entity.RolePemilik && normRole != entity.RoleKasir && order.BuyerID != userID {
		return nil, appErrors.Forbidden(appErrors.ErrCodeOrderAccessForbidden, "anda tidak memiliki hak akses untuk melihat pesanan ini")
	}

	return order, nil
}

// ListBuyerOrders menyajikan riwayat belanja pembeli terurut dari yang terbaru (PPL-14, PPL-15).
func (s *orderService) ListBuyerOrders(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]response.OrderSummaryResponse, *pkgResponse.MetaPagination, error) {
	orders, total, err := s.orderRepo.FindAllByBuyer(ctx, buyerID, filter)
	if err != nil {
		return nil, nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil riwayat pesanan pembeli", err)
	}

	summaries := make([]response.OrderSummaryResponse, len(orders))
	for i := range orders {
		summaries[i] = response.FromOrderEntityToSummary(&orders[i])
	}

	meta := pkgResponse.CalculatePagination(filter.Page, filter.Limit, total)
	return summaries, &meta, nil
}

// ListStoreOrders menyajikan daftar pesanan masuk toko untuk Kasir dan filter khusus daftar "Perlu Diantar" desa (PPL-16, PPL-17).
func (s *orderService) ListStoreOrders(ctx context.Context, filter request.StoreOrderFilter) ([]response.StoreOrderSummaryResponse, *pkgResponse.MetaPagination, error) {
	orders, total, err := s.orderRepo.FindAllForStore(ctx, filter)
	if err != nil {
		return nil, nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar pesanan toko", err)
	}

	summaries := make([]response.StoreOrderSummaryResponse, len(orders))
	for i := range orders {
		summaries[i] = response.FromOrderEntityToStoreSummary(&orders[i])
	}

	meta := pkgResponse.CalculatePagination(filter.Page, filter.Limit, total)
	return summaries, &meta, nil
}

// UpdateOrderStatus memproses pembaruan status pesanan sesuai matriks otorisasi state machine TMG-63 dan rollback stok jika batal.
func (s *orderService) UpdateOrderStatus(ctx context.Context, orderID uuid.UUID, req request.UpdateOrderStatusRequest, updatedBy uuid.UUID, userRole entity.UserRole) (*entity.Order, error) {
	order, err := s.orderRepo.FindByID(ctx, orderID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memuat pesanan untuk update status", err)
	}
	if order == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeOrderNotFound, "pesanan tidak ditemukan")
	}

	// Validasi transisi status berdasarkan state machine TMG-63
	if !order.Status.CanTransitionTo(req.Status, userRole) {
		return nil, appErrors.BadRequest(
			appErrors.ErrCodeInvalidOrderTransition,
			fmt.Sprintf("perubahan status dari '%s' ke '%s' tidak diizinkan untuk peran pengguna ini", order.Status.StatusLabel(), req.Status.StatusLabel()),
		)
	}

	// Jika pesanan bertransisi ke batal (cancelled), eksekusi pengembalian stok atomik (Atomic Stock Rollback)
	if req.Status == entity.OrderStatusCancelled && s.stockRepo != nil {
		for _, it := range order.Items {
			mov := &entity.StockMovement{
				ID:            uuid.New(),
				ProductID:     it.ProductID,
				Type:          entity.MovementTypeIn,
				Quantity:      it.Quantity,
				ReferenceType: "order_cancellation",
				ReferenceID:   &orderID,
				Notes:         fmt.Sprintf("Rollback stok pembatalan pesanan No: %s", order.OrderNumber),
				CreatedBy:     updatedBy,
				CreatedAt:     time.Now(),
			}
			_ = s.stockRepo.AddStockAtomic(ctx, it.ProductID, it.Quantity, mov)
		}
	}

	if err := s.orderRepo.UpdateStatus(ctx, orderID, req.Status, req.Notes); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui status pesanan", err)
	}

	order.Status = req.Status
	if req.Notes != "" {
		order.Notes = req.Notes
	}

	return order, nil
}
