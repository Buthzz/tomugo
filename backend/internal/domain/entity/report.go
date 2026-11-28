// Entitas domain laporan dan analitik produk terlaris (TMG-83, TMG-84)
package entity

import "github.com/google/uuid"

// Konstanta periode laporan produk terlaris.
const (
	ReportPeriodWeek  = "week"
	ReportPeriodMonth = "month"
)

// TopProduct merepresentasikan ringkasan produk terlaris dari gabungan transaksi kasir POS dan pesanan online.
type TopProduct struct {
	ProductID    uuid.UUID `json:"product_id"`
	Name         string    `json:"name"`
	Category     string    `json:"category"`
	ImageURL     string    `json:"image_url,omitempty"`
	Unit         string    `json:"unit"`
	TotalSold    int64     `json:"total_sold"`
	TotalRevenue int64     `json:"total_revenue"`
}
