// DTO respons mutasi dan manajemen stok (TMG-33, TMG-33)
package response

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// StockMovementResponse merepresentasikan format JSON riwayat mutasi stok.
type StockMovementResponse struct {
	ID            uuid.UUID                `json:"id"`
	ProductID     uuid.UUID                `json:"product_id"`
	Type          entity.StockMovementType `json:"type"`
	Quantity      int                      `json:"quantity"`
	ReferenceType string                   `json:"reference_type,omitempty"`
	ReferenceID   *uuid.UUID               `json:"reference_id,omitempty"`
	Notes         string                   `json:"notes,omitempty"`
	CreatedBy     uuid.UUID                `json:"created_by"`
	CreatedAt     time.Time                `json:"created_at"`
}

// ToStockMovementResponse mengonversi domain entity StockMovement ke DTO respons JSON.
func ToStockMovementResponse(m *entity.StockMovement) *StockMovementResponse {
	if m == nil {
		return nil
	}
	return &StockMovementResponse{
		ID:            m.ID,
		ProductID:     m.ProductID,
		Type:          m.Type,
		Quantity:      m.Quantity,
		ReferenceType: m.ReferenceType,
		ReferenceID:   m.ReferenceID,
		Notes:         m.Notes,
		CreatedBy:     m.CreatedBy,
		CreatedAt:     m.CreatedAt,
	}
}

// ToStockMovementResponseList mengonversi slice StockMovement ke slice DTO respons JSON.
func ToStockMovementResponseList(list []entity.StockMovement) []StockMovementResponse {
	result := make([]StockMovementResponse, len(list))
	for i, m := range list {
		res := ToStockMovementResponse(&m)
		if res != nil {
			result[i] = *res
		}
	}
	return result
}
