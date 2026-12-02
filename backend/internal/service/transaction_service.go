// Layanan bisnis transaksi kasir (POS) dan perhitungan otomatis total serta kembalian (TMG-38, TMG-39)
package service

import (
	"context"
	"errors"
	"fmt"
	"math"
	"strings"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type transactionService struct {
	productRepo     repository.ProductRepository
	transactionRepo repository.TransactionRepository
	userRepo        repository.UserRepository
}

// NewTransactionService membuat instance usecase TransactionUsecase baru.
func NewTransactionService(
	productRepo repository.ProductRepository,
	transactionRepo repository.TransactionRepository,
	userRepo repository.UserRepository,
) usecase.TransactionUsecase {
	return &transactionService{
		productRepo:     productRepo,
		transactionRepo: transactionRepo,
		userRepo:        userRepo,
	}
}

// CreateTransaction memproses transaksi kasir: validasi stok, perhitungan total & kembalian (integer Rupiah),
// pengurangan stok secara atomik, dan penerbitan nota transaksi unik (TMG-38, TMG-39).
func (s *transactionService) CreateTransaction(
	ctx context.Context,
	cashierID uuid.UUID,
	req request.CreateTransactionRequest,
) (*entity.Transaction, error) {
	if len(req.Items) == 0 {
		return nil, appErrors.BadRequest(appErrors.ErrCodeEmptyCart, "keranjang belanja tidak boleh kosong")
	}

	var items []entity.TransactionItem
	var cashierName string

	if s.userRepo != nil && cashierID != uuid.Nil {
		user, err := s.userRepo.FindByID(ctx, cashierID)
		if err == nil && user != nil {
			cashierName = user.Name
		}
	}
	if cashierName == "" {
		cashierName = "Kasir Toko"
	}

	// 1. Validasi setiap produk dan ketersediaan stok
	for _, it := range req.Items {
		if it.Quantity <= 0 {
			return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "kuantitas barang harus lebih dari 0")
		}

		product, err := s.productRepo.FindByID(ctx, it.ProductID)
		if err != nil {
			return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa data produk", err)
		}
		if product == nil {
			return nil, appErrors.NotFound(appErrors.ErrCodeProductNotFound, fmt.Sprintf("produk dengan id %s tidak ditemukan", it.ProductID))
		}

		if !product.IsActive {
			return nil, appErrors.BadRequest(appErrors.ErrCodeProductInvalidInput, fmt.Sprintf("produk '%s' dalam status nonaktif", product.Name))
		}

		if product.Stock < it.Quantity {
			return nil, appErrors.BadRequest(
				appErrors.ErrCodeInsufficientStock,
				fmt.Sprintf("stok produk '%s' tidak mencukupi (sisa: %d, diminta: %d)", product.Name, product.Stock, it.Quantity),
			)
		}

		unitPriceInt := int64(math.Round(product.SellPrice))
		costPriceInt := int64(math.Round(product.BuyPrice))
		subtotalInt := unitPriceInt * int64(it.Quantity)

		items = append(items, entity.TransactionItem{
			ID:                uuid.New(),
			ProductID:         product.ID,
			ProductName:       product.Name,
			ProductUnit:       product.Unit,
			Quantity:          it.Quantity,
			UnitPrice:         unitPriceInt,
			CostPriceSnapshot: costPriceInt,
			Subtotal:          subtotalInt,
		})
	}

	// 2. Tentukan metode pembayaran
	paymentMethod := req.PaymentMethod
	if paymentMethod == "" {
		paymentMethod = entity.PaymentMethodCash
	}
	if !paymentMethod.IsValid() {
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, "metode pembayaran tidak valid")
	}

	// 3. Bangun kode unik transaksi: TRX-YYYYMMDD-XXXXXX
	now := time.Now()
	codeSuffix := strings.ToUpper(strings.ReplaceAll(uuid.New().String(), "-", "")[:6])
	txCode := fmt.Sprintf("TRX-%s-%s", now.Format("20060102"), codeSuffix)

	tx := &entity.Transaction{
		ID:            uuid.New(),
		Code:          txCode,
		CashierID:     cashierID,
		CashierName:   cashierName,
		PaidAmount:    req.PaidAmount,
		PaymentMethod: paymentMethod,
		Status:        entity.TransactionStatusCompleted,
		Items:         items,
		CreatedAt:     now,
		UpdatedAt:     now,
	}

	// 4. Hitung total belanja dan kembalian secara otomatis
	if err := tx.CalculateTotals(); err != nil {
		if errors.Is(err, entity.ErrInsufficientPayment) {
			return nil, appErrors.BadRequest(
				appErrors.ErrCodeInsufficientPayment,
				fmt.Sprintf("uang yang diterima kurang dari total belanja (total: Rp %d, diterima: Rp %d)", tx.TotalAmount, tx.PaidAmount),
			)
		}
		return nil, appErrors.BadRequest(appErrors.ErrCodeInvalidRequest, err.Error())
	}

	// 5. Simpan transaksi kasir dan mutasikan stok secara atomik
	if err := s.transactionRepo.Create(ctx, tx); err != nil {
		if errors.Is(err, entity.ErrInsufficientStock) {
			return nil, appErrors.BadRequest(appErrors.ErrCodeInsufficientStock, "stok produk tidak mencukupi untuk menyelesaikan transaksi")
		}
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memproses transaksi kasir", err)
	}

	return tx, nil
}

// GetTransactionByID mencari transaksi kasir berdasarkan ID untuk cetak struk nota.
func (s *transactionService) GetTransactionByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error) {
	tx, err := s.transactionRepo.FindByID(ctx, id)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari transaksi", err)
	}
	if tx == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeTransactionNotFound, "transaksi tidak ditemukan")
	}
	return tx, nil
}

// GetTransactionByCode mencari transaksi kasir berdasarkan nomor nota struk.
func (s *transactionService) GetTransactionByCode(ctx context.Context, code string) (*entity.Transaction, error) {
	tx, err := s.transactionRepo.FindByCode(ctx, code)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari transaksi berdasarkan kode", err)
	}
	if tx == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeTransactionNotFound, "transaksi dengan kode tersebut tidak ditemukan")
	}
	return tx, nil
}

// ListTransactions mengambil riwayat transaksi kasir untuk pelaporan dan audit.
func (s *transactionService) ListTransactions(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error) {
	return s.transactionRepo.FindAll(ctx, filter)
}
