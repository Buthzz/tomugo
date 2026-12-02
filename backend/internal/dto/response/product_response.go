// Struktur response produk, katalog publik, dan peringatan stok
package response

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// ProductResponse adalah payload respons data produk lengkap internal (khusus manajemen toko/Owner).
type ProductResponse struct {
	ID           uuid.UUID `json:"id"`
	Name         string    `json:"name"`
	Description  string    `json:"description,omitempty"`
	ImageURL     string    `json:"image_url,omitempty"`
	Category     string    `json:"category"`
	SellPrice    float64   `json:"sell_price"`
	BuyPrice     *float64  `json:"buy_price,omitempty"`
	Stock        int       `json:"stock"`
	MinStock     int       `json:"min_stock"`
	Unit         string    `json:"unit"`
	IsInStock    bool      `json:"is_in_stock"`
	StockStatus  string    `json:"stock_status"`
	IsActive     bool      `json:"is_active"`
	IsLowStock   bool      `json:"is_low_stock"`
	RestockAlert string    `json:"restock_alert"`
	CreatedBy    uuid.UUID `json:"created_by"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

// RedactSensitiveCost menyembunyikan informasi harga modal (buy_price) dari peran selain Pemilik/Owner (TMG-87).
func (p *ProductResponse) RedactSensitiveCost() {
	if p == nil {
		return
	}
	p.BuyPrice = nil
}

// LowStockAlertResponse adalah DTO untuk daftar peringatan stok menipis khusus dashboard Owner (TMG-37 / TMG-36, TMG-37).
type LowStockAlertResponse struct {
	ID                 uuid.UUID `json:"id"`
	Name               string    `json:"name"`
	Description        string    `json:"description,omitempty"`
	ImageURL           string    `json:"image_url,omitempty"`
	Stock              int       `json:"stock"`
	MinStock           int       `json:"min_stock"`
	Unit               string    `json:"unit"`
	SellPrice          float64   `json:"sell_price"`
	BuyPrice           float64   `json:"buy_price"`
	IsLowStock         bool      `json:"is_low_stock"`
	RestockAlert       string    `json:"restock_alert"`       // "Segera restock" atau "Habis"
	DeficitStock       int       `json:"deficit_stock"`       // Berapa unit yang dibutuhkan agar mencapai batas minimum aman
	SMA3Forecast       int       `json:"sma3_forecast"`       // Perkiraan penjualan minggu depan dari rata-rata 3 minggu terakhir (TMG-121)
	RecommendedRestock int       `json:"recommended_restock"` // Rekomendasi jumlah restock (TMG-121)
	UpdatedAt          time.Time `json:"updated_at"`
}

// LowStockSummaryResponse adalah payload ringkasan peringatan stok untuk dashboard Owner (TMG-37 / TMG-36).
type LowStockSummaryResponse struct {
	TotalLowStock   int                     `json:"total_low_stock"`
	TotalOutOfStock int                     `json:"total_out_of_stock"`
	TotalAlerts     int                     `json:"total_alerts"`
	Items           []LowStockAlertResponse `json:"items"`
}

// CatalogProductResponse adalah payload respons katalog produk publik untuk pembeli (TMG-45 / TMG-45).
// Keamanan Data: Secara ketat TIDAK memuat buy_price (harga modal/beli), min_stock, maupun created_by.
type CatalogProductResponse struct {
	ID          uuid.UUID `json:"id"`
	Name        string    `json:"name"`
	Description string    `json:"description,omitempty"`
	ImageURL    string    `json:"image_url,omitempty"`
	Category    string    `json:"category"`
	SellPrice   float64   `json:"sell_price"`
	Stock       int       `json:"stock"`
	Unit        string    `json:"unit"`
	IsInStock   bool      `json:"is_in_stock"`
	StockStatus string    `json:"stock_status"` // "Tersedia" jika stok > 0, "Habis" jika stok == 0 (Kriteria TMG-44)
	IsActive    bool      `json:"is_active"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// FromProductEntity mengonversi entity.Product ke ProductResponse lengkap dengan status peringatan restock.
func FromProductEntity(p *entity.Product) ProductResponse {
	category := p.Category
	if category == "" {
		category = "Sembako"
	}

	isInStock := p.Stock > 0
	stockStatus := "Tersedia"
	if !isInStock {
		stockStatus = "Habis"
	}
	buyPrice := p.BuyPrice

	return ProductResponse{
		ID:           p.ID,
		Name:         p.Name,
		Description:  p.Description,
		ImageURL:     p.ImageURL,
		Category:     category,
		SellPrice:    p.SellPrice,
		BuyPrice:     &buyPrice,
		Stock:        p.Stock,
		MinStock:     p.MinStock,
		Unit:         p.Unit,
		IsInStock:    isInStock,
		StockStatus:  stockStatus,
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
	return FromProductEntityToLowStockAlertWithSMA(p, [3]int{0, 0, 0})
}

// FromProductEntityToLowStockAlertWithSMA mengonversi entity.Product ke LowStockAlertResponse beserta rekomendasi restock SMA-3 (TMG-121).
func FromProductEntityToLowStockAlertWithSMA(p *entity.Product, weeklySales [3]int) LowStockAlertResponse {
	return LowStockAlertResponse{
		ID:                 p.ID,
		Name:               p.Name,
		Description:        p.Description,
		ImageURL:           p.ImageURL,
		Stock:              p.Stock,
		MinStock:           p.MinStock,
		Unit:               p.Unit,
		SellPrice:          p.SellPrice,
		BuyPrice:           p.BuyPrice,
		IsLowStock:         p.IsLowStock(),
		RestockAlert:       p.RestockAlertStatus(),
		DeficitStock:       p.DeficitStock(),
		SMA3Forecast:       entity.CalculateSMA3(weeklySales[0], weeklySales[1], weeklySales[2]),
		RecommendedRestock: p.RecommendedRestockQty(weeklySales[0], weeklySales[1], weeklySales[2]),
		UpdatedAt:          p.UpdatedAt,
	}
}

// FromProductEntityToCatalog mengonversi entity.Product ke CatalogProductResponse tanpa data sensitif internal.
func FromProductEntityToCatalog(p *entity.Product) CatalogProductResponse {
	category := p.Category
	if category == "" {
		category = "Sembako"
	}

	isInStock := p.Stock > 0
	stockStatus := "Tersedia"
	if !isInStock {
		stockStatus = "Habis"
	}

	return CatalogProductResponse{
		ID:          p.ID,
		Name:        p.Name,
		Description: p.Description,
		ImageURL:    p.ImageURL,
		Category:    category,
		SellPrice:   p.SellPrice,
		Stock:       p.Stock,
		Unit:        p.Unit,
		IsInStock:   isInStock,
		StockStatus: stockStatus,
		IsActive:    p.IsActive,
		CreatedAt:   p.CreatedAt,
		UpdatedAt:   p.UpdatedAt,
	}
}
