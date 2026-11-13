// Entitas produk barang toko
package entity

import (
	"errors"
	"strings"
	"time"

	"github.com/google/uuid"
)

var (
	// ErrInsufficientStock dikembalikan saat stok kurang dari kuantitas yang diminta
	ErrInsufficientStock = errors.New("stok barang tidak mencukupi")
	// ErrInvalidQuantity dikembalikan saat kuantitas bernilai non-positif
	ErrInvalidQuantity = errors.New("kuantitas harus lebih besar dari 0")
	// ErrNegativeStock dikembalikan saat operasi menghasilkan stok negatif
	ErrNegativeStock = errors.New("stok tidak boleh bernilai negatif")
)

// Product merepresentasikan data barang toko kelontong.
type Product struct {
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
	IsActive    bool      `json:"is_active"`
	CreatedBy   uuid.UUID `json:"created_by"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// DeductStock mengurangi kuantitas stok produk jika mencukupi (PPL-06).
func (p *Product) DeductStock(quantity int) error {
	if quantity <= 0 {
		return ErrInvalidQuantity
	}
	if p.Stock < quantity {
		return ErrInsufficientStock
	}
	p.Stock -= quantity
	return nil
}

// AddStock menambah kuantitas stok produk (restock).
func (p *Product) AddStock(quantity int) error {
	if quantity <= 0 {
		return ErrInvalidQuantity
	}
	p.Stock += quantity
	return nil
}

// HasSufficientStock memeriksa apakah stok mencukupi untuk kuantitas yang diminta.
func (p *Product) HasSufficientStock(quantity int) bool {
	return quantity > 0 && p.Stock >= quantity
}

// IsLowStock memeriksa apakah stok berada pada atau di bawah batas minimum (PPL-08).
func (p *Product) IsLowStock() bool {
	return p.Stock <= p.MinStock
}

// RestockAlertStatus mengevaluasi status peringatan restock berdasarkan aturan komputasional rule-based (PPL-08 / TMG-36, TMG-37).
// JIKA stok <= 0 MAKA "Habis"
// JIKA stok <= min_stock MAKA "Segera restock"
// LAINNYA "Aman"
func (p *Product) RestockAlertStatus() string {
	if p.Stock <= 0 {
		return "Habis"
	}
	if p.Stock <= p.MinStock {
		return "Segera restock"
	}
	return "Aman"
}

// DeficitStock menghitung defisit stok yang harus dibeli agar mencapai batas minimum aman (max(0, min_stock - stock)).
func (p *Product) DeficitStock() int {
	deficit := p.MinStock - p.Stock
	if deficit < 0 {
		return 0
	}
	return deficit
}

// DefaultMinStockByCategory menentukan batas minimum stok default berdasarkan kategori barang (SRS Bab 2.7 & Bab 3.4 / Appendix C #4).
func DefaultMinStockByCategory(category string) int {
	clean := strings.ToLower(strings.TrimSpace(category))
	switch {
	case strings.Contains(clean, "beras") || strings.Contains(clean, "minyak"):
		return 10 // Bahan Sembako Utama
	case strings.Contains(clean, "mi instan") || strings.Contains(clean, "mie instan") || strings.Contains(clean, "snack") || strings.Contains(clean, "makanan"):
		return 20 // Makanan Instan & Camilan
	case strings.Contains(clean, "minuman") || strings.Contains(clean, "bumbu"):
		return 10 // Minuman Kemasan & Bumbu Dapur
	case strings.Contains(clean, "gula") || strings.Contains(clean, "tepung") || strings.Contains(clean, "telur"):
		return 5 // Bahan Pokok Harian
	default:
		return 5 // Nilai ambang batas umum toko
	}
}
