// Kontrak interface repository produk
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// ProductFilter mewakili kriteria pencarian, filter kategori/stok, peringatan stok, dan paginasi produk (TMG-23, TMG-37, TMG-45).
type ProductFilter struct {
	Search       string
	Category     string
	InStockOnly  *bool
	LowStockOnly *bool
	IsActive     *bool
	Page         int
	Limit        int
}

// ProductRepository mendefinisikan operasi akses data untuk entitas Produk.
type ProductRepository interface {
	Create(ctx context.Context, product *entity.Product) error
	FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error)
	FindAll(ctx context.Context, filter ProductFilter) ([]entity.Product, int64, error)
	Update(ctx context.Context, product *entity.Product) error
	Delete(ctx context.Context, id uuid.UUID) error
}
