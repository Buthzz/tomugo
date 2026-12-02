// Implementasi repository transaksi kasir menggunakan PostgreSQL v18 (TMG-38, TMG-39)
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/infrastructure/database"
)

type transactionRepo struct {
	db *database.PostgresDB
}

// NewTransactionRepository membuat instance TransactionRepository berbasis PostgreSQL.
func NewTransactionRepository(db *database.PostgresDB) repository.TransactionRepository {
	return &transactionRepo{db: db}
}

func (r *transactionRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// Create menyimpan transaksi kasir dan seluruh item belanja secara atomik dalam satu DB transaction.
func (r *transactionRepo) Create(ctx context.Context, txData *entity.Transaction) error {
	p, poolErr := r.pool()
	if poolErr != nil {
		return poolErr
	}

	dbTx, err := p.Begin(ctx)
	if err != nil {
		return fmt.Errorf("gagal memulai transaksi database: %w", err)
	}
	defer dbTx.Rollback(ctx)

	if txData.ID == uuid.Nil {
		txData.ID = uuid.New()
	}
	if txData.CreatedAt.IsZero() {
		txData.CreatedAt = time.Now()
	}
	txData.UpdatedAt = txData.CreatedAt

	insertTxQuery := `
		INSERT INTO transactions (id, code, cashier_id, total_amount, paid_amount, change_amount, payment_method, status, created_at, updated_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
	`
	_, err = dbTx.Exec(ctx, insertTxQuery,
		txData.ID,
		txData.Code,
		txData.CashierID,
		float64(txData.TotalAmount),
		float64(txData.PaidAmount),
		float64(txData.ChangeAmount),
		txData.PaymentMethod,
		txData.Status,
		txData.CreatedAt,
		txData.UpdatedAt,
	)
	if err != nil {
		return fmt.Errorf("gagal insert header transaksi: %w", err)
	}

	insertItemQuery := `
		INSERT INTO transaction_items (id, transaction_id, product_id, quantity, unit_price, cost_price_snapshot, subtotal)
		VALUES ($1, $2, $3, $4, $5, $6, $7)
	`
	deductStockQuery := `
		UPDATE products
		SET stock = stock - $1, updated_at = NOW()
		WHERE id = $2 AND stock >= $1
	`
	insertMovementQuery := `
		INSERT INTO stock_movements (id, product_id, type, quantity, reference_type, reference_id, notes, created_by, created_at)
		VALUES ($1, $2, 'out', $3, 'pos_transaction', $4, $5, $6, $7)
	`

	for i := range txData.Items {
		item := &txData.Items[i]
		if item.ID == uuid.Nil {
			item.ID = uuid.New()
		}
		item.TransactionID = txData.ID

		_, err = dbTx.Exec(ctx, insertItemQuery,
			item.ID,
			item.TransactionID,
			item.ProductID,
			item.Quantity,
			float64(item.UnitPrice),
			item.CostPriceSnapshot,
			float64(item.Subtotal),
		)
		if err != nil {
			return fmt.Errorf("gagal insert item transaksi (%s): %w", item.ProductID, err)
		}

		// Potong stok secara atomik
		tag, deductErr := dbTx.Exec(ctx, deductStockQuery, item.Quantity, item.ProductID)
		if deductErr != nil {
			return fmt.Errorf("gagal memotong stok produk (%s): %w", item.ProductID, deductErr)
		}
		if tag.RowsAffected() == 0 {
			return fmt.Errorf("stok produk ID %s tidak mencukupi untuk transaksi kasir", item.ProductID)
		}

		// Catat mutasi stok kasir (pos_transaction)
		movID := uuid.New()
		notes := fmt.Sprintf("Penjualan Kasir POS No: %s", txData.Code)
		refID := txData.ID
		_, movErr := dbTx.Exec(ctx, insertMovementQuery,
			movID, item.ProductID, item.Quantity, refID, notes, txData.CashierID, txData.CreatedAt,
		)
		if movErr != nil {
			return fmt.Errorf("gagal mencatat mutasi stok transaksi (%s): %w", item.ProductID, movErr)
		}
	}

	if err := dbTx.Commit(ctx); err != nil {
		return fmt.Errorf("gagal commit transaksi kasir: %w", err)
	}

	return nil
}

// FindByID mencari transaksi berdasarkan UUID beserta item produk dan nama kasirnya.
func (r *transactionRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT t.id, t.code, t.cashier_id, COALESCE(u.name, 'Kasir Toko') AS cashier_name,
		       t.total_amount, t.paid_amount, t.change_amount, t.payment_method, t.status,
		       t.created_at, t.updated_at
		FROM transactions t
		LEFT JOIN users u ON t.cashier_id = u.id
		WHERE t.id = $1
	`
	var t entity.Transaction
	var total, paid, change float64
	var pMethod, status string

	err := p.QueryRow(ctx, query, id).Scan(
		&t.ID, &t.Code, &t.CashierID, &t.CashierName,
		&total, &paid, &change, &pMethod, &status,
		&t.CreatedAt, &t.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query transaksi by ID: %w", err)
	}

	t.TotalAmount = int64(total)
	t.PaidAmount = int64(paid)
	t.ChangeAmount = int64(change)
	t.PaymentMethod = entity.PaymentMethod(pMethod)
	t.Status = entity.TransactionStatus(status)

	// Ambil items
	items, err := r.loadItems(ctx, t.ID)
	if err != nil {
		return nil, err
	}
	t.Items = items

	return &t, nil
}

// FindByCode mencari transaksi berdasarkan nomor nota unik (contoh: TRX-20261113-ABCDEF).
func (r *transactionRepo) FindByCode(ctx context.Context, code string) (*entity.Transaction, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT t.id, t.code, t.cashier_id, COALESCE(u.name, 'Kasir Toko') AS cashier_name,
		       t.total_amount, t.paid_amount, t.change_amount, t.payment_method, t.status,
		       t.created_at, t.updated_at
		FROM transactions t
		LEFT JOIN users u ON t.cashier_id = u.id
		WHERE t.code = $1
	`
	var t entity.Transaction
	var total, paid, change float64
	var pMethod, status string

	err := p.QueryRow(ctx, query, code).Scan(
		&t.ID, &t.Code, &t.CashierID, &t.CashierName,
		&total, &paid, &change, &pMethod, &status,
		&t.CreatedAt, &t.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query transaksi by code: %w", err)
	}

	t.TotalAmount = int64(total)
	t.PaidAmount = int64(paid)
	t.ChangeAmount = int64(change)
	t.PaymentMethod = entity.PaymentMethod(pMethod)
	t.Status = entity.TransactionStatus(status)

	items, err := r.loadItems(ctx, t.ID)
	if err != nil {
		return nil, err
	}
	t.Items = items

	return &t, nil
}

// FindAll mengambil daftar riwayat transaksi kasir dengan filter dan paginasi.
func (r *transactionRepo) FindAll(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, 0, poolErr
	}

	countQuery := `SELECT COUNT(*) FROM transactions WHERE 1=1`
	query := `
		SELECT t.id, t.code, t.cashier_id, COALESCE(u.name, 'Kasir Toko') AS cashier_name,
		       t.total_amount, t.paid_amount, t.change_amount, t.payment_method, t.status,
		       t.created_at, t.updated_at
		FROM transactions t
		LEFT JOIN users u ON t.cashier_id = u.id
		WHERE 1=1
	`

	var args []interface{}
	idx := 1

	if filter.CashierID != nil {
		countQuery += fmt.Sprintf(" AND cashier_id = $%d", idx)
		query += fmt.Sprintf(" AND t.cashier_id = $%d", idx)
		args = append(args, *filter.CashierID)
		idx++
	}

	if filter.Status != nil {
		countQuery += fmt.Sprintf(" AND status = $%d", idx)
		query += fmt.Sprintf(" AND t.status = $%d", idx)
		args = append(args, *filter.Status)
		idx++
	}

	var total int64
	if err := p.QueryRow(ctx, countQuery, args...).Scan(&total); err != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total riwayat transaksi: %w", err)
	}

	limit := filter.Limit
	if limit <= 0 {
		limit = 10
	}
	page := filter.Page
	if page <= 0 {
		page = 1
	}
	offset := (page - 1) * limit

	query += fmt.Sprintf(" ORDER BY t.created_at DESC LIMIT $%d OFFSET $%d", idx, idx+1)
	args = append(args, limit, offset)

	rows, err := p.Query(ctx, query, args...)
	if err != nil {
		return nil, 0, fmt.Errorf("gagal query riwayat transaksi: %w", err)
	}
	defer rows.Close()

	var transactions []entity.Transaction
	for rows.Next() {
		var t entity.Transaction
		var totalAmt, paidAmt, changeAmt float64
		var pMethod, stat string

		if err := rows.Scan(
			&t.ID, &t.Code, &t.CashierID, &t.CashierName,
			&totalAmt, &paidAmt, &changeAmt, &pMethod, &stat,
			&t.CreatedAt, &t.UpdatedAt,
		); err != nil {
			return nil, 0, fmt.Errorf("gagal scan transaksi: %w", err)
		}

		t.TotalAmount = int64(totalAmt)
		t.PaidAmount = int64(paidAmt)
		t.ChangeAmount = int64(changeAmt)
		t.PaymentMethod = entity.PaymentMethod(pMethod)
		t.Status = entity.TransactionStatus(stat)

		transactions = append(transactions, t)
	}

	return transactions, total, nil
}

func (r *transactionRepo) loadItems(ctx context.Context, txID uuid.UUID) ([]entity.TransactionItem, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT ti.id, ti.transaction_id, ti.product_id, COALESCE(p.name, '') AS product_name,
		       COALESCE(p.unit, '') AS product_unit, ti.quantity, ti.unit_price, ti.subtotal
		FROM transaction_items ti
		LEFT JOIN products p ON ti.product_id = p.id
		WHERE ti.transaction_id = $1
		ORDER BY ti.id ASC
	`
	rows, err := p.Query(ctx, query, txID)
	if err != nil {
		return nil, fmt.Errorf("gagal query item transaksi: %w", err)
	}
	defer rows.Close()

	var items []entity.TransactionItem
	for rows.Next() {
		var it entity.TransactionItem
		var uPrice, sub float64

		if err := rows.Scan(
			&it.ID, &it.TransactionID, &it.ProductID, &it.ProductName,
			&it.ProductUnit, &it.Quantity, &uPrice, &sub,
		); err != nil {
			return nil, fmt.Errorf("gagal scan item transaksi: %w", err)
		}

		it.UnitPrice = int64(uPrice)
		it.Subtotal = int64(sub)
		items = append(items, it)
	}

	return items, nil
}
