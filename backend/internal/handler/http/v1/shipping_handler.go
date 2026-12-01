// Handler HTTP endpoint opsi pengiriman, kalkulasi ongkos kirim Biteship, booking resi, dan webhook kurir (TMG-74)
package v1

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// ShippingHandler mengelola endpoint ongkos kirim dan webhook pengiriman Biteship.
type ShippingHandler struct {
	shippingUsecase usecase.ShippingUsecase
}

// NewShippingHandler membuat instance ShippingHandler baru.
func NewShippingHandler(shippingUsecase usecase.ShippingUsecase) *ShippingHandler {
	return &ShippingHandler{shippingUsecase: shippingUsecase}
}

// CalculateRates menangani POST /api/v1/shipping/rates.
func (h *ShippingHandler) CalculateRates(c *gin.Context) {
	var req request.CalculateShippingRatesRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload perhitungan ongkos kirim tidak valid", nil)
		return
	}

	res, err := h.shippingUsecase.CalculateRates(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal menghitung opsi ongkos kirim")
		return
	}

	pkgResponse.OK(c, "berhasil menghitung opsi ongkos kirim", res)
}

// BookCourier menangani POST /api/v1/orders/:id/book-courier untuk menerbitkan resi Biteship pasca-pembayaran.
func (h *ShippingHandler) BookCourier(c *gin.Context) {
	orderID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		pkgResponse.BadRequest(c, "ID pesanan tidak valid", nil)
		return
	}

	var req request.BookCourierRequest
	_ = c.ShouldBindJSON(&req)

	order, svcErr := h.shippingUsecase.BookCourierShipment(c.Request.Context(), orderID, req)
	if svcErr != nil {
		var appErr *appErrors.AppError
		if errors.As(svcErr, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal membooking resi pengiriman Biteship")
		return
	}

	pkgResponse.OK(c, "resi pengiriman Biteship berhasil diterbitkan", response.FromOrderEntityToResponse(order))
}

// UpdateOrderWaybill menangani PATCH /api/v1/orders/store/:id/waybill untuk mencatat/mengubah nomor resi kurir secara manual (TMG-78 / PPL-24).
func (h *ShippingHandler) UpdateOrderWaybill(c *gin.Context) {
	orderID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		pkgResponse.BadRequest(c, "ID pesanan tidak valid", nil)
		return
	}

	var req request.UpdateOrderWaybillRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "nomor resi wajib diisi dengan format yang valid", nil)
		return
	}

	order, svcErr := h.shippingUsecase.UpdateOrderWaybill(c.Request.Context(), orderID, req)
	if svcErr != nil {
		var appErr *appErrors.AppError
		if errors.As(svcErr, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal menyimpan nomor resi pesanan")
		return
	}

	pkgResponse.OK(c, "nomor resi pesanan berhasil dicatat", response.FromOrderEntityToResponse(order))
}

// HandleWebhook menangani POST /api/v1/shipping/biteship/webhook dengan proteksi status monoton & order.price.
func (h *ShippingHandler) HandleWebhook(c *gin.Context) {
	rawBody, err := io.ReadAll(io.LimitReader(c.Request.Body, 1<<20))
	if err != nil || len(rawBody) == 0 {
		c.String(http.StatusBadRequest, "EMPTY_BODY")
		return
	}

	var payload request.BiteshipWebhookPayload
	if uErr := json.Unmarshal(rawBody, &payload); uErr != nil {
		c.String(http.StatusBadRequest, "INVALID_JSON")
		return
	}

	sig := c.GetHeader("X-Biteship-Signature")
	if svcErr := h.shippingUsecase.HandleWebhook(c.Request.Context(), rawBody, sig, payload); svcErr != nil {
		var appErr *appErrors.AppError
		if errors.As(svcErr, &appErr) && appErr.HTTPStatus == http.StatusUnauthorized {
			c.String(http.StatusUnauthorized, "INVALID_SIGNATURE")
			return
		}
		c.String(http.StatusBadRequest, "WEBHOOK_ERROR")
		return
	}

	c.String(http.StatusOK, "OK")
}
