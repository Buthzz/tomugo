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
