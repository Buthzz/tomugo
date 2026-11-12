// Struktur response produk dan katalog publik
package response

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// ProductResponse adalah payload respons data produk lengkap internal (khusus manajemen toko/Owner).
type ProductResponse struct {
	ID          uuid.UUID `json:"id"`
	Name        string    `json:"name"`
	Description string    `json:"description,omitempty"`
	ImageURL    string    `json:"image_url,omitempty"`
	Category    string    `json:"category"`
	SellPrice   float64   `json:"sell_price"`
	BuyPrice    float64   `json:"buy_price"`
	Stock       int       `json:"stock"`
	MinStock    int       `json:"min_stock"`
	Unit        string    `json:"unit"`
	IsInStock   bool      `json:"is_in_stock"`
	StockStatus string    `json:"stock_status"`
	IsActive    bool      `json:"is_active"`
	CreatedBy   uuid.UUID `json:"created_by"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// CatalogProductResponse adalah payload respons katalog produk publik untuk pembeli (PPL-12 / TMG-45).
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

// FromProductEntity mengonversi entity.Product ke ProductResponse lengkap.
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

	return ProductResponse{
		ID:          p.ID,
		Name:        p.Name,
		Description: p.Description,
		ImageURL:    p.ImageURL,
		Category:    category,
		SellPrice:   p.SellPrice,
		BuyPrice:    p.BuyPrice,
		Stock:       p.Stock,
		MinStock:    p.MinStock,
		Unit:        p.Unit,
		IsInStock:   isInStock,
		StockStatus: stockStatus,
		IsActive:    p.IsActive,
		CreatedBy:   p.CreatedBy,
		CreatedAt:   p.CreatedAt,
		UpdatedAt:   p.UpdatedAt,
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
