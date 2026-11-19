// Handler HTTP untuk pemesanan online dan riwayat status pesanan (TMG-58, TMG-59)
package v1

import (
	"errors"
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// OrderHandler menangani rute HTTP untuk pesanan belanja online dan manajemen status operasional toko.
type OrderHandler struct {
	orderUsecase usecase.OrderUsecase
}

// NewOrderHandler membuat instance baru OrderHandler.
func NewOrderHandler(orderUsecase usecase.OrderUsecase) *OrderHandler {
	return &OrderHandler{orderUsecase: orderUsecase}
}

// CreateOrder menangani POST /api/v1/orders (Pembuatan pesanan online oleh pembeli - TMG-58 / PPL-14).
func (h *OrderHandler) CreateOrder(c *gin.Context) {
	buyerID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi autentikasi tidak valid")
		return
	}

	var req request.CreateOrderRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload pesanan online tidak valid", err.Error())
		return
	}

	order, err := h.orderUsecase.CreateOrder(c.Request.Context(), buyerID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal memproses pembuatan pesanan")
		return
	}

	pkgResponse.Created(c, "pesanan belanja berhasil dibuat", response.FromOrderEntityToResponse(order))
}

// ListBuyerOrders menangani GET /api/v1/orders (Riwayat belanja pembeli terurut terbaru - PPL-14, PPL-15).
func (h *OrderHandler) ListBuyerOrders(c *gin.Context) {
	buyerID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi autentikasi tidak valid")
		return
	}

	filter := request.OrderFilter{
		Page:  1,
		Limit: 10,
	}

	if pageStr := c.Query("page"); pageStr != "" {
		if p, err := strconv.Atoi(pageStr); err == nil && p > 0 {
			filter.Page = p
		}
	}
	if limitStr := c.Query("limit"); limitStr != "" {
		if l, err := strconv.Atoi(limitStr); err == nil && l > 0 {
			filter.Limit = l
		}
	}
	if statusStr := c.Query("status"); statusStr != "" {
		st := entity.OrderStatus(statusStr)
		filter.Status = &st
	}

	orders, pagination, err := h.orderUsecase.ListBuyerOrders(c.Request.Context(), buyerID, filter)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil riwayat pesanan pembeli")
		return
	}

	pkgResponse.Success(c, http.StatusOK, "daftar riwayat pesanan belanja pembeli", gin.H{
		"items":      orders,
		"pagination": pagination,
	})
}

// GetOrderDetail menangani GET /api/v1/orders/:id (Detail pesanan pembeli & toko - PPL-14, PPL-15).
func (h *OrderHandler) GetOrderDetail(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi autentikasi tidak valid")
		return
	}

	userRole, err := middleware.GetUserRoleFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "peran pengguna tidak valid")
		return
	}

	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		pkgResponse.BadRequest(c, "format ID pesanan tidak valid", nil)
		return
	}

	order, err := h.orderUsecase.GetOrderByID(c.Request.Context(), id, userID, userRole)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil detail pesanan")
		return
	}

	pkgResponse.OK(c, "detail data pesanan berhasil dimuat", response.FromOrderEntityToResponse(order))
}

// ListStoreOrders menangani GET /api/v1/orders/store (Daftar pesanan toko & filter perlu diantar desa - PPL-16, PPL-17).
func (h *OrderHandler) ListStoreOrders(c *gin.Context) {
	filter := request.StoreOrderFilter{
		Page:  1,
		Limit: 10,
	}

	if pageStr := c.Query("page"); pageStr != "" {
		if p, err := strconv.Atoi(pageStr); err == nil && p > 0 {
			filter.Page = p
		}
	}
	if limitStr := c.Query("limit"); limitStr != "" {
		if l, err := strconv.Atoi(limitStr); err == nil && l > 0 {
			filter.Limit = l
		}
	}
	if statusStr := c.Query("status"); statusStr != "" {
		st := entity.OrderStatus(statusStr)
		filter.Status = &st
	}
	if delTypeStr := c.Query("delivery_type"); delTypeStr != "" {
		dt := entity.DeliveryType(delTypeStr)
		filter.DeliveryType = &dt
	}
	if delOnlyStr := c.Query("delivery_only"); delOnlyStr != "" {
		isDelOnly := delOnlyStr == "true" || delOnlyStr == "1"
		filter.DeliveryOnly = &isDelOnly
	}
	if searchStr := c.Query("search"); searchStr != "" {
		filter.Search = searchStr
	}

	orders, pagination, err := h.orderUsecase.ListStoreOrders(c.Request.Context(), filter)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil daftar pesanan toko")
		return
	}

	pkgResponse.Success(c, http.StatusOK, "daftar pesanan toko dan pengantaran", gin.H{
		"items":      orders,
		"pagination": pagination,
	})
}

// UpdateOrderStatus menangani PATCH /api/v1/orders/store/:id/status (Kasir memproses pesanan dan mutasi status - PPL-16, PPL-17).
func (h *OrderHandler) UpdateOrderStatus(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi autentikasi tidak valid")
		return
	}

	userRole, err := middleware.GetUserRoleFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "peran pengguna tidak valid")
		return
	}

	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		pkgResponse.BadRequest(c, "format ID pesanan tidak valid", nil)
		return
	}

	var req request.UpdateOrderStatusRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload status pesanan tidak valid", err.Error())
		return
	}

	order, err := h.orderUsecase.UpdateOrderStatus(c.Request.Context(), id, req, userID, userRole)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal memperbarui status pesanan")
		return
	}

	pkgResponse.OK(c, "status pesanan berhasil diperbarui", response.FromOrderEntityToResponse(order))
}
