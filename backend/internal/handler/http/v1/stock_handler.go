// Handler endpoint manajemen dan mutasi stok barang (TMG-33, TMG-33 / TMG-33)
package v1

import (
	"errors"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// StockHandler menangani request HTTP untuk manajemen stok barang dan riwayat mutasi.
type StockHandler struct {
	stockUsecase usecase.StockUsecase
}

// NewStockHandler membuat instance StockHandler baru.
func NewStockHandler(stockUsecase usecase.StockUsecase) *StockHandler {
	return &StockHandler{stockUsecase: stockUsecase}
}

// AddStock menangani POST /api/v1/stocks/add (Pencatatan barang masuk / restock - TMG-33 / TMG-33).
func (h *StockHandler) AddStock(c *gin.Context) {
	operatorID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.AddStockRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload penambahan stok tidak valid", err.Error())
		return
	}
	req.OperatorID = operatorID

	movement, err := h.stockUsecase.AddStock(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal menambahkan stok barang")
		return
	}

	pkgResponse.OK(c, "stok berhasil ditambahkan", response.ToStockMovementResponse(movement))
}

// DeductStock menangani POST /api/v1/stocks/deduct (Pengurangan stok kasir/manual - TMG-33 / TMG-33).
func (h *StockHandler) DeductStock(c *gin.Context) {
	operatorID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.DeductStockRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload pengurangan stok tidak valid", err.Error())
		return
	}
	req.OperatorID = operatorID

	movement, err := h.stockUsecase.DeductStock(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengurangi stok barang")
		return
	}

	pkgResponse.OK(c, "stok berhasil dikurangi", response.ToStockMovementResponse(movement))
}

// AdjustStock menangani POST /api/v1/stocks/adjust (Penyesuaian stok opname / barang rusak - TMG-33).
func (h *StockHandler) AdjustStock(c *gin.Context) {
	operatorID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.AdjustStockRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload penyesuaian stok tidak valid", err.Error())
		return
	}
	req.OperatorID = operatorID

	movement, err := h.stockUsecase.AdjustStock(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal menyesuaikan stok barang")
		return
	}

	pkgResponse.OK(c, "stok berhasil disesuaikan", response.ToStockMovementResponse(movement))
}

// GetMovements menangani GET /api/v1/stocks/movements/:id atau GET /api/v1/products/:id/movements.
func (h *StockHandler) GetMovements(c *gin.Context) {
	idStr := c.Param("id")
	if idStr == "" {
		idStr = c.Param("productId")
	}

	productID, err := uuid.Parse(idStr)
	if err != nil {
		pkgResponse.BadRequest(c, "format id produk tidak valid", nil)
		return
	}

	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "10"))
	offset, _ := strconv.Atoi(c.DefaultQuery("offset", "0"))

	movements, total, err := h.stockUsecase.GetStockMovements(c.Request.Context(), productID, limit, offset)
	if err != nil {
		pkgResponse.InternalServerError(c, "gagal mengambil riwayat mutasi stok")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil riwayat mutasi stok", gin.H{
		"items":  response.ToStockMovementResponseList(movements),
		"total":  total,
		"limit":  limit,
		"offset": offset,
	})
}
