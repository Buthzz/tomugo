// Layanan bisnis manajemen stok dan mutasi barang (TMG-33, TMG-33)
package service

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type stockService struct {
	productRepo repository.ProductRepository
	stockRepo   repository.StockRepository
}

// NewStockService membuat instance usecase StockUsecase baru.
func NewStockService(
	productRepo repository.ProductRepository,
	stockRepo repository.StockRepository,
) usecase.StockUsecase {
	return &stockService{
		productRepo: productRepo,
		stockRepo:   stockRepo,
	}
}

// DeductStock mengurangi stok barang secara atomik dan mencatat riwayat mutasi keluar (TMG-33).
func (s *stockService) DeductStock(ctx context.Context, req request.DeductStockRequest) (*entity.StockMovement, error) {
	if req.Quantity <= 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kuantitas pengurangan stok harus lebih besar dari 0")
	}

	product, err := s.productRepo.FindByID(ctx, req.ProductID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari produk untuk mutasi stok", err)
	}
	if product == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	if !product.IsActive {
		return nil, appErrors.BadRequest(appErrors.ErrCodeProductInvalidInput, "produk dalam status nonaktif")
	}

	if err := product.DeductStock(req.Quantity); err != nil {
		if errors.Is(err, entity.ErrInsufficientStock) {
			return nil, appErrors.BadRequest(appErrors.ErrCodeInsufficientStock, fmt.Sprintf("stok barang tidak mencukupi (sisa: %d, diminta: %d)", product.Stock+req.Quantity, req.Quantity))
		}
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, err.Error())
	}

	movement := &entity.StockMovement{
		ID:            uuid.New(),
		ProductID:     product.ID,
		Type:          entity.MovementTypeOut,
		Quantity:      req.Quantity,
		ReferenceType: req.ReferenceType,
		ReferenceID:   req.ReferenceID,
		Notes:         req.Notes,
		CreatedBy:     req.OperatorID,
		CreatedAt:     time.Now(),
	}

	if err := movement.Validate(); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidStockMovement, err.Error())
	}

	if err := s.stockRepo.DeductStockAtomic(ctx, product.ID, req.Quantity, movement); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memotong stok dan mencatat mutasi", err)
	}

	return movement, nil
}

// AddStock menambah stok barang masuk (restock) dan mencatat mutasi masuk.
func (s *stockService) AddStock(ctx context.Context, req request.AddStockRequest) (*entity.StockMovement, error) {
	if req.Quantity <= 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kuantitas penambahan stok harus lebih besar dari 0")
	}

	product, err := s.productRepo.FindByID(ctx, req.ProductID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari produk", err)
	}
	if product == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	if err := product.AddStock(req.Quantity); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, err.Error())
	}

	movement := &entity.StockMovement{
		ID:            uuid.New(),
		ProductID:     product.ID,
		Type:          entity.MovementTypeIn,
		Quantity:      req.Quantity,
		ReferenceType: "restock",
		Notes:         req.Notes,
		CreatedBy:     req.OperatorID,
		CreatedAt:     time.Now(),
	}

	if err := movement.Validate(); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidStockMovement, err.Error())
	}

	if err := s.stockRepo.AddStockAtomic(ctx, product.ID, req.Quantity, movement); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menambah stok dan mencatat mutasi", err)
	}

	return movement, nil
}

// AdjustStock melakukan penyesuaian stok opname dan mencatat mutasi penyesuaian.
func (s *stockService) AdjustStock(ctx context.Context, req request.AdjustStockRequest) (*entity.StockMovement, error) {
	if req.NewStock < 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeNegativeStockDisallowed, "stok tidak boleh bernilai negatif")
	}

	product, err := s.productRepo.FindByID(ctx, req.ProductID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari produk", err)
	}
	if product == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	diff := req.NewStock - product.Stock
	if diff == 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, "jumlah stok baru sama dengan stok saat ini")
	}

	qty := diff
	if qty < 0 {
		qty = -qty
	}

	movement := &entity.StockMovement{
		ID:            uuid.New(),
		ProductID:     product.ID,
		Type:          entity.MovementTypeAdjustment,
		Quantity:      qty,
		ReferenceType: "stock_opname",
		Notes:         fmt.Sprintf("%s (stok lama: %d, stok baru: %d)", req.Reason, product.Stock, req.NewStock),
		CreatedBy:     req.OperatorID,
		CreatedAt:     time.Now(),
	}

	if err := movement.Validate(); err != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidStockMovement, err.Error())
	}

	product.Stock = req.NewStock
	if err := s.productRepo.Update(ctx, product); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui stok produk", err)
	}

	if err := s.stockRepo.RecordMovement(ctx, movement); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencatat riwayat mutasi stok", err)
	}

	return movement, nil
}

// GetStockMovements mengambil daftar riwayat mutasi stok suatu produk untuk keperluan audit.
func (s *stockService) GetStockMovements(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	product, err := s.productRepo.FindByID(ctx, productID)
	if err != nil {
		return nil, 0, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa produk", err)
	}
	if product == nil {
		return nil, 0, appErrors.NotFound(appErrors.ErrCodeProductNotFound, "produk tidak ditemukan")
	}

	return s.stockRepo.GetMovementsByProductID(ctx, productID, limit, offset)
}
