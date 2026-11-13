// Kontrak interface repository mutasi dan manajemen stok (TMG-33, TMG-33)
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// StockRepository mendefinisikan operasi akses data untuk mutasi stok barang dan integritas audit.
type StockRepository interface {
	RecordMovement(ctx context.Context, movement *entity.StockMovement) error
	GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error)
	DeductStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error
	AddStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error
}
