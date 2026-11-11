// Struktur response produk dan peringatan stok
package response

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// ProductResponse adalah payload respons data produk lengkap internal.
type ProductResponse struct {
	ID           uuid.UUID `json:"id"`
	Name         string    `json:"name"`
	Description  string    `json:"description,omitempty"`
	ImageURL     string    `json:"image_url,omitempty"`
	SellPrice    float64   `json:"sell_price"`
	BuyPrice     float64   `json:"buy_price"`
	Stock        int       `json:"stock"`
	MinStock     int       `json:"min_stock"`
	Unit         string    `json:"unit"`
	IsActive     bool      `json:"is_active"`
	IsLowStock   bool      `json:"is_low_stock"`
	RestockAlert string    `json:"restock_alert"`
	CreatedBy    uuid.UUID `json:"created_by"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

// LowStockAlertResponse adalah DTO untuk daftar peringatan stok menipis khusus dashboard Owner (PPL-08 / TMG-36, TMG-37).
type LowStockAlertResponse struct {
	ID           uuid.UUID `json:"id"`
	Name         string    `json:"name"`
	Description  string    `json:"description,omitempty"`
	ImageURL     string    `json:"image_url,omitempty"`
	Stock        int       `json:"stock"`
	MinStock     int       `json:"min_stock"`
	Unit         string    `json:"unit"`
	SellPrice    float64   `json:"sell_price"`
	BuyPrice     float64   `json:"buy_price"`
	IsLowStock   bool      `json:"is_low_stock"`
	RestockAlert string    `json:"restock_alert"` // "Segera restock" atau "Habis"
	DeficitStock int       `json:"deficit_stock"` // Berapa unit yang dibutuhkan agar mencapai batas minimum aman
	UpdatedAt    time.Time `json:"updated_at"`
}

// LowStockSummaryResponse adalah payload ringkasan peringatan stok untuk dashboard Owner (PPL-08 / TMG-36).
type LowStockSummaryResponse struct {
	TotalLowStock   int                     `json:"total_low_stock"`
	TotalOutOfStock int                     `json:"total_out_of_stock"`
	TotalAlerts     int                     `json:"total_alerts"`
	Items           []LowStockAlertResponse `json:"items"`
}

// FromProductEntity mengonversi entity.Product ke ProductResponse lengkap dengan status peringatan restock.
func FromProductEntity(p *entity.Product) ProductResponse {
	return ProductResponse{
		ID:           p.ID,
		Name:         p.Name,
		Description:  p.Description,
		ImageURL:     p.ImageURL,
		SellPrice:    p.SellPrice,
		BuyPrice:     p.BuyPrice,
		Stock:        p.Stock,
		MinStock:     p.MinStock,
		Unit:         p.Unit,
		IsActive:     p.IsActive,
		IsLowStock:   p.IsLowStock(),
		RestockAlert: p.RestockAlertStatus(),
		CreatedBy:    p.CreatedBy,
		CreatedAt:    p.CreatedAt,
		UpdatedAt:    p.UpdatedAt,
	}
}

// FromProductEntityToLowStockAlert mengonversi entity.Product ke LowStockAlertResponse.
func FromProductEntityToLowStockAlert(p *entity.Product) LowStockAlertResponse {
	return LowStockAlertResponse{
		ID:           p.ID,
		Name:         p.Name,
		Description:  p.Description,
		ImageURL:     p.ImageURL,
		Stock:        p.Stock,
		MinStock:     p.MinStock,
		Unit:         p.Unit,
		SellPrice:    p.SellPrice,
		BuyPrice:     p.BuyPrice,
		IsLowStock:   p.IsLowStock(),
		RestockAlert: p.RestockAlertStatus(),
		DeficitStock: p.DeficitStock(),
		UpdatedAt:    p.UpdatedAt,
	}
}
