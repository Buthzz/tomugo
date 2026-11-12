// Entitas produk barang toko
package entity

import (
	"errors"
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
