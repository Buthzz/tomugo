// Entitas domain laporan dan analitik produk terlaris (TMG-83, TMG-84)
package entity

import "github.com/google/uuid"

// Konstanta periode laporan produk terlaris & laporan penjualan laba (TMG-80, TMG-84).
const (
	ReportPeriodToday   = "today"
	ReportPeriodDaily   = "daily"
	ReportPeriodWeek    = "week"
	ReportPeriodWeekly  = "weekly"
	ReportPeriodMonth   = "month"
	ReportPeriodMonthly = "monthly"
	ReportPeriodCustom  = "custom"
)

// DailySalesPoint merepresentasikan agregasi pendapatan, HPP, dan transaksi per tanggal (Asia/Jakarta).
type DailySalesPoint struct {
	Date             string `json:"date"` // Format YYYY-MM-DD (WIB)
	Revenue          int64  `json:"revenue"`
	CostOfGoods      int64  `json:"cost_of_goods"`
	GrossProfit      int64  `json:"gross_profit"`
	TransactionCount int64  `json:"transaction_count"`
}

// MissingCostProduct menandai produk terjual yang belum memiliki HPP (buy_price <= 0) agar Owner tidak tertipu laba semu.
type MissingCostProduct struct {
	ProductID uuid.UUID `json:"product_id"`
	Name      string    `json:"name"`
	QtySold   int64     `json:"qty_sold"`
}

// SalesReport merepresentasikan ringkasan laporan penjualan & laba kotor berbasis integer Rupiah (BIGINT, tanpa float64).
type SalesReport struct {
	POSCashRevenue      int64                `json:"pos_cash_revenue"`
	POSNonCashRevenue   int64                `json:"pos_non_cash_revenue"`
	POSTransactionCount int64                `json:"pos_transaction_count"`
	OnlineOrderRevenue  int64                `json:"online_order_revenue"`
	OnlineOrderCount    int64                `json:"online_order_count"`
	TotalRevenue        int64                `json:"total_revenue"`
	TotalCost           int64                `json:"total_cost"`
	GrossProfit         int64                `json:"gross_profit"`
	TotalTransactions   int64                `json:"total_transactions"`
	DailyPoints         []DailySalesPoint    `json:"daily_points"`
	TopProducts         []TopProduct         `json:"top_products"`
	MissingCostProducts []MissingCostProduct `json:"missing_cost_products"`
}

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
