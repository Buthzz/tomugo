// Layanan bisnis manajemen produk dan katalog online
package service

import (
	"context"
	"net/url"
	"strings"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

type productService struct {
	productRepo repository.ProductRepository
	salesRepo   repository.WeeklySalesRepository
	mediaRepo   repository.MediaRepository
	cdnBaseURL  string
}

// NewProductService membuat implementasi ProductUsecase.
func NewProductService(productRepo repository.ProductRepository) usecase.ProductUsecase {
	return &productService{productRepo: productRepo}
}

// NewProductServiceWithSales membuat implementasi ProductUsecase dengan dukungan data penjualan 3 minggu untuk SMA-3 (TMG-121).
func NewProductServiceWithSales(productRepo repository.ProductRepository, salesRepo repository.WeeklySalesRepository) usecase.ProductUsecase {
	return &productService{
		productRepo: productRepo,
		salesRepo:   salesRepo,
	}
}

// NewProductServiceWithMedia membuat implementasi ProductUsecase lengkap dengan dukungan SMA-3 dan auto-attach media R2.
func NewProductServiceWithMedia(
	productRepo repository.ProductRepository,
	salesRepo repository.WeeklySalesRepository,
	mediaRepo repository.MediaRepository,
	cdnBaseURL string,
) usecase.ProductUsecase {
	return &productService{
		productRepo: productRepo,
		salesRepo:   salesRepo,
		mediaRepo:   mediaRepo,
		cdnBaseURL:  cdnBaseURL,
	}
}

func (s *productService) CreateProduct(
	ctx context.Context,
	creatorID uuid.UUID,
	req request.CreateProductRequest,
) (*response.ProductResponse, error) {
	minStock := req.MinStock
	if minStock <= 0 {
		minStock = 5
	}

	category := req.Category
	if category == "" {
		category = "Sembako"
	}

	cleanImageURL := strings.TrimSpace(req.ImageURL)
	if err := validateProductImageURL(cleanImageURL); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, err.Error())
	}

	product := &entity.Product{
		Name:        req.Name,
		Description: req.Description,
		ImageURL:    cleanImageURL,
		ImagePath:   entity.NormalizeObjectKey(cleanImageURL, s.cdnBaseURL),
		Category:    category,
		SellPrice:   req.SellPrice,
		BuyPrice:    req.BuyPrice,
		Stock:       req.Stock,
		MinStock:    minStock,
		Unit:        req.Unit,
		IsActive:    true,
		CreatedBy:   creatorID,
	}

	if err := s.productRepo.Create(ctx, product); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan produk", err)
	}
	attachTrackedMedia(ctx, s.mediaRepo, s.cdnBaseURL, product.ImageURL)

	res := response.FromProductEntity(product)
	return &res, nil
}

func (s *productService) GetProductByID(ctx context.Context, id uuid.UUID) (*response.ProductResponse, error) {
	product, err := s.productRepo.FindByID(ctx, id)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data produk", err)
	}
	if product == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	res := response.FromProductEntity(product)
	return &res, nil
}

func (s *productService) ListProducts(ctx context.Context, filter repository.ProductFilter) (*pkgResponse.PaginatedData, error) {
	products, totalItems, err := s.productRepo.FindAll(ctx, filter)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar produk", err)
	}

	items := make([]response.ProductResponse, 0, len(products))
	for i := range products {
		items = append(items, response.FromProductEntity(&products[i]))
	}

	pagination := pkgResponse.CalculatePagination(filter.Page, filter.Limit, totalItems)

	return &pkgResponse.PaginatedData{
		Items:      items,
		Pagination: pagination,
	}, nil
}

func (s *productService) UpdateProduct(
	ctx context.Context,
	id uuid.UUID,
	req request.UpdateProductRequest,
) (*response.ProductResponse, error) {
	product, err := s.productRepo.FindByID(ctx, id)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari produk", err)
	}
	if product == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	cleanImageURL := strings.TrimSpace(req.ImageURL)
	if err := validateProductImageURL(cleanImageURL); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, err.Error())
	}

	product.Name = req.Name
	product.Description = req.Description
	product.ImageURL = cleanImageURL
	product.ImagePath = entity.NormalizeObjectKey(cleanImageURL, s.cdnBaseURL)
	if req.Category != "" {
		product.Category = req.Category
	}
	product.SellPrice = req.SellPrice
	product.BuyPrice = req.BuyPrice
	product.Stock = req.Stock
	product.MinStock = req.MinStock
	product.Unit = req.Unit
	if req.IsActive != nil {
		product.IsActive = *req.IsActive
	}

	if err := s.productRepo.Update(ctx, product); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui produk", err)
	}
	attachTrackedMedia(ctx, s.mediaRepo, s.cdnBaseURL, product.ImageURL)

	res := response.FromProductEntity(product)
	return &res, nil
}

func (s *productService) DeleteProduct(ctx context.Context, id uuid.UUID) error {
	product, err := s.productRepo.FindByID(ctx, id)
	if err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa produk", err)
	}
	if product == nil {
		return appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	if err := s.productRepo.Delete(ctx, id); err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menghapus produk", err)
	}
	return nil
}

// GetLowStockAlerts mengambil daftar produk berstatus aktif dengan kuantitas stok di bawah atau sama dengan batas minimum (TMG-37 / TMG-36, TMG-37).
func (s *productService) GetLowStockAlerts(ctx context.Context) (*response.LowStockSummaryResponse, error) {
	active := true
	lowStockOnly := true
	filter := repository.ProductFilter{
		IsActive:     &active,
		LowStockOnly: &lowStockOnly,
		Page:         1,
		Limit:        1000,
	}

	products, _, err := s.productRepo.FindAll(ctx, filter)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar produk stok menipis", err)
	}

	lowStockProducts := make([]*entity.Product, 0, len(products))
	lowStockIDs := make([]uuid.UUID, 0, len(products))
	totalLow := 0
	totalOutOfStock := 0

	for i := range products {
		p := &products[i]
		if p.IsLowStock() {
			if p.Stock <= 0 {
				totalOutOfStock++
			} else {
				totalLow++
			}
			lowStockProducts = append(lowStockProducts, p)
			lowStockIDs = append(lowStockIDs, p.ID)
		}
	}

	salesMap := make(map[uuid.UUID][3]int)
	if s.salesRepo != nil && len(lowStockIDs) > 0 {
		if fetched, salesErr := s.salesRepo.GetWeeklySalesLast3Weeks(ctx, lowStockIDs, time.Now()); salesErr == nil {
			salesMap = fetched
		}
	}

	items := make([]response.LowStockAlertResponse, 0, len(lowStockProducts))
	for _, p := range lowStockProducts {
		items = append(items, response.FromProductEntityToLowStockAlertWithSMA(p, salesMap[p.ID]))
	}

	return &response.LowStockSummaryResponse{
		TotalLowStock:   totalLow,
		TotalOutOfStock: totalOutOfStock,
		TotalAlerts:     totalLow + totalOutOfStock,
		Items:           items,
	}, nil
}

// GetCatalogProductByID mengambil detail produk untuk katalog publik tanpa data sensitif (TMG-45 / TMG-45).
func (s *productService) GetCatalogProductByID(ctx context.Context, id uuid.UUID) (*response.CatalogProductResponse, error) {
	product, err := s.productRepo.FindByID(ctx, id)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data produk katalog", err)
	}
	if product == nil || !product.IsActive {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	res := response.FromProductEntityToCatalog(product)
	return &res, nil
}

// ListCatalog mengambil daftar produk katalog publik dengan filter pencarian, kategori, dan ketersediaan stok (TMG-45 / TMG-45).
func (s *productService) ListCatalog(ctx context.Context, filter repository.ProductFilter) (*pkgResponse.PaginatedData, error) {
	// Katalog publik hanya menampilkan produk yang berstatus aktif
	active := true
	filter.IsActive = &active

	products, totalItems, err := s.productRepo.FindAll(ctx, filter)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil katalog produk", err)
	}

	items := make([]response.CatalogProductResponse, 0, len(products))
	for i := range products {
		items = append(items, response.FromProductEntityToCatalog(&products[i]))
	}

	pagination := pkgResponse.CalculatePagination(filter.Page, filter.Limit, totalItems)

	return &pkgResponse.PaginatedData{
		Items:      items,
		Pagination: pagination,
	}, nil
}

func validateProductImageURL(raw string) error {
	if raw == "" {
		return nil
	}
	if strings.HasPrefix(raw, "products/") || strings.HasPrefix(raw, "assets/") {
		return nil
	}
	parsed, err := url.ParseRequestURI(raw)
	if err != nil || (parsed.Scheme != "http" && parsed.Scheme != "https") || parsed.Host == "" {
		return appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "format image_url tidak valid (gunakan URL http(s) atau path produk yang valid)")
	}
	return nil
}
