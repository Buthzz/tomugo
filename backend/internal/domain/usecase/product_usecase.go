// Kontrak interface use case produk dan katalog publik
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// ProductUsecase mendefinisikan logika bisnis pengelolaan katalog dan data produk.
type ProductUsecase interface {
	CreateProduct(ctx context.Context, creatorID uuid.UUID, req request.CreateProductRequest) (*response.ProductResponse, error)
	GetProductByID(ctx context.Context, id uuid.UUID) (*response.ProductResponse, error)
	ListProducts(ctx context.Context, filter repository.ProductFilter) (*pkgResponse.PaginatedData, error)
	UpdateProduct(ctx context.Context, id uuid.UUID, req request.UpdateProductRequest) (*response.ProductResponse, error)
	DeleteProduct(ctx context.Context, id uuid.UUID) error

	// Metode katalog online publik tanpa data sensitif (PPL-12 / TMG-45)
	GetCatalogProductByID(ctx context.Context, id uuid.UUID) (*response.CatalogProductResponse, error)
	ListCatalog(ctx context.Context, filter repository.ProductFilter) (*pkgResponse.PaginatedData, error)
}
