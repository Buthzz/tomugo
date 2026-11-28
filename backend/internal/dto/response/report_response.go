// Struktur response laporan dan produk terlaris untuk dashboard Owner (TMG-83, TMG-84)
package response

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// TopProductItemResponse merepresentasikan satu baris produk terlaris pada periode terpilih.
type TopProductItemResponse struct {
	Rank         int       `json:"rank"`
	ProductID    uuid.UUID `json:"product_id"`
	Name         string    `json:"name"`
	Category     string    `json:"category"`
	ImageURL     string    `json:"image_url,omitempty"`
	Unit         string    `json:"unit"`
	TotalSold    int64     `json:"total_sold"`
	TotalRevenue int64     `json:"total_revenue"`
}

// TopProductsResponse adalah payload respons endpoint produk terlaris (maksimal 5 produk sesuai PPL-28).
type TopProductsResponse struct {
	Period     string                   `json:"period"`
	StartDate  time.Time                `json:"start_date"`
	EndDate    time.Time                `json:"end_date"`
	TotalItems int                      `json:"total_items"`
	Items      []TopProductItemResponse `json:"items"`
}

// ToTopProductsResponse memetakan daftar entity.TopProduct ke DTO TopProductsResponse dengan anti-null slice.
func ToTopProductsResponse(period string, startDate, endDate time.Time, products []entity.TopProduct) *TopProductsResponse {
	items := make([]TopProductItemResponse, 0, len(products))
	for i, p := range products {
		items = append(items, TopProductItemResponse{
			Rank:         i + 1,
			ProductID:    p.ProductID,
			Name:         p.Name,
			Category:     p.Category,
			ImageURL:     p.ImageURL,
			Unit:         p.Unit,
			TotalSold:    p.TotalSold,
			TotalRevenue: p.TotalRevenue,
		})
	}

	return &TopProductsResponse{
		Period:     period,
		StartDate:  startDate,
		EndDate:    endDate,
		TotalItems: len(items),
		Items:      items,
	}
}

// DailySalesPointResponse merepresentasikan titik data grafik harian laporan penjualan (WIB).
type DailySalesPointResponse struct {
	Date             string `json:"date"`
	Revenue          int64  `json:"revenue"`
	CostOfGoods      int64  `json:"cost_of_goods"`
	GrossProfit      int64  `json:"gross_profit"`
	TransactionCount int64  `json:"transaction_count"`
	FormattedRevenue string `json:"formatted_revenue"`
	FormattedProfit  string `json:"formatted_gross_profit"`
}

// MissingCostProductResponse menandai produk terjual yang belum memiliki harga modal (HPP).
type MissingCostProductResponse struct {
	ProductID uuid.UUID `json:"product_id"`
	Name      string    `json:"name"`
	QtySold   int64     `json:"qty_sold"`
}

// SalesReportResponse adalah respons lengkap laporan penjualan & laba kotor Owner (TMG-80 / PPL-26, PPL-27).
type SalesReportResponse struct {
	Period                 string                       `json:"period"`
	Timezone               string                       `json:"timezone"`
	StartDate              time.Time                    `json:"start_date"`
	EndDate                time.Time                    `json:"end_date"`
	POSCashRevenue         int64                        `json:"pos_cash_revenue"`
	POSNonCashRevenue      int64                        `json:"pos_non_cash_revenue"`
	POSTransactionCount    int64                        `json:"pos_transaction_count"`
	OnlineOrderRevenue     int64                        `json:"online_order_revenue"`
	OnlineOrderCount       int64                        `json:"online_order_count"`
	TotalRevenue           int64                        `json:"total_revenue"`
	TotalCost              int64                        `json:"total_cost"`
	GrossProfit            int64                        `json:"gross_profit"`
	GrossMarginBasisPoints int64                        `json:"gross_margin_bps"`
	TotalTransactions      int64                        `json:"total_transactions"`
	FormattedPOSCash       string                       `json:"formatted_pos_cash_revenue"`
	FormattedPOSNonCash    string                       `json:"formatted_pos_non_cash_revenue"`
	FormattedOnlineRevenue string                       `json:"formatted_online_order_revenue"`
	FormattedTotalRevenue  string                       `json:"formatted_total_revenue"`
	FormattedTotalCost     string                       `json:"formatted_total_cost"`
	FormattedGrossProfit   string                       `json:"formatted_gross_profit"`
	DailyPoints            []DailySalesPointResponse    `json:"daily_points"`
	TopProducts            []TopProductItemResponse     `json:"top_products"`
	MissingCostProducts    []MissingCostProductResponse `json:"missing_cost_products"`
}

// ToSalesReportResponse memetakan entity.SalesReport ke DTO JSON aman (slice non-nil, integer Rupiah).
func ToSalesReportResponse(period string, startDate, endDate time.Time, r *entity.SalesReport) *SalesReportResponse {
	if r == nil {
		r = &entity.SalesReport{}
	}

	daily := make([]DailySalesPointResponse, 0, len(r.DailyPoints))
	for _, pt := range r.DailyPoints {
		daily = append(daily, DailySalesPointResponse{
			Date:             pt.Date,
			Revenue:          pt.Revenue,
			CostOfGoods:      pt.CostOfGoods,
			GrossProfit:      pt.GrossProfit,
			TransactionCount: pt.TransactionCount,
			FormattedRevenue: FormatRupiah(pt.Revenue),
			FormattedProfit:  FormatRupiah(pt.GrossProfit),
		})
	}

	topItems := make([]TopProductItemResponse, 0, len(r.TopProducts))
	for i, p := range r.TopProducts {
		topItems = append(topItems, TopProductItemResponse{
			Rank:         i + 1,
			ProductID:    p.ProductID,
			Name:         p.Name,
			Category:     p.Category,
			ImageURL:     p.ImageURL,
			Unit:         p.Unit,
			TotalSold:    p.TotalSold,
			TotalRevenue: p.TotalRevenue,
		})
	}

	missing := make([]MissingCostProductResponse, 0, len(r.MissingCostProducts))
	for _, m := range r.MissingCostProducts {
		missing = append(missing, MissingCostProductResponse{
			ProductID: m.ProductID,
			Name:      m.Name,
			QtySold:   m.QtySold,
		})
	}

	var marginBps int64
	if r.TotalRevenue > 0 {
		marginBps = (r.GrossProfit * 10000) / r.TotalRevenue
	}

	return &SalesReportResponse{
		Period:                 period,
		Timezone:               "Asia/Jakarta",
		StartDate:              startDate,
		EndDate:                endDate,
		POSCashRevenue:         r.POSCashRevenue,
		POSNonCashRevenue:      r.POSNonCashRevenue,
		POSTransactionCount:    r.POSTransactionCount,
		OnlineOrderRevenue:     r.OnlineOrderRevenue,
		OnlineOrderCount:       r.OnlineOrderCount,
		TotalRevenue:           r.TotalRevenue,
		TotalCost:              r.TotalCost,
		GrossProfit:            r.GrossProfit,
		GrossMarginBasisPoints: marginBps,
		TotalTransactions:      r.TotalTransactions,
		FormattedPOSCash:       FormatRupiah(r.POSCashRevenue),
		FormattedPOSNonCash:    FormatRupiah(r.POSNonCashRevenue),
		FormattedOnlineRevenue: FormatRupiah(r.OnlineOrderRevenue),
		FormattedTotalRevenue:  FormatRupiah(r.TotalRevenue),
		FormattedTotalCost:     FormatRupiah(r.TotalCost),
		FormattedGrossProfit:   FormatRupiah(r.GrossProfit),
		DailyPoints:            daily,
		TopProducts:            topItems,
		MissingCostProducts:    missing,
	}
}
