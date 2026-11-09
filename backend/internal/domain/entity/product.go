// Entitas produk barang toko
package entity

import (
	"time"

	"github.com/google/uuid"
)

// Product merepresentasikan data barang toko kelontong.
type Product struct {
	ID          uuid.UUID `json:"id"`
	Name        string    `json:"name"`
	Description string    `json:"description,omitempty"`
	ImageURL    string    `json:"image_url,omitempty"`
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
