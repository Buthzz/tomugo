// Kontrak interface use case transaksi kasir (POS) (TMG-38, TMG-39)
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
)

// TransactionUsecase mendefinisikan logika bisnis pembuatan transaksi kasir, kalkulasi otomatis, dan riwayat nota.
type TransactionUsecase interface {
	CreateTransaction(ctx context.Context, cashierID uuid.UUID, req request.CreateTransactionRequest) (*entity.Transaction, error)
	GetTransactionByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error)
	GetTransactionByCode(ctx context.Context, code string) (*entity.Transaction, error)
	ListTransactions(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error)
}
