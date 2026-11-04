// Kontrak interface repository produk
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// ProductFilter mewakili kriteria pencarian dan paginasi produk.
type ProductFilter struct {
	Search   string
	IsActive *bool
	Page     int
	Limit    int
}

// ProductRepository mendefinisikan operasi akses data untuk entitas Produk.
type ProductRepository interface {
	Create(ctx context.Context, product *entity.Product) error
	FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error)
	FindAll(ctx context.Context, filter ProductFilter) ([]entity.Product, int64, error)
	Update(ctx context.Context, product *entity.Product) error
	Delete(ctx context.Context, id uuid.UUID) error
}
