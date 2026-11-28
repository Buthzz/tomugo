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
