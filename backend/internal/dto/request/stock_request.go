// Struktur request manajemen stok dan inventaris (PPL-06, PPL-07)
package request

import "github.com/google/uuid"

// DeductStockRequest adalah payload untuk pengurangan stok (kasir POS / checkout pesanan).
type DeductStockRequest struct {
	ProductID     uuid.UUID  `json:"product_id" binding:"required"`
	Quantity      int        `json:"quantity" binding:"required,gt=0"`
	ReferenceType string     `json:"reference_type" binding:"required"`
	ReferenceID   *uuid.UUID `json:"reference_id,omitempty"`
	OperatorID    uuid.UUID  `json:"operator_id" binding:"required"`
	Notes         string     `json:"notes,omitempty"`
}

// AddStockRequest adalah payload untuk penambahan stok barang masuk (restock).
type AddStockRequest struct {
	ProductID  uuid.UUID `json:"product_id" binding:"required"`
	Quantity   int       `json:"quantity" binding:"required,gt=0"`
	OperatorID uuid.UUID `json:"operator_id" binding:"required"`
	Notes      string    `json:"notes,omitempty"`
}

// AdjustStockRequest adalah payload untuk penyesuaian stok opname / barang rusak.
type AdjustStockRequest struct {
	ProductID  uuid.UUID `json:"product_id" binding:"required"`
	NewStock   int       `json:"new_stock" binding:"gte=0"`
	OperatorID uuid.UUID `json:"operator_id" binding:"required"`
	Reason     string    `json:"reason" binding:"required"`
}
