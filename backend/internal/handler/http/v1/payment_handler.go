// HTTP Handler untuk endpoint pembayaran Duitku Gateway
package v1

import (
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/dto/request"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
	"tomugo/backend/internal/pkg/response"
	"tomugo/backend/internal/service"
)

// PaymentHandler mengelola seluruh endpoint transaksi pembayaran online Duitku.
type PaymentHandler struct {
	paymentService service.PaymentService
}

// NewPaymentHandler membuat instance handler pembayaran baru.
func NewPaymentHandler(svc service.PaymentService) *PaymentHandler {
	return &PaymentHandler{
		paymentService: svc,
	}
}

// CreateInvoice membuat invoice atau tagihan baru via Duitku API v2.
// POST /api/v1/payments/duitku/inquiry
func (h *PaymentHandler) CreateInvoice(c *gin.Context) {
	var req request.CreateInvoiceRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		_ = c.Error(appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, "payload pembuatan invoice tidak valid"))
		return
	}

	result, err := h.paymentService.CreateInvoice(c.Request.Context(), req)
	if err != nil {
		_ = c.Error(err)
		return
	}

	response.Success(c, http.StatusCreated, "invoice Duitku berhasil dibuat", result)
}

// Callback menerima webhook notifikasi pembayaran dari Duitku.
// POST /api/v1/payments/duitku/callback
// Wajib merespons HTTP 200 dengan text body "OK" jika verifikasi signature berhasil.
func (h *PaymentHandler) Callback(c *gin.Context) {
	var payload request.DuitkuCallbackPayload

	// Gin ShouldBind mendukung x-www-form-urlencoded dan application/json
	if err := c.ShouldBind(&payload); err != nil || payload.MerchantOrderId == "" {
		// Fallback pembacaan form-data langsung
		payload = request.DuitkuCallbackPayload{
			MerchantCode:    c.PostForm("merchantCode"),
			Amount:          c.PostForm("amount"),
			MerchantOrderId: c.PostForm("merchantOrderId"),
			ProductDetail:   c.PostForm("productDetail"),
			AdditionalParam: c.PostForm("additionalParam"),
			PaymentCode:     c.PostForm("paymentCode"),
			ResultCode:      c.PostForm("resultCode"),
			MerchantUserId:  c.PostForm("merchantUserId"),
			Reference:       c.PostForm("reference"),
			Signature:       c.PostForm("signature"),
			Publisher:       c.PostForm("publisher"),
		}
	}

	if payload.MerchantOrderId == "" {
		logger.Warn("menerima callback Duitku dengan data kosong")
		c.String(http.StatusBadRequest, "BAD_REQUEST_EMPTY_PAYLOAD")
		return
	}

	if err := h.paymentService.ProcessCallback(c.Request.Context(), payload); err != nil {
		logger.Warn("gagal memproses callback Duitku", "error", err)
		c.String(http.StatusBadRequest, "BAD_SIGNATURE")
		return
	}

	// Sesuai standar Duitku docs: respons HTTP 200 teks murni "OK"
	c.String(http.StatusOK, "OK")
}

// CheckStatus memeriksa status transaksi terkini dari Duitku.
// GET /api/v1/payments/duitku/status/:orderId
func (h *PaymentHandler) CheckStatus(c *gin.Context) {
	orderId := c.Param("orderId")
	if orderId == "" {
		_ = c.Error(appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, "orderId tidak boleh kosong"))
		return
	}

	status, err := h.paymentService.CheckStatus(c.Request.Context(), orderId)
	if err != nil {
		_ = c.Error(err)
		return
	}

	response.Success(c, http.StatusOK, "status pembayaran berhasil diverifikasi", status)
}

// GetPaymentMethods mengambil daftar metode pembayaran yang aktif beserta estimasi biaya.
// GET /api/v1/payments/duitku/methods?amount=50000
func (h *PaymentHandler) GetPaymentMethods(c *gin.Context) {
	amountStr := c.DefaultQuery("amount", "10000")
	amount, err := strconv.Atoi(amountStr)
	if err != nil || amount <= 0 {
		amount = 10000
	}

	methods, err := h.paymentService.GetPaymentMethods(c.Request.Context(), amount)
	if err != nil {
		_ = c.Error(err)
		return
	}

	response.Success(c, http.StatusOK, "daftar metode pembayaran berhasil diambil", methods)
}

// VerifyOrderPayment adalah endpoint fallback untuk verifikasi status pembayaran pesanan secara proaktif ke Duitku.
// POST /api/v1/orders/:id/verify-payment
func (h *PaymentHandler) VerifyOrderPayment(c *gin.Context) {
	orderID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		_ = c.Error(appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, "ID pesanan tidak valid"))
		return
	}

	res, svcErr := h.paymentService.VerifyOrderPayment(c.Request.Context(), orderID)
	if svcErr != nil {
		_ = c.Error(svcErr)
		return
	}

	response.Success(c, http.StatusOK, "verifikasi status pembayaran pesanan selesai", res)
}
