// Entitas mutasi stok barang toko (TMG-33, TMG-33)
package entity

import (
	"errors"
	"time"

	"github.com/google/uuid"
)

// StockMovementType mewakili jenis pergerakan stok barang.
type StockMovementType string

const (
	// MovementTypeIn adalah mutasi barang masuk (pembelian/restock/pengembalian)
	MovementTypeIn StockMovementType = "in"
	// MovementTypeOut adalah mutasi barang keluar (penjualan kasir/checkout pesanan)
	MovementTypeOut StockMovementType = "out"
	// MovementTypeAdjustment adalah mutasi penyesuaian stok opname / barang rusak
	MovementTypeAdjustment StockMovementType = "adjustment"
)

// IsValid memvalidasi apakah jenis mutasi stok sesuai dengan ENUM PostgreSQL.
func (t StockMovementType) IsValid() bool {
	switch t {
	case MovementTypeIn, MovementTypeOut, MovementTypeAdjustment:
		return true
	default:
		return false
	}
}

// StockMovement merepresentasikan riwayat pencatatan keluar/masuk stok produk.
type StockMovement struct {
	ID            uuid.UUID         `json:"id"`
	ProductID     uuid.UUID         `json:"product_id"`
	Type          StockMovementType `json:"type"`
	Quantity      int               `json:"quantity"`
	ReferenceType string            `json:"reference_type,omitempty"`
	ReferenceID   *uuid.UUID        `json:"reference_id,omitempty"`
	Notes         string            `json:"notes,omitempty"`
	CreatedBy     uuid.UUID         `json:"created_by"`
	CreatedAt     time.Time         `json:"created_at"`
}

// Validate memeriksa kelengkapan dan keabsahan atribut mutasi stok.
func (m *StockMovement) Validate() error {
	if m.ProductID == uuid.Nil {
		return errors.New("product_id tidak boleh kosong")
	}
	if !m.Type.IsValid() {
		return errors.New("tipe mutasi stok tidak valid")
	}
	if m.Quantity <= 0 {
		return errors.New("kuantitas mutasi harus lebih besar dari 0")
	}
	if m.CreatedBy == uuid.Nil {
		return errors.New("created_by tidak boleh kosong")
	}
	return nil
}
