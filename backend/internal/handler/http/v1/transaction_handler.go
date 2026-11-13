// Handler endpoint transaksi kasir (POS) dan nota belanja (TMG-38, TMG-39, TMG-43 / TMG-38, TMG-39)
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

// TransactionHandler menangani rute HTTP untuk transaksi kasir (POS) dan penerbitan nota.
type TransactionHandler struct {
	txUsecase usecase.TransactionUsecase
}

// NewTransactionHandler membuat instance TransactionHandler baru.
func NewTransactionHandler(txUsecase usecase.TransactionUsecase) *TransactionHandler {
	return &TransactionHandler{txUsecase: txUsecase}
}

// CreateTransaction menangani POST /api/v1/transactions (Checkout Kasir POS - TMG-38, TMG-39 / TMG-39).
func (h *TransactionHandler) CreateTransaction(c *gin.Context) {
	cashierID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		pkgResponse.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.CreateTransactionRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload transaksi kasir tidak valid", err.Error())
		return
	}

	tx, err := h.txUsecase.CreateTransaction(c.Request.Context(), cashierID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal memproses transaksi kasir")
		return
	}

	pkgResponse.Created(c, "transaksi kasir berhasil diproses", response.ToReceiptResponse(tx))
}

// GetTransaction menangani GET /api/v1/transactions/:id (Data nota transaksi - TMG-43 / TMG-43).
func (h *TransactionHandler) GetTransaction(c *gin.Context) {
	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		pkgResponse.BadRequest(c, "format id transaksi tidak valid", nil)
		return
	}

	tx, err := h.txUsecase.GetTransactionByID(c.Request.Context(), id)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil data transaksi")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil data transaksi", response.ToReceiptResponse(tx))
}

// GetTransactionByCode menangani GET /api/v1/transactions/code/:code (Pencarian nota berdasarkan nomor struk).
func (h *TransactionHandler) GetTransactionByCode(c *gin.Context) {
	code := c.Param("code")
	if code == "" {
		pkgResponse.BadRequest(c, "nomor kode transaksi tidak boleh kosong", nil)
		return
	}

	tx, err := h.txUsecase.GetTransactionByCode(c.Request.Context(), code)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil data transaksi berdasarkan kode")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil data transaksi", response.ToReceiptResponse(tx))
}

// ListTransactions menangani GET /api/v1/transactions (Riwayat transaksi kasir untuk kasir & owner).
func (h *TransactionHandler) ListTransactions(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "10"))

	var cashierID *uuid.UUID
	if cashierStr := c.Query("cashier_id"); cashierStr != "" {
		if cid, err := uuid.Parse(cashierStr); err == nil {
			cashierID = &cid
		}
	}

	filter := request.TransactionFilter{
		CashierID: cashierID,
		Page:      page,
		Limit:     limit,
	}

	transactions, total, err := h.txUsecase.ListTransactions(c.Request.Context(), filter)
	if err != nil {
		pkgResponse.InternalServerError(c, "gagal mengambil riwayat transaksi")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil riwayat transaksi", gin.H{
		"items": response.ToTransactionResponseList(transactions),
		"total": total,
		"page":  page,
		"limit": limit,
	})
}
