// Handler endpoint laporan dan produk terlaris khusus Owner (TMG-83, TMG-84)
package v1

import (
	"errors"
	"strconv"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/usecase"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// ReportHandler menangani rute HTTP untuk laporan penjualan dan produk terlaris.
type ReportHandler struct {
	reportUsecase usecase.ReportUsecase
}

// NewReportHandler membuat instance ReportHandler baru.
func NewReportHandler(reportUsecase usecase.ReportUsecase) *ReportHandler {
	return &ReportHandler{reportUsecase: reportUsecase}
}

// GetTopProducts menangani GET /api/v1/reports/top-products?period=week|month&limit=5 (Khusus Owner - TMG-84).
func (h *ReportHandler) GetTopProducts(c *gin.Context) {
	period := c.DefaultQuery("period", "week")
	limit := 5
	if limitStr := c.Query("limit"); limitStr != "" {
		parsedLimit, err := strconv.Atoi(limitStr)
		if err != nil || parsedLimit <= 0 {
			pkgResponse.BadRequest(c, "parameter limit harus berupa angka positif", nil)
			return
		}
		limit = parsedLimit
	}

	res, err := h.reportUsecase.GetTopProducts(c.Request.Context(), period, limit)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil data produk terlaris")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil daftar produk terlaris", res)
}

// GetSalesReport menangani GET /api/v1/reports/sales?period=daily|weekly|monthly&start_date=YYYY-MM-DD&end_date=YYYY-MM-DD (Khusus Owner - TMG-80).
func (h *ReportHandler) GetSalesReport(c *gin.Context) {
	period := c.Query("period")
	startDate := c.Query("start_date")
	endDate := c.Query("end_date")

	res, err := h.reportUsecase.GetSalesReport(c.Request.Context(), period, startDate, endDate)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		pkgResponse.InternalServerError(c, "gagal mengambil data laporan penjualan")
		return
	}

	pkgResponse.OK(c, "berhasil mengambil laporan penjualan dan laba", res)
}
