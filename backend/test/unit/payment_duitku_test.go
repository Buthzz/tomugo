// Unit Test untuk Duitku Payment Gateway & Webhook Security (TMG-64, TMG-120)
package unit

import (
	"bytes"
	"context"
	"crypto/md5"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/infrastructure/payment"
	"tomugo/backend/internal/service"
)

func init() {
	gin.SetMode(gin.TestMode)
}

// 1. Pengujian Formula Hash MD5 Signature Duitku
func TestDuitku_SignatureGeneration(t *testing.T) {
	merchantCode := "DS12345"
	apiKey := "my-secret-duitku-key"
	cfg := &config.DuitkuConfig{
		MerchantCode: merchantCode,
		APIKey:       apiKey,
		Env:          "sandbox",
		CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
	}

	client := payment.NewDuitkuClient(cfg)

	t.Run("Inquiry Signature Formula", func(t *testing.T) {
		orderId := "ORDER-TMG-001"
		amount := 50000

		// Formula resmi: MD5(merchantCode + merchantOrderId + paymentAmount + apiKey)
		expectedRaw := fmt.Sprintf("%s%s%d%s", merchantCode, orderId, amount, apiKey)
		expectedHash := md5.Sum([]byte(expectedRaw))
		expectedSignature := hex.EncodeToString(expectedHash[:])

		actualSignature := client.CalculateInquirySignature(orderId, amount)
		if actualSignature != expectedSignature {
			t.Fatalf("inquiry signature tidak cocok: dapat %s, ekspektasi %s", actualSignature, expectedSignature)
		}
	})

	t.Run("Callback Webhook Signature Formula", func(t *testing.T) {
		orderId := "ORDER-TMG-001"
		amountStr := "50000.00"

		// Formula resmi: MD5(merchantCode + amount + merchantOrderId + apiKey)
		expectedRaw := fmt.Sprintf("%s%s%s%s", merchantCode, amountStr, orderId, apiKey)
		expectedHash := md5.Sum([]byte(expectedRaw))
		expectedSignature := hex.EncodeToString(expectedHash[:])

		actualSignature := client.CalculateCallbackSignature(amountStr, orderId)
		if actualSignature != expectedSignature {
			t.Fatalf("callback signature tidak cocok: dapat %s, ekspektasi %s", actualSignature, expectedSignature)
		}
	})

	t.Run("Transaction Status Signature Formula", func(t *testing.T) {
		orderId := "ORDER-TMG-001"

		// Formula resmi: MD5(merchantCode + merchantOrderId + apiKey)
		expectedRaw := fmt.Sprintf("%s%s%s", merchantCode, orderId, apiKey)
		expectedHash := md5.Sum([]byte(expectedRaw))
		expectedSignature := hex.EncodeToString(expectedHash[:])

		actualSignature := client.CalculateStatusSignature(orderId)
		if actualSignature != expectedSignature {
			t.Fatalf("status signature tidak cocok: dapat %s, ekspektasi %s", actualSignature, expectedSignature)
		}
	})
}

// 2. Pengujian Validasi Webhook Callback (Keamanan & Anti-Tampering)
func TestDuitku_ValidateCallback(t *testing.T) {
	merchantCode := "DS12345"
	apiKey := "my-secret-duitku-key"
	cfg := &config.DuitkuConfig{
		MerchantCode: merchantCode,
		APIKey:       apiKey,
		Env:          "sandbox",
		CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
	}

	client := payment.NewDuitkuClient(cfg)

	t.Run("Valid Signature & Merchant Code Diterima", func(t *testing.T) {
		orderId := "ORDER-TMG-100"
		amountStr := "75000"
		validSig := client.CalculateCallbackSignature(amountStr, orderId)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    merchantCode,
			Amount:          amountStr,
			MerchantOrderId: orderId,
			ResultCode:      "00",
			Signature:       validSig,
		}

		err := client.ValidateCallback(payload)
		if err != nil {
			t.Fatalf("ekspektasi signature valid berhasil, error: %v", err)
		}
	})

	t.Run("Invalid Signature Ditolak (Anti-Spoofing)", func(t *testing.T) {
		payload := request.DuitkuCallbackPayload{
			MerchantCode:    merchantCode,
			Amount:          "75000",
			MerchantOrderId: "ORDER-TMG-100",
			ResultCode:      "00",
			Signature:       "fake-tampered-signature-hash",
		}

		err := client.ValidateCallback(payload)
		if err == nil {
			t.Fatal("ekspektasi signature palsu ditolak, namun lolos")
		}
	})

	t.Run("Merchant Code Tidak Cocok Ditolak", func(t *testing.T) {
		orderId := "ORDER-TMG-100"
		amountStr := "75000"
		validSig := client.CalculateCallbackSignature(amountStr, orderId)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    "DS-UNKNOWN-MERCHANT",
			Amount:          amountStr,
			MerchantOrderId: orderId,
			ResultCode:      "00",
			Signature:       validSig,
		}

		err := client.ValidateCallback(payload)
		if err == nil {
			t.Fatal("ekspektasi merchant code asing ditolak, namun lolos")
		}
	})
}

// 3. Pengujian Layanan Bisnis Payment Service
func TestDuitku_PaymentService(t *testing.T) {
	cfg := &config.DuitkuConfig{
		MerchantCode: "DS12345",
		APIKey:       "my-secret-duitku-key",
		Env:          "sandbox",
		CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
	}
	client := payment.NewDuitkuClient(cfg)
	svc := service.NewPaymentService(client, nil, nil)

	ctx := context.Background()

	t.Run("Create Invoice Validasi Nominal Minimal", func(t *testing.T) {
		req := request.CreateInvoiceRequest{
			PaymentMethod:   "SP",
			PaymentAmount:   500, // < 1000 ditolak
			MerchantOrderId: "ORDER-UNDER-MIN",
			ProductDetails:  "Sembako",
		}

		_, err := svc.CreateInvoice(ctx, req)
		if err == nil {
			t.Fatal("ekspektasi nominal di bawah 1000 ditolak")
		}
	})

	t.Run("Process Callback Sukses (ResultCode 00)", func(t *testing.T) {
		orderId := "ORDER-SUCCESS-01"
		amountStr := "35000"
		sig := client.CalculateCallbackSignature(amountStr, orderId)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    cfg.MerchantCode,
			Amount:          amountStr,
			MerchantOrderId: orderId,
			ResultCode:      "00",
			Signature:       sig,
			Reference:       "REF-DS-9999",
		}

		err := svc.ProcessCallback(ctx, payload)
		if err != nil {
			t.Fatalf("ekspektasi proses callback sukses berhasil, error: %v", err)
		}
	})

	t.Run("Get Payment Methods Menghasilkan Saluran Standar", func(t *testing.T) {
		methods, err := svc.GetPaymentMethods(ctx, 25000)
		if err != nil {
			t.Fatalf("gagal mengambil metode pembayaran: %v", err)
		}
		if len(methods) == 0 {
			t.Fatal("metode pembayaran tidak boleh kosong")
		}

		// Verifikasi QRIS dan VA ada di dalam daftar
		hasQRIS := false
		for _, m := range methods {
			if m.PaymentMethod == "SP" || strings.Contains(strings.ToLower(m.PaymentName), "qris") {
				hasQRIS = true
				break
			}
		}
		if !hasQRIS {
			t.Fatal("metode pembayaran harus menyediakan saluran QRIS")
		}
	})
}

// 4. Pengujian HTTP Handler Callback & Endpoints
func TestDuitku_HTTPHandler(t *testing.T) {
	merchantCode := "DS12345"
	apiKey := "my-secret-key-123"
	cfg := &config.DuitkuConfig{
		MerchantCode: merchantCode,
		APIKey:       apiKey,
		Env:          "sandbox",
		CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
	}

	client := payment.NewDuitkuClient(cfg)
	svc := service.NewPaymentService(client, nil, nil)
	handler := v1.NewPaymentHandler(svc)

	r := gin.New()
	r.POST("/api/v1/payments/duitku/callback", handler.Callback)
	r.GET("/api/v1/payments/duitku/methods", handler.GetPaymentMethods)
	r.GET("/api/v1/payments/duitku/status/:orderId", handler.CheckStatus)

	t.Run("Callback HTTP POST Form URL Encoded Menjawab OK", func(t *testing.T) {
		orderId := "ORDER-HTTP-001"
		amountStr := "45000"
		sig := client.CalculateCallbackSignature(amountStr, orderId)

		form := url.Values{}
		form.Add("merchantCode", merchantCode)
		form.Add("amount", amountStr)
		form.Add("merchantOrderId", orderId)
		form.Add("resultCode", "00")
		form.Add("reference", "REF-DUITKU-1234")
		form.Add("signature", sig)

		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", strings.NewReader(form.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK, didapat %d: %s", w.Code, w.Body.String())
		}
		if w.Body.String() != "OK" {
			t.Fatalf("ekspektasi respons body 'OK', didapat: %s", w.Body.String())
		}
	})

	t.Run("Callback HTTP POST JSON Menjawab OK", func(t *testing.T) {
		orderId := "ORDER-HTTP-JSON-002"
		amountStr := "60000"
		sig := client.CalculateCallbackSignature(amountStr, orderId)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    merchantCode,
			Amount:          amountStr,
			MerchantOrderId: orderId,
			ResultCode:      "00",
			Reference:       "REF-DUITKU-5678",
			Signature:       sig,
		}

		bodyBytes, _ := json.Marshal(payload)
		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", bytes.NewBuffer(bodyBytes))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK, didapat %d: %s", w.Code, w.Body.String())
		}
		if w.Body.String() != "OK" {
			t.Fatalf("ekspektasi respons body 'OK', didapat: %s", w.Body.String())
		}
	})

	t.Run("Callback dengan Signature Palsu Mengembalikan 400 Bad Request", func(t *testing.T) {
		form := url.Values{}
		form.Add("merchantCode", merchantCode)
		form.Add("amount", "50000")
		form.Add("merchantOrderId", "ORDER-FAKE-SIG")
		form.Add("resultCode", "00")
		form.Add("signature", "invalid-fake-signature")

		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", strings.NewReader(form.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)

		if w.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi status 400 Bad Request untuk signature palsu, didapat: %d", w.Code)
		}
	})

	t.Run("Callback dengan Payload Kosong Mengembalikan 400", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", strings.NewReader(""))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)

		if w.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi status 400 Bad Request untuk payload kosong, didapat: %d", w.Code)
		}
	})

	t.Run("GET Payment Methods Endpoint", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/payments/duitku/methods?amount=50000", nil)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK, didapat %d: %s", w.Code, w.Body.String())
		}
	})
}

// 5. Pengujian Integrasi Callback dengan Pembaruan Status Pesanan & Atomic Stock Rollback (PPL-20, TMG-62, TMG-120, TMG-63)
func TestDuitku_CallbackUpdatesOrderStatusAndRollback(t *testing.T) {
	cfg := &config.DuitkuConfig{
		MerchantCode: "DS12345",
		APIKey:       "my-secret-duitku-key",
		Env:          "sandbox",
		CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
	}
	client := payment.NewDuitkuClient(cfg)
	orderRepo := newMockOrderRepo()
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	svc := service.NewPaymentService(client, orderRepo, stockRepo)

	ctx := context.Background()
	productID := uuid.New()
	prodRepo.products[productID] = &entity.Product{
		ID:        productID,
		Name:      "Beras Premium 5kg",
		Stock:     20,
		SellPrice: 65000,
		IsActive:  true,
	}

	testOrder := &entity.Order{
		ID:          uuid.New(),
		OrderNumber: "ORD-20261119-0001",
		BuyerID:     uuid.New(),
		Status:      entity.OrderStatusPendingPayment,
		TotalAmount: 65000,
		Items: []entity.OrderItem{
			{
				ID:        uuid.New(),
				ProductID: productID,
				Quantity:  1,
				UnitPrice: 65000,
				Subtotal:  65000,
			},
		},
		CreatedAt: time.Now(),
		UpdatedAt: time.Now(),
	}
	_ = orderRepo.Create(ctx, testOrder)

	t.Run("Callback Sukses (ResultCode 00) Otomatis Mengubah Status Pesanan ke Paid", func(t *testing.T) {
		amountStr := "65000"
		sig := client.CalculateCallbackSignature(amountStr, testOrder.OrderNumber)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    cfg.MerchantCode,
			Amount:          amountStr,
			MerchantOrderId: testOrder.OrderNumber,
			PaymentCode:     "SP",
			ResultCode:      "00",
			Signature:       sig,
			Reference:       "REF-DUITKU-12345",
		}

		err := svc.ProcessCallback(ctx, payload)
		if err != nil {
			t.Fatalf("ProcessCallback gagal: %v", err)
		}

		updatedOrder, _ := orderRepo.FindByID(ctx, testOrder.ID)
		if updatedOrder.Status != entity.OrderStatusPaid {
			t.Fatalf("Ekspektasi status pesanan berubah ke 'paid', didapat: %s", updatedOrder.Status)
		}
	})

	t.Run("Callback Gagal/Expired (ResultCode 02) Otomatis Membatalkan Pesanan & Rollback Stok", func(t *testing.T) {
		failOrder := &entity.Order{
			ID:          uuid.New(),
			OrderNumber: "ORD-20261119-0002",
			BuyerID:     uuid.New(),
			Status:      entity.OrderStatusPendingPayment,
			TotalAmount: 65000,
			Items: []entity.OrderItem{
				{
					ID:        uuid.New(),
					ProductID: productID,
					Quantity:  3,
					UnitPrice: 65000,
					Subtotal:  195000,
				},
			},
			CreatedAt: time.Now(),
			UpdatedAt: time.Now(),
		}
		_ = orderRepo.Create(ctx, failOrder)

		initialStock := prodRepo.products[productID].Stock
		amountStr := "65000"
		sig := client.CalculateCallbackSignature(amountStr, failOrder.OrderNumber)

		payload := request.DuitkuCallbackPayload{
			MerchantCode:    cfg.MerchantCode,
			Amount:          amountStr,
			MerchantOrderId: failOrder.OrderNumber,
			PaymentCode:     "VA",
			ResultCode:      "02", // Expired
			Signature:       sig,
			Reference:       "REF-DUITKU-EXPIRED",
		}

		err := svc.ProcessCallback(ctx, payload)
		if err != nil {
			t.Fatalf("ProcessCallback gagal: %v", err)
		}

		updatedOrder, _ := orderRepo.FindByID(ctx, failOrder.ID)
		if updatedOrder.Status != entity.OrderStatusCancelled {
			t.Fatalf("Ekspektasi status pesanan berubah ke 'cancelled', didapat: %s", updatedOrder.Status)
		}

		// Verifikasi stok kembali bertambah (initialStock + 3)
		expectedStock := initialStock + 3
		if prodRepo.products[productID].Stock != expectedStock {
			t.Fatalf("Ekspektasi stok bertambah kembali menjadi %d setelah rollback, didapat: %d", expectedStock, prodRepo.products[productID].Stock)
		}
	})
}

// 6. Pengujian Konfirmasi "Sudah Bayar" Mode Sandbox & Error JSON Handler (TMG-64)
func TestDuitku_VerifyOrderPayment_SandboxConfirmAndHandlerError(t *testing.T) {
	ctx := context.Background()

	t.Run("Sandbox confirm_sandbox=true Mempersisten Status Paid di Backend", func(t *testing.T) {
		cfg := &config.DuitkuConfig{
			MerchantCode: "DS12345",
			APIKey:       "my-secret-duitku-key",
			Env:          "sandbox",
		}
		client := payment.NewDuitkuClient(cfg)
		orderRepo := newMockOrderRepo()
		prodRepo := newMockProductRepository()
		stockRepo := newMockStockRepository(prodRepo)
		svc := service.NewPaymentService(client, orderRepo, stockRepo)
		handler := v1.NewPaymentHandler(svc)

		orderID := uuid.New()
		_ = orderRepo.Create(ctx, &entity.Order{
			ID:            orderID,
			OrderNumber:   "ORD-SBX-001",
			BuyerID:       uuid.New(),
			Status:        entity.OrderStatusPendingPayment,
			PaymentMethod: "qris",
			TotalAmount:   10000,
			CreatedAt:     time.Now(),
			UpdatedAt:     time.Now(),
		})

		r := gin.New()
		r.POST("/api/v1/orders/:id/verify-payment", handler.VerifyOrderPayment)

		body, _ := json.Marshal(map[string]any{"confirm_sandbox": true})
		req := httptest.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/verify-payment", orderID), bytes.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi 200 OK, didapat %d: %s", w.Code, w.Body.String())
		}

		updatedOrder, _ := orderRepo.FindByID(ctx, orderID)
		if updatedOrder.Status != entity.OrderStatusPaid {
			t.Fatalf("ekspektasi status pesanan menjadi 'paid', didapat: %s", updatedOrder.Status)
		}
		if !strings.HasPrefix(updatedOrder.PaymentRef, "SBX-") {
			t.Fatalf("ekspektasi PaymentRef berawalan 'SBX-', didapat: %q", updatedOrder.PaymentRef)
		}

		// Verifikasi idempotensi bila tombol ditekan ulang saat status sudah paid
		req2 := httptest.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/verify-payment", orderID), bytes.NewReader(body))
		req2.Header.Set("Content-Type", "application/json")
		w2 := httptest.NewRecorder()
		r.ServeHTTP(w2, req2)
		if w2.Code != http.StatusOK {
			t.Fatalf("ekspektasi idempoten 200 OK, didapat %d: %s", w2.Code, w2.Body.String())
		}
	})

	t.Run("Production Mode Menolak confirm_sandbox=true dengan 403 JSON", func(t *testing.T) {
		cfg := &config.DuitkuConfig{
			MerchantCode: "DS12345",
			APIKey:       "my-secret-duitku-key",
			Env:          "production",
		}
		client := payment.NewDuitkuClient(cfg)
		orderRepo := newMockOrderRepo()
		prodRepo := newMockProductRepository()
		stockRepo := newMockStockRepository(prodRepo)
		svc := service.NewPaymentService(client, orderRepo, stockRepo)
		handler := v1.NewPaymentHandler(svc)

		orderID := uuid.New()
		_ = orderRepo.Create(ctx, &entity.Order{
			ID:            orderID,
			OrderNumber:   "ORD-PROD-001",
			BuyerID:       uuid.New(),
			Status:        entity.OrderStatusPendingPayment,
			PaymentMethod: "qris",
			TotalAmount:   25000,
			CreatedAt:     time.Now(),
			UpdatedAt:     time.Now(),
		})

		r := gin.New()
		r.POST("/api/v1/orders/:id/verify-payment", handler.VerifyOrderPayment)

		body, _ := json.Marshal(map[string]any{"confirm_sandbox": true})
		req := httptest.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/verify-payment", orderID), bytes.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Fatalf("ekspektasi 403 Forbidden pada mode produksi, didapat %d: %s", w.Code, w.Body.String())
		}
		var errResp map[string]any
		if err := json.Unmarshal(w.Body.Bytes(), &errResp); err != nil {
			t.Fatalf("respons error harus berupa JSON valid (bukan body kosong): %v", err)
		}
		if errResp["success"] != false {
			t.Fatalf("ekspektasi success=false, didapat: %v", errResp)
		}

		unchanged, _ := orderRepo.FindByID(ctx, orderID)
		if unchanged.Status != entity.OrderStatusPendingPayment {
			t.Fatalf("pesanan mode produksi tidak boleh termutasi, didapat: %s", unchanged.Status)
		}
	})

	t.Run("PaymentHandler Mengembalikan JSON Error Valid Bukan Body Kosong", func(t *testing.T) {
		cfg := &config.DuitkuConfig{
			MerchantCode: "DS12345",
			APIKey:       "my-secret-duitku-key",
			Env:          "sandbox",
		}
		client := payment.NewDuitkuClient(cfg)
		orderRepo := newMockOrderRepo()
		svc := service.NewPaymentService(client, orderRepo, nil)
		handler := v1.NewPaymentHandler(svc)

		r := gin.New()
		r.POST("/api/v1/orders/:id/verify-payment", handler.VerifyOrderPayment)

		reqInvalid := httptest.NewRequest(http.MethodPost, "/api/v1/orders/not-a-uuid/verify-payment", nil)
		wInvalid := httptest.NewRecorder()
		r.ServeHTTP(wInvalid, reqInvalid)
		if wInvalid.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi 400 Bad Request, didapat %d: %s", wInvalid.Code, wInvalid.Body.String())
		}
		var errBody map[string]any
		if err := json.Unmarshal(wInvalid.Body.Bytes(), &errBody); err != nil {
			t.Fatalf("respons error invalid UUID harus berupa JSON valid: %v", err)
		}

		reqMissing := httptest.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/verify-payment", uuid.New()), nil)
		wMissing := httptest.NewRecorder()
		r.ServeHTTP(wMissing, reqMissing)
		if wMissing.Code != http.StatusNotFound {
			t.Fatalf("ekspektasi 404 Not Found, didapat %d: %s", wMissing.Code, wMissing.Body.String())
		}
		if err := json.Unmarshal(wMissing.Body.Bytes(), &errBody); err != nil {
			t.Fatalf("respons error order not found harus berupa JSON valid: %v", err)
		}
	})

	t.Run("BOLA Guard: Pembeli B Ditolak 403 Mengonfirmasi Pesanan Pembeli A", func(t *testing.T) {
		cfg := &config.DuitkuConfig{
			MerchantCode: "DS12345",
			APIKey:       "my-secret-duitku-key",
			Env:          "sandbox",
		}
		client := payment.NewDuitkuClient(cfg)
		orderRepo := newMockOrderRepo()
		svc := service.NewPaymentService(client, orderRepo, nil)
		handler := v1.NewPaymentHandler(svc)

		buyerA := uuid.New()
		buyerB := uuid.New()
		orderID := uuid.New()
		_ = orderRepo.Create(ctx, &entity.Order{
			ID:            orderID,
			OrderNumber:   "ORD-BOLA-001",
			BuyerID:       buyerA,
			Status:        entity.OrderStatusPendingPayment,
			PaymentMethod: "qris",
			TotalAmount:   15000,
			CreatedAt:     time.Now(),
			UpdatedAt:     time.Now(),
		})

		r := gin.New()
		r.POST("/api/v1/orders/:id/verify-payment", func(c *gin.Context) {
			c.Set("user_id", buyerB)
			c.Set("user_role", entity.RolePembeli)
			c.Next()
		}, handler.VerifyOrderPayment)

		body, _ := json.Marshal(map[string]any{"confirm_sandbox": true})
		req := httptest.NewRequest(http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/verify-payment", orderID), bytes.NewReader(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Fatalf("ekspektasi 403 Forbidden untuk BOLA lintas pembeli, didapat %d: %s", w.Code, w.Body.String())
		}
		unchanged, _ := orderRepo.FindByID(ctx, orderID)
		if unchanged.Status != entity.OrderStatusPendingPayment {
			t.Fatalf("pesanan Pembeli A tidak boleh termutasi oleh Pembeli B, status: %s", unchanged.Status)
		}
	})
}
