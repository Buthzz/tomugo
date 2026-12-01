// Layanan bisnis pengiriman lokal desa vs agregator kurir Biteship dengan anti-spoofing kuotasi & out-of-order webhook (TMG-74)
package service

import (
	"context"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/infrastructure/cache"
	"tomugo/backend/internal/infrastructure/shipping"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

type shippingService struct {
	biteshipClient shipping.BiteshipClient
	quoteStore     cache.RateQuoteStore
	productRepo    repository.ProductRepository
	orderRepo      repository.OrderRepository
	storeRepo      repository.StoreRepository
}

// NewShippingService membuat instance ShippingUsecase baru.
func NewShippingService(
	biteshipClient shipping.BiteshipClient,
	quoteStore cache.RateQuoteStore,
	productRepo repository.ProductRepository,
	orderRepo repository.OrderRepository,
	storeRepo repository.StoreRepository,
) usecase.ShippingUsecase {
	if quoteStore == nil {
		quoteStore = cache.NewRateQuoteStore()
	}
	return &shippingService{
		biteshipClient: biteshipClient,
		quoteStore:     quoteStore,
		productRepo:    productRepo,
		orderRepo:      orderRepo,
		storeRepo:      storeRepo,
	}
}

// CalculateRates menghitung opsi pengiriman (ambil toko / kurir toko desa gratis / Biteship luar desa) dan menyimpan rate_quote_id di store TTL.
func (s *shippingService) CalculateRates(ctx context.Context, req request.CalculateShippingRatesRequest) (*response.CalculateShippingRatesResponse, error) {
	if len(req.Items) == 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "item belanja wajib diisi untuk menghitung ongkos kirim")
	}

	items := make([]shipping.BiteshipItem, 0, len(req.Items))
	totalWeightGram := 0

	for _, it := range req.Items {
		if it.Quantity <= 0 {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kuantitas barang harus lebih dari 0")
		}
		var prod *entity.Product
		if s.productRepo != nil {
			var err error
			prod, err = s.productRepo.FindByID(ctx, it.ProductID)
			if err != nil {
				return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa dimensi produk", err)
			}
			if prod == nil {
				return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, fmt.Sprintf("produk %s tidak ditemukan", it.ProductID))
			}
		}
		weight, length, width, height := 500, 15, 12, 8
		name := "Produk Toko"
		var value int64 = 10000
		if prod != nil {
			weight, length, width, height = prod.EffectiveDimensions()
			name = prod.Name
			value = int64(prod.SellPrice)
		}
		totalWeightGram += weight * it.Quantity
		items = append(items, shipping.BiteshipItem{
			Name:     name,
			Value:    value,
			Quantity: it.Quantity,
			Weight:   weight,
			Length:   length,
			Width:    width,
			Height:   height,
		})
	}

	originPostal := entity.DefaultOriginPostalCode
	if s.biteshipClient != nil && strings.TrimSpace(s.biteshipClient.OriginPostalCode()) != "" {
		originPostal = s.biteshipClient.OriginPostalCode()
	}

	isInVillage := entity.IsInStoreVillage(originPostal, req.DestinationPostalCode, req.DestinationDistrict, req.DestinationAddress)

	options := make([]response.ShippingOptionResponse, 0)

	// 1. Opsi Ambil di Toko selalu tersedia (Rp 0)
	pickupQuoteID := "pickup-free"
	s.quoteStore.SaveQuote(entity.RateQuote{
		QuoteID:               pickupQuoteID,
		DeliveryType:          string(entity.DeliveryTypePickup),
		CourierCode:           "pickup",
		CourierServiceCode:    "pickup",
		CourierName:           "Ambil di Toko",
		ServiceName:           "Ambil Sendiri di Toko",
		Price:                 0,
		OriginPostalCode:      originPostal,
		DestinationPostalCode: req.DestinationPostalCode,
		TotalWeightGram:       totalWeightGram,
		ExpiresAt:             time.Now().Add(30 * time.Minute),
	})
	options = append(options, response.ShippingOptionResponse{
		ID:                 pickupQuoteID,
		DeliveryType:       string(entity.DeliveryTypePickup),
		Title:              "Ambil di Toko",
		CourierName:        "Toko TOMUGO",
		CourierServiceName: "Ambil di Toko",
		CourierCode:        "pickup",
		CourierServiceCode: "pickup",
		RateQuoteID:        pickupQuoteID,
		Duration:           "Siap dalam 30 menit",
		Description:        "Ambil langsung pesanan di kasir toko tanpa ongkos kirim",
		Price:              0,
		Cost:               0,
		FormattedPrice:     "Rp 0",
		IsReachable:        true,
	})

	// 2. Opsi Kurir Toko dalam satu desa (Rp 0 jika berada dalam satu desa)
	storeDelQuoteID := "store-delivery-" + uuid.NewString()[:8]
	if isInVillage {
		s.quoteStore.SaveQuote(entity.RateQuote{
			QuoteID:               storeDelQuoteID,
			DeliveryType:          string(entity.DeliveryTypeStoreDelivery),
			CourierCode:           "store_courier",
			CourierServiceCode:    "village_free",
			CourierName:           "Kurir Toko TOMUGO",
			ServiceName:           "Antar Kurir Toko (Satu Desa)",
			Price:                 0,
			OriginPostalCode:      originPostal,
			DestinationPostalCode: req.DestinationPostalCode,
			TotalWeightGram:       totalWeightGram,
			ExpiresAt:             time.Now().Add(30 * time.Minute),
		})
	}
	options = append(options, response.ShippingOptionResponse{
		ID:                 "store_delivery",
		DeliveryType:       string(entity.DeliveryTypeStoreDelivery),
		Title:              "Antar Kurir Toko (Satu Desa)",
		CourierName:        "Kurir Toko TOMUGO",
		CourierServiceName: "Gratis Dalam Desa",
		CourierCode:        "store_courier",
		CourierServiceCode: "village_free",
		RateQuoteID:        storeDelQuoteID,
		Duration:           "1 - 2 jam",
		Description:        "Gratis ongkos kirim khusus alamat dalam satu desa toko",
		Price:              0,
		Cost:               0,
		FormattedPrice:     "Rp 0",
		IsReachable:        isInVillage,
	})

	// 3. Opsi Kurir Ekspedisi Biteship untuk luar desa (atau saat diminta kurir ekspedisi)
	var isFallback bool
	var defaultCourierCost int64
	if s.biteshipClient != nil && (!isInVillage || strings.EqualFold(req.DeliveryType, string(entity.DeliveryTypeCourier))) {
		origInt, _ := strconv.Atoi(originPostal)
		if origInt == 0 {
			origInt = 69112
		}
		destInt, _ := strconv.Atoi(strings.TrimSpace(req.DestinationPostalCode))
		if destInt == 0 && !isInVillage {
			destInt = 60111 // Fallback Surabaya jika kode pos belum diisi di sandbox
		}
		rateOpts, fb, err := s.biteshipClient.GetCourierRates(ctx, shipping.CourierRateQuery{
			OriginPostalCode:      origInt,
			DestinationPostalCode: destInt,
			DestinationLatitude:   req.DestinationLatitude,
			DestinationLongitude:  req.DestinationLongitude,
			Couriers:              req.Couriers,
			Items:                 items,
		})
		if err != nil {
			return nil, err
		}
		isFallback = fb
		for _, opt := range rateOpts {
			reqGPS := entity.RequiresCoordinatesService(opt.CourierServiceCode)
			if reqGPS && (req.DestinationLatitude == 0 || req.DestinationLongitude == 0) {
				// Kurir instant / same_day wajib koordinat GPS; tetap tandai tidak reachable bila koordinat kosong.
				options = append(options, response.ShippingOptionResponse{
					ID:                 opt.CourierCode + "-" + opt.CourierServiceCode,
					DeliveryType:       string(entity.DeliveryTypeCourier),
					Title:              fmt.Sprintf("%s %s", opt.CourierName, opt.CourierServiceName),
					CourierName:        opt.CourierName,
					CourierServiceName: opt.CourierServiceName,
					CourierCode:        opt.CourierCode,
					CourierServiceCode: opt.CourierServiceCode,
					RateQuoteID:        "",
					Duration:           opt.Duration,
					Description:        "Memerlukan titik GPS tujuan yang valid untuk layanan instant/same_day",
					Price:              opt.Price,
					Cost:               opt.Price,
					FormattedPrice:     response.FormatRupiah(opt.Price),
					IsReachable:        false,
					RequiresGPS:        true,
				})
				continue
			}

			quoteID := "quote-" + uuid.NewString()
			s.quoteStore.SaveQuote(entity.RateQuote{
				QuoteID:               quoteID,
				DeliveryType:          string(entity.DeliveryTypeCourier),
				CourierCode:           opt.CourierCode,
				CourierServiceCode:    opt.CourierServiceCode,
				CourierName:           opt.CourierName,
				ServiceName:           opt.CourierServiceName,
				Duration:              opt.Duration,
				Description:           opt.Description,
				Price:                 opt.Price,
				OriginPostalCode:      originPostal,
				DestinationPostalCode: req.DestinationPostalCode,
				TotalWeightGram:       totalWeightGram,
				RequiresCoordinates:   reqGPS,
				ExpiresAt:             time.Now().Add(15 * time.Minute),
			})
			if defaultCourierCost == 0 {
				defaultCourierCost = opt.Price
			}
			options = append(options, response.ShippingOptionResponse{
				ID:                 quoteID,
				DeliveryType:       string(entity.DeliveryTypeCourier),
				Title:              fmt.Sprintf("%s %s", opt.CourierName, opt.CourierServiceName),
				CourierName:        opt.CourierName,
				CourierServiceName: opt.CourierServiceName,
				CourierCode:        opt.CourierCode,
				CourierServiceCode: opt.CourierServiceCode,
				RateQuoteID:        quoteID,
				Duration:           opt.Duration,
				Description:        opt.Description,
				Price:              opt.Price,
				Cost:               opt.Price,
				FormattedPrice:     response.FormatRupiah(opt.Price),
				IsReachable:        true,
				RequiresGPS:        reqGPS,
			})
		}
	}

	notice := ""
	if isFallback {
		notice = "Menggunakan estimasi tarif sandbox sementara karena agregator kurir belum aktif atau sedang sibuk."
	}

	topShippingCost := int64(0)
	if !isInVillage && defaultCourierCost > 0 {
		topShippingCost = defaultCourierCost
	}

	return &response.CalculateShippingRatesResponse{
		IsReachable:      true,
		IsInVillage:      isInVillage,
		OriginPostalCode: originPostal,
		TotalWeightGram:  totalWeightGram,
		ShippingCost:     topShippingCost,
		Discount:         0,
		OtherFee:         0,
		IsFallback:       isFallback,
		Notice:           notice,
		Options:          options,
	}, nil
}

// ResolveCheckoutShipping memverifikasi rate_quote_id dan menerapkan aturan Zero-Trust & validasi GPS instant/same_day saat checkout.
func (s *shippingService) ResolveCheckoutShipping(ctx context.Context, req request.CreateOrderRequest, totalWeightGram int) (*entity.RateQuote, int64, error) {
	// Zero-Trust Payload: tolak jika klien mencoba mengirim nominal ongkir sendiri untuk memanipulasi tagihan.
	if req.ClientShippingCost != nil {
		return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "nominal ongkos kirim ditentukan oleh server dan tidak boleh dikirim manual")
	}

	switch req.DeliveryType {
	case entity.DeliveryTypePickup:
		return nil, 0, nil
	case entity.DeliveryTypeStoreDelivery:
		originPostal := entity.DefaultOriginPostalCode
		if s.biteshipClient != nil && strings.TrimSpace(s.biteshipClient.OriginPostalCode()) != "" {
			originPostal = s.biteshipClient.OriginPostalCode()
		}
		if strings.TrimSpace(req.DestinationPostalCode) != "" &&
			!entity.IsInStoreVillage(originPostal, req.DestinationPostalCode, req.DestinationDistrict, req.ShippingAddress) {
			return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "pengantaran kurir toko gratis hanya tersedia untuk alamat dalam satu desa dengan toko")
		}
		return nil, 0, nil
	case entity.DeliveryTypeCourier:
		if entity.RequiresCoordinatesService(req.CourierServiceCode) &&
			(req.DestinationLatitude == 0 || req.DestinationLongitude == 0) {
			return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "layanan kurir instant atau same_day wajib menyertakan koordinat lokasi tujuan (latitude & longitude)")
		}
		if strings.TrimSpace(req.RateQuoteID) != "" {
			quote, ok := s.quoteStore.GetQuote(strings.TrimSpace(req.RateQuoteID))
			if !ok {
				return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kuotasi tarif pengiriman tidak ditemukan atau sudah kedaluwarsa, silakan hitung ulang ongkos kirim")
			}
			if quote.RequiresCoordinates && (req.DestinationLatitude == 0 || req.DestinationLongitude == 0) {
				return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "layanan kurir instant/same_day wajib menyertakan koordinat tujuan non-zero")
			}
			if req.CourierCode != "" && quote.CourierCode != "" && !strings.EqualFold(req.CourierCode, quote.CourierCode) {
				return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kode kurir tidak cocok dengan kuotasi tarif pengiriman")
			}
			return quote, quote.Price, nil
		}
		// Fallback tarif terhitung server berbasis berat bila klien tidak mengirim rate_quote_id (kompatibilitas mundur)
		if totalWeightGram <= 0 {
			totalWeightGram = 500
		}
		kg := int64((totalWeightGram + 999) / 1000)
		if kg < 1 {
			kg = 1
		}
		return nil, 10000 * kg, nil
	default:
		return nil, 0, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "metode pengiriman tidak valid")
	}
}

// BookCourierShipment membooking resi pengiriman Biteship POST /v1/orders HANYA jika pesanan berstatus PAID atau PROCESSING.
func (s *shippingService) BookCourierShipment(ctx context.Context, orderID uuid.UUID, req request.BookCourierRequest) (*entity.Order, error) {
	if s.orderRepo == nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "repositori pesanan belum tersedia", nil)
	}
	order, err := s.orderRepo.FindByID(ctx, orderID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data pesanan", err)
	}
	if order == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeOrderNotFound, "pesanan tidak ditemukan")
	}
	if order.DeliveryType != entity.DeliveryTypeCourier {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidOrderStatus, "booking resi kurir Biteship hanya berlaku untuk pesanan dengan metode kurir ekspedisi")
	}
	// Aturan wajib TMG-74 #4: TIDAK BOLEH booking resi saat pending_payment!
	if order.Status != entity.OrderStatusPaid && order.Status != entity.OrderStatusProcessing {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidOrderTransition, "booking resi Biteship hanya boleh dilakukan setelah pembayaran lunas (status paid atau processing)")
	}
	if order.WaybillNumber != "" {
		return order, nil
	}

	courierCode := strings.TrimSpace(req.CourierCode)
	if courierCode == "" {
		courierCode = order.CourierCode
	}
	if courierCode == "" {
		courierCode = "jne"
	}
	serviceCode := strings.TrimSpace(req.CourierServiceCode)
	if serviceCode == "" {
		serviceCode = order.CourierServiceCode
	}
	if serviceCode == "" {
		serviceCode = "reg"
	}

	storeName, storePhone, storeAddr := "Toko TOMUGO", "081234567890", "Jl. Raya Telang, Kamal, Bangkalan"
	if s.storeRepo != nil {
		if st, stErr := s.storeRepo.GetStore(ctx); stErr == nil && st != nil {
			if st.Name != "" {
				storeName = st.Name
			}
			if st.Phone != "" {
				storePhone = st.Phone
			}
			if st.Address != "" {
				storeAddr = st.Address
			}
		}
	}

	originPostal, _ := strconv.Atoi(entity.DefaultOriginPostalCode)
	if s.biteshipClient != nil {
		if p, err := strconv.Atoi(s.biteshipClient.OriginPostalCode()); err == nil && p > 0 {
			originPostal = p
		}
	}
	if originPostal == 0 {
		originPostal = 69112
	}
	destPostal, _ := strconv.Atoi(strings.TrimSpace(order.DestinationPostalCode))
	if destPostal == 0 {
		destPostal = extractFiveDigitPostalCode(order.ShippingAddress)
	}
	if destPostal == 0 && (order.DestinationLatitude == 0 || order.DestinationLongitude == 0) {
		destPostal = 60111
	}

	items := make([]shipping.BiteshipItem, 0, len(order.Items))
	for _, it := range order.Items {
		w, l, wi, h := 500, 15, 12, 8
		if s.productRepo != nil {
			if prod, pErr := s.productRepo.FindByID(ctx, it.ProductID); pErr == nil && prod != nil {
				w, l, wi, h = prod.EffectiveDimensions()
			}
		}
		items = append(items, shipping.BiteshipItem{
			Name:     it.ProductName,
			Value:    it.UnitPrice,
			Quantity: it.Quantity,
			Weight:   w,
			Length:   l,
			Width:    wi,
			Height:   h,
		})
	}

	originPhone := normalizeShipmentPhone(storePhone, "081234567890")
	buyerName := strings.TrimSpace(order.BuyerName)
	if buyerName == "" {
		buyerName = "Pembeli TOMUGO"
	}
	buyerPhone := normalizeShipmentPhone(order.BuyerPhone, "081200000000")

	var destCoord *shipping.BiteshipCoordinate
	if order.DestinationLatitude != 0 && order.DestinationLongitude != 0 {
		destCoord = &shipping.BiteshipCoordinate{
			Latitude:  order.DestinationLatitude,
			Longitude: order.DestinationLongitude,
		}
	}

	booked, err := s.biteshipClient.CreateShipmentOrder(ctx, shipping.CreateShipmentRequest{
		ReferenceID:           order.OrderNumber,
		ShipperContactName:    storeName,
		ShipperContactPhone:   originPhone,
		ShipperOrganization:   storeName,
		OriginContactName:     storeName,
		OriginContactPhone:    originPhone,
		OriginAddress:         storeAddr,
		OriginPostalCode:      originPostal,
		DestinationName:       buyerName,
		DestinationPhone:      buyerPhone,
		DestinationEmail:      strings.TrimSpace(order.BuyerEmail),
		DestinationAddress:    order.ShippingAddress,
		DestinationPostal:     destPostal,
		DestinationCoordinate: destCoord,
		CourierCompany:        strings.ToLower(courierCode),
		CourierType:           strings.ToLower(serviceCode),
		DeliveryType:          "now",
		OrderNote:             req.OrderNote,
		Items:                 items,
	})
	if err != nil {
		return nil, err
	}

	weight := entity.ShippingStatusWeight(booked.Status)
	if weight == 0 {
		weight = 1
		booked.Status = "confirmed"
	}

	if err := s.orderRepo.UpdateShippingBooking(ctx, order.ID, booked.BiteshipOrderID, booked.WaybillNumber, booked.Status, weight); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan nomor resi Biteship ke pesanan", err)
	}
	if order.Status == entity.OrderStatusPaid {
		_ = s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusProcessing, fmt.Sprintf("Resi Biteship diterbitkan (%s)", booked.WaybillNumber))
	}

	return s.orderRepo.FindByID(ctx, order.ID)
}

// HandleWebhook memproses notifikasi status & penyesuaian tarif Biteship dengan proteksi anti-out-of-order.
func (s *shippingService) HandleWebhook(ctx context.Context, rawBody []byte, signature string, payload request.BiteshipWebhookPayload) error {
	if s.biteshipClient != nil {
		if err := s.biteshipClient.ValidateWebhookSignature(rawBody, signature); err != nil {
			return err
		}
	}
	if s.orderRepo == nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "repositori pesanan belum tersedia", nil)
	}

	var order *entity.Order
	if payload.BiteshipOrderID != "" {
		order, _ = s.orderRepo.FindByBiteshipOrderID(ctx, payload.BiteshipOrderID)
	}
	if order == nil && payload.OrderReferenceID != "" {
		order, _ = s.orderRepo.FindByOrderNumber(ctx, payload.OrderReferenceID)
	}
	if order == nil {
		logger.Warn("webhook Biteship diterima untuk pesanan yang tidak ditemukan", "biteshipOrderId", payload.BiteshipOrderID, "refId", payload.OrderReferenceID)
		return nil
	}

	// Tangani penyesuaian harga aktual (webhook order.price)
	actualCost := order.ActualShippingCost
	costDiff := order.ShippingCostDiff
	newPrice := payload.UpdatedPrice
	if newPrice <= 0 {
		newPrice = payload.Price
	}
	if (strings.EqualFold(payload.Event, "order.price") || newPrice > 0) && newPrice > 0 {
		actualCost = newPrice
		costDiff = newPrice - order.ShippingCost
	}

	// Tangani status webhook dengan bobot numerik monoton (confirmed < allocated < picking_up < picked < dropping_off < delivered)
	newStatus := order.ShippingStatus
	newWeight := order.ShippingStatusWeight
	if payload.Status != "" {
		candidateWeight, canAdvance := entity.CanAdvanceShippingStatus(order.ShippingStatusWeight, payload.Status)
		if canAdvance {
			newStatus = strings.ToLower(strings.TrimSpace(payload.Status))
			newWeight = candidateWeight
		} else {
			logger.Info("mengabaikan webhook Biteship out-of-order",
				"orderId", order.ID,
				"currentWeight", order.ShippingStatusWeight,
				"incomingStatus", payload.Status,
			)
		}
	}

	waybill := payload.CourierWaybillID
	if waybill == "" {
		waybill = order.WaybillNumber
	}

	if err := s.orderRepo.UpdateShippingWebhook(ctx, order.ID, newStatus, newWeight, waybill, actualCost, costDiff); err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui status webhook pengiriman", err)
	}

	// Sinkronkan status order utama bila status kurir maju ke pengiriman / diterima
	if newStatus == "picked" || newStatus == "dropping_off" {
		if order.Status == entity.OrderStatusPaid || order.Status == entity.OrderStatusProcessing {
			_ = s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusShipped, "Pesanan sedang dalam pengantaran kurir ("+newStatus+")")
		}
	} else if newStatus == "delivered" && order.Status != entity.OrderStatusDelivered && order.Status != entity.OrderStatusCancelled {
		_ = s.orderRepo.UpdateStatus(ctx, order.ID, entity.OrderStatusDelivered, "Pesanan telah diterima menurut webhook Biteship")
	}

	return nil
}

// UpdateOrderWaybill mencatat atau memperbarui nomor resi manual oleh Kasir/Owner dan memindahkan status ke Dikirim (TMG-78 / PPL-24).
func (s *shippingService) UpdateOrderWaybill(ctx context.Context, orderID uuid.UUID, req request.UpdateOrderWaybillRequest) (*entity.Order, error) {
	if s.orderRepo == nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "repositori pesanan belum tersedia", nil)
	}

	waybill := strings.TrimSpace(req.WaybillNumber)
	if len(waybill) < 4 || len(waybill) > 100 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "nomor resi wajib terdiri dari 4 hingga 100 karakter")
	}

	order, err := s.orderRepo.FindByID(ctx, orderID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data pesanan", err)
	}
	if order == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeOrderNotFound, "pesanan tidak ditemukan")
	}
	if order.DeliveryType != entity.DeliveryTypeCourier {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidOrderStatus, "pencatatan nomor resi kurir hanya berlaku untuk metode pengiriman kurir ekspedisi")
	}
	if order.Status != entity.OrderStatusPaid && order.Status != entity.OrderStatusProcessing && order.Status != entity.OrderStatusShipped {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidOrderTransition, "nomor resi hanya dapat diisi pada pesanan berstatus paid, processing, atau shipped")
	}

	courierCode := strings.ToLower(strings.TrimSpace(req.CourierCode))
	courierName := strings.TrimSpace(req.CourierName)
	notes := strings.TrimSpace(req.Notes)
	if notes == "" {
		notes = fmt.Sprintf("Nomor resi dicatat kasir (%s)", waybill)
	}

	if err := s.orderRepo.UpdateManualWaybill(ctx, order.ID, courierCode, courierName, waybill, entity.OrderStatusShipped, notes); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan nomor resi pesanan", err)
	}

	return s.orderRepo.FindByID(ctx, order.ID)
}

func normalizeShipmentPhone(raw, fallback string) string {
	var digits strings.Builder
	for _, r := range strings.TrimSpace(raw) {
		if r >= '0' && r <= '9' {
			digits.WriteRune(r)
		}
	}
	res := digits.String()
	if strings.HasPrefix(res, "62") && len(res) >= 11 {
		res = "0" + res[2:]
	}
	if len(res) < 8 {
		return fallback
	}
	return res
}

func extractFiveDigitPostalCode(text string) int {
	tokens := strings.FieldsFunc(text, func(r rune) bool {
		return r < '0' || r > '9'
	})
	for i := len(tokens) - 1; i >= 0; i-- {
		if len(tokens[i]) == 5 && tokens[i][0] != '0' {
			if code, err := strconv.Atoi(tokens[i]); err == nil {
				return code
			}
		}
	}
	return 0
}
