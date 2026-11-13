// Kontrak interface use case manajemen dan mutasi stok (TMG-33, TMG-33)
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
)

// StockUsecase mendefinisikan logika bisnis mutasi dan pengurangan stok barang.
type StockUsecase interface {
	DeductStock(ctx context.Context, req request.DeductStockRequest) (*entity.StockMovement, error)
	AddStock(ctx context.Context, req request.AddStockRequest) (*entity.StockMovement, error)
	AdjustStock(ctx context.Context, req request.AdjustStockRequest) (*entity.StockMovement, error)
	GetStockMovements(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error)
}
