// Kontrak interface use case laporan dan analitik pemilik toko (TMG-83, TMG-84)
package usecase

import (
	"context"

	"tomugo/backend/internal/dto/response"
)

// ReportUsecase mendefinisikan logika bisnis laporan penjualan dan analitik produk terlaris.
type ReportUsecase interface {
	// GetTopProducts mengembalikan daftar produk terlaris berdasarkan periode ("week" atau "month").
	GetTopProducts(ctx context.Context, period string, limit int) (*response.TopProductsResponse, error)

	// GetSalesReport mengembalikan laporan penjualan & laba kotor pemilik toko (TMG-80 / PPL-26, PPL-27).
	GetSalesReport(ctx context.Context, period, startDate, endDate string) (*response.SalesReportResponse, error)
}
