// Kontrak interface repository laporan dan analitik toko (TMG-83, TMG-84)
package repository

import (
	"context"
	"time"

	"tomugo/backend/internal/domain/entity"
)

// ReportRepository mendefinisikan operasi pembacaan data analitik laporan pemilik toko.
type ReportRepository interface {
	// GetTopProducts mengambil daftar produk dengan jumlah terjual terbanyak pada rentang waktu tertentu (kasir POS + order online).
	GetTopProducts(ctx context.Context, startTime, endTime time.Time, limit int) ([]entity.TopProduct, error)

	// GetSalesReport mengambil ringkasan penjualan (POS tunai/non-tunai & online) serta laba historis (BIGINT Rupiah, zona Asia/Jakarta).
	GetSalesReport(ctx context.Context, startTime, endTime time.Time) (*entity.SalesReport, error)
}
