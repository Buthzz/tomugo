// Integration Test alur pembayaran Duitku Gateway & Webhook Callback (TMG-64, TMG-120 / PPL-18, PPL-19, PPL-20)
package integration

import (
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"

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

func TestPaymentIntegration_InquiryAndCallbackFlow(t *testing.T) {
	merchantCode := "DS12345"
	apiKey := "test-api-key-999"

	// Mock server Duitku untuk pengujian integrasi offline yang andal
	mockDuitkuServer := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]interface{}{
			"merchantCode":  merchantCode,
			"reference":     "REF-DUITKU-INTEGRATION-001",
			"paymentUrl":    "https://sandbox.duitku.com/pay/mock-payment-url",
			"vaNumber":      "8888000123456789",
			"amount":        "75000",
			"statusCode":    "00",
			"statusMessage": "SUCCESS",
		})
	}))
	defer mockDuitkuServer.Close()

	cfg := &config.Config{
		JWT: config.JWTConfig{
			Secret:              "super-secret-jwt-key-min-32-chars-long",
			AccessExpiryMinutes: 60,
			RefreshExpiryDays:   30,
		},
		Duitku: config.DuitkuConfig{
			MerchantCode: merchantCode,
			APIKey:       apiKey,
			Env:          mockDuitkuServer.URL,
			CallbackURL:  "https://api-tomugo.zenx.my.id/api/v1/payments/duitku/callback",
		},
	}

	tokenService := service.NewTokenService(&cfg.JWT)
	duitkuClient := payment.NewDuitkuClient(&cfg.Duitku)
	paymentService := service.NewPaymentService(duitkuClient)
	paymentHandler := v1.NewPaymentHandler(paymentService)

	// Buat router mandiri untuk pengujian integrasi endpoint pembayaran
	r := gin.New()
	r.Use(gin.Recovery())

	paymentGroup := r.Group("/api/v1/payments/duitku")
	{
		paymentGroup.POST("/callback", paymentHandler.Callback)
		paymentGroup.GET("/methods", paymentHandler.GetPaymentMethods)

		// Auth middleware minimalis untuk pengujian integrasi
		authMiddleware := func(c *gin.Context) {
			authHeader := c.GetHeader("Authorization")
			if authHeader == "" || !strings.HasPrefix(authHeader, "Bearer ") {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
				return
			}
			tokenStr := strings.TrimPrefix(authHeader, "Bearer ")
			claims, err := tokenService.ValidateAccessToken(tokenStr)
			if err != nil {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "invalid token"})
				return
			}
			c.Set("user_id", claims.UserID)
			c.Set("role", claims.Role)
			c.Next()
		}

		authGroup := paymentGroup.Group("")
		authGroup.Use(authMiddleware)
		{
			authGroup.POST("/inquiry", paymentHandler.CreateInvoice)
			authGroup.GET("/status/:orderId", paymentHandler.CheckStatus)
		}
	}

	// 1. Uji Proteksi Autentikasi: Endpoint /inquiry tanpa token wajib 401
	t.Run("Inquiry Tanpa Token Akses Ditolak (401)", func(t *testing.T) {
		reqBody, _ := json.Marshal(request.CreateInvoiceRequest{
			PaymentMethod:   "SP",
			PaymentAmount:   50000,
			MerchantOrderId: "ORD-NO-AUTH",
			ProductDetails:  "Sembako",
		})
		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/inquiry", bytes.NewBuffer(reqBody))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("ekspektasi status 401 Unauthorized, didapat: %d", w.Code)
		}
	})

	// 2. Terbitkan token pembeli valid
	buyerID := uuid.New()
	buyerUser := &entity.User{
		ID:    buyerID,
		Role:  entity.RoleBuyer,
		Email: "pembeli@tomugo.id",
	}
	accessToken, err := tokenService.GenerateAccessToken(buyerUser)
	if err != nil {
		t.Fatalf("gagal membuat token JWT: %v", err)
	}

	// 3. Uji Pembuatan Invoice (Inquiry v2) Berhasil (201)
	orderID := fmt.Sprintf("ORD-INT-%d", buyerID.ClockSequence())
	t.Run("Inquiry dengan Token Berhasil Menerbitkan Invoice (201)", func(t *testing.T) {
		reqBody, _ := json.Marshal(request.CreateInvoiceRequest{
			PaymentMethod:   "SP",
			PaymentAmount:   75000,
			MerchantOrderId: orderID,
			ProductDetails:  "Minyak & Beras Tomugo",
			Email:           "pembeli@tomugo.id",
			PhoneNumber:     "081234567890",
		})
		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/inquiry", bytes.NewBuffer(reqBody))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer "+accessToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusCreated {
			t.Fatalf("ekspektasi status 201 Created, didapat %d: %s", w.Code, w.Body.String())
		}
	})

	// 4. Uji Webhook Callback Pembayaran Berhasil (HTTP POST form-urlencoded)
	t.Run("Webhook Callback Berhasil Diverifikasi dan Menjawab OK (200)", func(t *testing.T) {
		amountStr := "75000"
		sig := duitkuClient.CalculateCallbackSignature(amountStr, orderID)

		form := url.Values{}
		form.Add("merchantCode", merchantCode)
		form.Add("amount", amountStr)
		form.Add("merchantOrderId", orderID)
		form.Add("productDetail", "Minyak & Beras Tomugo")
		form.Add("paymentCode", "SP")
		form.Add("resultCode", "00")
		form.Add("reference", "REF-DUITKU-INTEGRATION-001")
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

	// 5. Uji Webhook Idempotensi: Notifikasi Ganda Tidak Menimbulkan Crash
	t.Run("Webhook Idempotensi Panggilan Ulang Menjawab OK", func(t *testing.T) {
		amountStr := "75000"
		sig := duitkuClient.CalculateCallbackSignature(amountStr, orderID)

		form := url.Values{}
		form.Add("merchantCode", merchantCode)
		form.Add("amount", amountStr)
		form.Add("merchantOrderId", orderID)
		form.Add("resultCode", "00")
		form.Add("reference", "REF-DUITKU-INTEGRATION-001")
		form.Add("signature", sig)

		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", strings.NewReader(form.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK || w.Body.String() != "OK" {
			t.Fatalf("ekspektasi idempoten respons 200 OK, didapat: %d", w.Code)
		}
	})

	// 6. Uji Webhook Tampered Signature Ditolak (400)
	t.Run("Webhook dengan Nominal Dipalsukan (Tampered Amount) Ditolak (400)", func(t *testing.T) {
		// Signature dihitung untuk 75000, namun attacker mencoba mengubah amount menjadi 10000
		sig := duitkuClient.CalculateCallbackSignature("75000", orderID)

		form := url.Values{}
		form.Add("merchantCode", merchantCode)
		form.Add("amount", "10000") // nilai dimanipulasi
		form.Add("merchantOrderId", orderID)
		form.Add("resultCode", "00")
		form.Add("signature", sig)

		req := httptest.NewRequest(http.MethodPost, "/api/v1/payments/duitku/callback", strings.NewReader(form.Encode()))
		req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi status 400 Bad Request pada data tampered, didapat: %d", w.Code)
		}
	})

	// 7. Uji Pengecekan Status Transaksi
	t.Run("Check Status Transaksi Terverifikasi", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/payments/duitku/status/"+orderID, nil)
		req.Header.Set("Authorization", "Bearer "+accessToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK pada check status, didapat: %d", w.Code)
		}
	})

	// 8. Uji Pengambilan Saluran Pembayaran Publik
	t.Run("Get Payment Methods Mengembalikan Saluran Lengkap", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/payments/duitku/methods?amount=75000", nil)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK pada get methods, didapat: %d", w.Code)
		}
	})
}
