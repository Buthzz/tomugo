// Kontrak interface repository transaksi kasir (POS) (PPL-09, PPL-10)
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
)

// TransactionRepository mendefinisikan operasi penyimpanan dan pembacaan transaksi kasir beserta itemnya.
type TransactionRepository interface {
	Create(ctx context.Context, tx *entity.Transaction) error
	FindByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error)
	FindByCode(ctx context.Context, code string) (*entity.Transaction, error)
	FindAll(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error)
}
