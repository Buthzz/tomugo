// Pengujian unit dan integrasi handler/service opsi pengiriman & Biteship anti-spoofing (TMG-74)
package unit

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/google/uuid"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/infrastructure/cache"
	"tomugo/backend/internal/infrastructure/shipping"
	"tomugo/backend/internal/service"
)

type mockPaymentDuitkuClient struct {
	statusCode string
	reference  string
}

func (m *mockPaymentDuitkuClient) CreateInvoice(ctx context.Context, req request.CreateInvoiceRequest) (*response.CreateInvoiceResponse, error) {
	return &response.CreateInvoiceResponse{Reference: m.reference}, nil
}

func (m *mockPaymentDuitkuClient) ValidateCallback(payload request.DuitkuCallbackPayload) error {
	return nil
}

func (m *mockPaymentDuitkuClient) CheckTransactionStatus(ctx context.Context, merchantOrderId string) (*response.CheckStatusResponse, error) {
	return &response.CheckStatusResponse{
		MerchantOrderId: merchantOrderId,
		Reference:       m.reference,
		StatusCode:      m.statusCode,
		StatusMessage:   "SUCCESS",
	}, nil
}

func (m *mockPaymentDuitkuClient) GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error) {
	return []response.PaymentMethodItem{}, nil
}

func (m *mockPaymentDuitkuClient) CalculateCallbackSignature(amountStr, merchantOrderId string) string {
	return "mock-sig"
}

func (m *mockPaymentDuitkuClient) CalculateInquirySignature(merchantOrderId string, amount int) string {
	return "mock-inquiry-sig"
}

func (m *mockPaymentDuitkuClient) CalculateStatusSignature(merchantOrderId string) string {
	return "mock-status-sig"
}

func TestShippingService_CalculateRatesWithRealDimensionsAndFallback(t *testing.T) {
	prodID := uuid.New()
	prodRepo := newMockProductRepoForOrder()
	prodRepo.products[prodID] = &entity.Product{
		ID:         prodID,
		Name:       "Beras Premium 5kg",
		SellPrice:  72000,
		Stock:      10,
		IsActive:   true,
		Unit:       "karung",
		WeightGram: 5000,
		LengthCM:   40,
		WidthCM:    30,
		HeightCM:   12,
	}

	var capturedBody map[string]any
	biteshipSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/rates/couriers":
			_ = json.NewDecoder(r.Body).Decode(&capturedBody)
			_ = json.NewEncoder(w).Encode(map[string]any{
				"success": true,
				"pricing": []map[string]any{
					{
						"courier_name":         "JNE Express",
						"courier_code":         "jne",
						"courier_service_name": "REG",
						"courier_service_code": "reg",
						"duration":             "2 - 3 hari",
						"description":          "Layanan reguler",
						"price":                24000,
					},
					{
						"courier_name":         "GoSend",
						"courier_code":         "gosend",
						"courier_service_name": "Instant",
						"courier_service_code": "instant",
						"duration":             "1 - 2 jam",
						"description":          "Instant courier",
						"price":                35000,
					},
				},
			})
		default:
			w.WriteHeader(http.StatusNotFound)
		}
	}))
	defer biteshipSrv.Close()

	client := shipping.NewBiteshipClientWithBaseURL(&config.BiteshipConfig{
		APIKey:           "biteship-test-secret",
		Env:              "sandbox",
		OriginPostalCode: "69112",
	}, biteshipSrv.URL)

	quoteStore := cache.NewRateQuoteStore()
	orderRepo := newMockOrderRepo()
	shipSvc := service.NewShippingService(client, quoteStore, prodRepo, orderRepo, nil)

	// 1. Dalam desa (69112): kurir toko gratis reachable = true
	inVillageRes, err := shipSvc.CalculateRates(context.Background(), request.CalculateShippingRatesRequest{
		DestinationPostalCode: "69112",
		DestinationAddress:    "Jl. Raya Telang No. 5",
		Items:                 []request.ShippingRateItemRequest{{ProductID: prodID, Quantity: 1}},
	})
	if err != nil {
		t.Fatalf("unexpected error in village calculation: %v", err)
	}
	if !inVillageRes.IsInVillage {
		t.Fatalf("expected IsInVillage = true")
	}

	// 2. Luar desa tanpa GPS: Instant ditandai requires_coordinates=true & is_reachable=false, JNE REG tersedia dengan quoteID
	outRes, err := shipSvc.CalculateRates(context.Background(), request.CalculateShippingRatesRequest{
		DeliveryType:          "courier",
		DestinationPostalCode: "60111",
		DestinationAddress:    "Jl. Ahmad Yani Surabaya",
		Items:                 []request.ShippingRateItemRequest{{ProductID: prodID, Quantity: 2}},
	})
	if err != nil {
		t.Fatalf("unexpected error outer village calculation: %v", err)
	}
	if outRes.TotalWeightGram != 10000 {
		t.Fatalf("expected total weight 10000g, got %d", outRes.TotalWeightGram)
	}
	// Verifikasi payload dimensi riil dikirim ke Biteship
	rawItems, _ := capturedBody["items"].([]any)
	if len(rawItems) != 1 {
		t.Fatalf("expected 1 item sent to Biteship, got %d", len(rawItems))
	}
	firstItem := rawItems[0].(map[string]any)
	if int(firstItem["length"].(float64)) != 40 || int(firstItem["weight"].(float64)) != 5000 {
		t.Fatalf("expected dimensions length=40 weight=5000, got %+v", firstItem)
	}

	var jneQuoteID string
	var instantReachable = true
	for _, opt := range outRes.Options {
		if opt.CourierCode == "jne" {
			jneQuoteID = opt.RateQuoteID
		}
		if opt.CourierServiceCode == "instant" {
			instantReachable = opt.IsReachable
		}
	}
	if jneQuoteID == "" {
		t.Fatalf("expected non-empty JNE rate_quote_id")
	}
	if instantReachable {
		t.Fatalf("expected instant courier without GPS coordinates to be unreachable")
	}

	// 3. Zero-Trust Checkout Validation via OrderService
	stockRepo := newMockStockRepoForOrder(prodRepo)
	orderSvc := service.NewOrderServiceWithShipping(orderRepo, prodRepo, stockRepo, nil, shipSvc)
	buyerID := uuid.New()

	// 3a. Tolak spoofing jika client kirim shipping_cost manual
	spoofCost := int64(100)
	_, err = orderSvc.CreateOrder(context.Background(), buyerID, request.CreateOrderRequest{
		Items:                 []request.OrderItemInput{{ProductID: prodID, Quantity: 1}},
		DeliveryType:          entity.DeliveryTypeCourier,
		ShippingAddress:       "Jl. Ahmad Yani Surabaya",
		DestinationPostalCode: "60111",
		CourierCode:           "jne",
		RateQuoteID:           jneQuoteID,
		ClientShippingCost:    &spoofCost,
	})
	if err == nil {
		t.Fatalf("expected error when client spoofs manual shipping_cost")
	}

	// 3b. Tolak courier instant tanpa lat/lon
	_, err = orderSvc.CreateOrder(context.Background(), buyerID, request.CreateOrderRequest{
		Items:                 []request.OrderItemInput{{ProductID: prodID, Quantity: 1}},
		DeliveryType:          entity.DeliveryTypeCourier,
		ShippingAddress:       "Jl. Ahmad Yani Surabaya",
		DestinationPostalCode: "60111",
		CourierCode:           "gosend",
		CourierServiceCode:    "instant",
	})
	if err == nil {
		t.Fatalf("expected error for instant courier without coordinates")
	}

	// 3c. Checkout sah memakai quoteID -> shippingCost dikunci di 24000
	createdOrder, err := orderSvc.CreateOrder(context.Background(), buyerID, request.CreateOrderRequest{
		Items:                 []request.OrderItemInput{{ProductID: prodID, Quantity: 1}},
		DeliveryType:          entity.DeliveryTypeCourier,
		ShippingAddress:       "Jl. Ahmad Yani Surabaya",
		DestinationPostalCode: "60111",
		CourierCode:           "jne",
		CourierServiceCode:    "reg",
		RateQuoteID:           jneQuoteID,
	})
	if err != nil {
		t.Fatalf("unexpected error on valid courier checkout: %v", err)
	}
	if createdOrder.ShippingCost != 24000 || createdOrder.TotalAmount != 72000+24000 {
		t.Fatalf("expected locked shippingCost 24000 & total 96000, got shipping=%d total=%d", createdOrder.ShippingCost, createdOrder.TotalAmount)
	}
}

func TestShippingService_WaybillBookingGuardAndMonotonicWebhook(t *testing.T) {
	biteshipSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/orders" && r.Method == http.MethodPost {
			_ = json.NewEncoder(w).Encode(map[string]any{
				"id":     "BSHIP-ORDER-123",
				"status": "confirmed",
				"price":  26000,
				"courier": map[string]any{
					"company":    "jne",
					"type":       "reg",
					"waybill_id": "JNE-AWB-998877",
				},
			})
			return
		}
		w.WriteHeader(http.StatusNotFound)
	}))
	defer biteshipSrv.Close()

	secret := "biteship-webhook-secret"
	client := shipping.NewBiteshipClientWithBaseURL(&config.BiteshipConfig{
		APIKey:           secret,
		Env:              "sandbox",
		OriginPostalCode: "69112",
	}, biteshipSrv.URL)

	orderRepo := newMockOrderRepo()
	orderID := uuid.New()
	_ = orderRepo.Create(context.Background(), &entity.Order{
		ID:                    orderID,
		OrderNumber:           "ORD-TEST-001",
		BuyerID:               uuid.New(),
		Status:                entity.OrderStatusPendingPayment,
		DeliveryType:          entity.DeliveryTypeCourier,
		ShippingAddress:       "Jl. Surabaya No 10",
		DestinationPostalCode: "60111",
		CourierCode:           "jne",
		CourierServiceCode:    "reg",
		ShippingCost:          24000,
		TotalAmount:           100000,
	})

	shipSvc := service.NewShippingService(client, cache.NewRateQuoteStore(), nil, orderRepo, nil)

	// 1. Booking resi WAJIB ditolak jika status masih pending_payment
	if _, err := shipSvc.BookCourierShipment(context.Background(), orderID, request.BookCourierRequest{}); err == nil {
		t.Fatalf("expected error booking waybill while order is pending_payment")
	}

	// 2. Lunasi pesanan -> BookCourierShipment sukses
	_ = orderRepo.UpdateStatus(context.Background(), orderID, entity.OrderStatusPaid, "Paid by Duitku")
	booked, err := shipSvc.BookCourierShipment(context.Background(), orderID, request.BookCourierRequest{})
	if err != nil {
		t.Fatalf("expected booking success on paid order, got: %v", err)
	}
	if booked.WaybillNumber != "JNE-AWB-998877" || booked.BiteshipOrderID != "BSHIP-ORDER-123" {
		t.Fatalf("expected waybill JNE-AWB-998877, got %s (%s)", booked.WaybillNumber, booked.BiteshipOrderID)
	}

	// Helper sign webhook HMAC
	sign := func(body []byte) string {
		mac := hmac.New(sha256.New, []byte(secret))
		mac.Write(body)
		return hex.EncodeToString(mac.Sum(nil))
	}

	// 3. Webhook maju ke delivered (weight 6) dan order.price 26500
	wh1 := request.BiteshipWebhookPayload{
		Event:            "order.status",
		BiteshipOrderID:  "BSHIP-ORDER-123",
		Status:           "delivered",
		CourierWaybillID: "JNE-AWB-998877",
		UpdatedPrice:     26500,
	}
	raw1, _ := json.Marshal(wh1)
	if err := shipSvc.HandleWebhook(context.Background(), raw1, sign(raw1), wh1); err != nil {
		t.Fatalf("webhook delivered failed: %v", err)
	}

	// 4. Webhook terlambat (out-of-order) picking_up (weight 3) -> status tidak boleh mundur!
	wh2 := request.BiteshipWebhookPayload{
		Event:           "order.status",
		BiteshipOrderID: "BSHIP-ORDER-123",
		Status:          "picking_up",
	}
	raw2, _ := json.Marshal(wh2)
	if err := shipSvc.HandleWebhook(context.Background(), raw2, sign(raw2), wh2); err != nil {
		t.Fatalf("webhook out-of-order handling failed: %v", err)
	}

	finalOrder, _ := orderRepo.FindByID(context.Background(), orderID)
	if finalOrder.ShippingStatus != "delivered" || finalOrder.ShippingStatusWeight != 6 {
		t.Fatalf("expected monotonic status 'delivered' (weight 6), got %s (weight %d)", finalOrder.ShippingStatus, finalOrder.ShippingStatusWeight)
	}
	if finalOrder.ActualShippingCost != 26500 || finalOrder.ShippingCostDiff != 2500 {
		t.Fatalf("expected price adjustment actual=26500 diff=2500, got actual=%d diff=%d", finalOrder.ActualShippingCost, finalOrder.ShippingCostDiff)
	}
}

func TestPaymentService_VerifyOrderPaymentFallback(t *testing.T) {
	orderRepo := newMockOrderRepo()
	orderID := uuid.New()
	_ = orderRepo.Create(context.Background(), &entity.Order{
		ID:          orderID,
		OrderNumber: "ORD-VERIFY-001",
		BuyerID:     uuid.New(),
		Status:      entity.OrderStatusPendingPayment,
		TotalAmount: 50000,
	})

	client := &mockPaymentDuitkuClient{
		statusCode: "00",
		reference:  "DUITKU-REF-888",
	}
	paySvc := service.NewPaymentService(client, orderRepo, nil)
	res, err := paySvc.VerifyOrderPayment(context.Background(), orderID)
	if err != nil {
		t.Fatalf("VerifyOrderPayment failed: %v", err)
	}
	if res.StatusCode != "00" {
		t.Fatalf("expected status 00, got %s", res.StatusCode)
	}
	updated, _ := orderRepo.FindByID(context.Background(), orderID)
	if updated.Status != entity.OrderStatusPaid || updated.PaymentRef != "DUITKU-REF-888" {
		t.Fatalf("expected order mutated to paid with ref DUITKU-REF-888, got status=%s ref=%s", updated.Status, updated.PaymentRef)
	}

	// Uji Handler Webhook & CalculateRates HTTP routing
	r := v1.SetupRouter(v1.RouterConfig{
		ShippingHandler: v1.NewShippingHandler(service.NewShippingService(
			shipping.NewBiteshipClient(&config.BiteshipConfig{OriginPostalCode: "69112"}),
			cache.NewRateQuoteStore(),
			nil,
			orderRepo,
			nil,
		)),
	})
	body := bytes.NewBufferString(`{"order_id":"MISSING","status":"allocated"}`)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/shipping/biteship/webhook", body)
	req.Header.Set("Content-Type", "application/json")
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), "OK") {
		t.Fatalf("expected HTTP 200 OK on Biteship webhook handler, got %d (%s)", rec.Code, rec.Body.String())
	}
}
