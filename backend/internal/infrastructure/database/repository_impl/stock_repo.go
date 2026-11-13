// Implementasi repository mutasi stok menggunakan PostgreSQL v18 dan driver pgx/v5 (PPL-06, PPL-07)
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
)

type stockRepo struct {
	pool *pgxpool.Pool
}

// NewStockRepository membuat implementasi StockRepository berbasis PostgreSQL.
func NewStockRepository(pool *pgxpool.Pool) repository.StockRepository {
	return &stockRepo{pool: pool}
}

// RecordMovement mencatat riwayat mutasi stok ke tabel stock_movements.
func (r *stockRepo) RecordMovement(ctx context.Context, m *entity.StockMovement) error {
	query := `
		INSERT INTO stock_movements (id, product_id, type, quantity, reference_type, reference_id, notes, created_by, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
		RETURNING created_at
	`
	if m.ID == uuid.Nil {
		m.ID = uuid.New()
	}
	if m.CreatedAt.IsZero() {
		m.CreatedAt = time.Now()
	}
	return r.pool.QueryRow(ctx, query,
		m.ID, m.ProductID, m.Type, m.Quantity, m.ReferenceType, m.ReferenceID, m.Notes, m.CreatedBy, m.CreatedAt,
	).Scan(&m.CreatedAt)
}


// GetMovementsByProductID mengambil riwayat mutasi stok suatu produk dengan paginasi.
func (r *stockRepo) GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	countQuery := `SELECT COUNT(*) FROM stock_movements WHERE product_id = $1`
	var total int64
	if err := r.pool.QueryRow(ctx, countQuery, productID).Scan(&total); err != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total mutasi stok: %w", err)
	}

	if limit <= 0 {
		limit = 10
	}
	if offset < 0 {
		offset = 0
	}

	query := `
		SELECT id, product_id, type, quantity, COALESCE(reference_type, ''), reference_id, COALESCE(notes, ''), created_by, created_at
		FROM stock_movements
		WHERE product_id = $1
		ORDER BY created_at DESC
		LIMIT $2 OFFSET $3
	`
	rows, err := r.pool.Query(ctx, query, productID, limit, offset)
	if err != nil {
		return nil, 0, fmt.Errorf("gagal query riwayat mutasi stok: %w", err)
	}
	defer rows.Close()

	var movements []entity.StockMovement
	for rows.Next() {
		var m entity.StockMovement
		var refType, notes string
		var refID *uuid.UUID

		if err := rows.Scan(
			&m.ID, &m.ProductID, &m.Type, &m.Quantity, &refType, &refID, &notes, &m.CreatedBy, &m.CreatedAt,
		); err != nil {
			return nil, 0, fmt.Errorf("gagal scan mutasi stok: %w", err)
		}

		m.ReferenceType = refType
		m.ReferenceID = refID
		m.Notes = notes
		movements = append(movements, m)
	}

	return movements, total, nil
}

// DeductStockAtomic mengurangi kuantitas stok produk dan mencatat mutasi keluar secara atomik (ACID).
func (r *stockRepo) DeductStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	tx, err := r.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("gagal memulai transaksi database: %w", err)
	}
	defer tx.Rollback(ctx)

	// Kurangi stok dengan klausa pengaman stok mencukupi
	updateQuery := `
		UPDATE products
		SET stock = stock - $1, updated_at = NOW()
		WHERE id = $2 AND stock >= $1
	`
	tag, err := tx.Exec(ctx, updateQuery, quantity, productID)
	if err != nil {
		return fmt.Errorf("gagal mengeksekusi update stok: %w", err)
	}
	if tag.RowsAffected() == 0 {
		// Periksa apakah produk ada atau stok tidak cukup
		var currentStock int
		checkErr := tx.QueryRow(ctx, "SELECT stock FROM products WHERE id = $1", productID).Scan(&currentStock)
		if errors.Is(checkErr, pgx.ErrNoRows) {
			return errors.New("produk tidak ditemukan")
		}
		return entity.ErrInsufficientStock
	}

	// Catat riwayat mutasi stok
	insertQuery := `
		INSERT INTO stock_movements (id, product_id, type, quantity, reference_type, reference_id, notes, created_by, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
	`
	if movement.ID == uuid.Nil {
		movement.ID = uuid.New()
	}
	if movement.CreatedAt.IsZero() {
		movement.CreatedAt = time.Now()
	}
	_, err = tx.Exec(ctx, insertQuery,
		movement.ID, movement.ProductID, movement.Type, movement.Quantity, movement.ReferenceType, movement.ReferenceID, movement.Notes, movement.CreatedBy, movement.CreatedAt,
	)
	if err != nil {
		return fmt.Errorf("gagal mencatat mutasi stok: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("gagal commit transaksi mutasi stok: %w", err)
	}

	return nil
}

// AddStockAtomic menambah kuantitas stok produk dan mencatat mutasi masuk secara atomik (ACID).
func (r *stockRepo) AddStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	tx, err := r.pool.Begin(ctx)
	if err != nil {
		return fmt.Errorf("gagal memulai transaksi database: %w", err)
	}
	defer tx.Rollback(ctx)

	updateQuery := `
		UPDATE products
		SET stock = stock + $1, updated_at = NOW()
		WHERE id = $2
	`
	tag, err := tx.Exec(ctx, updateQuery, quantity, productID)
	if err != nil {
		return fmt.Errorf("gagal mengeksekusi penambahan stok: %w", err)
	}
	if tag.RowsAffected() == 0 {
		return errors.New("produk tidak ditemukan")
	}

	insertQuery := `
		INSERT INTO stock_movements (id, product_id, type, quantity, reference_type, reference_id, notes, created_by, created_at)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
	`
	if movement.ID == uuid.Nil {
		movement.ID = uuid.New()
	}
	if movement.CreatedAt.IsZero() {
		movement.CreatedAt = time.Now()
	}
	_, err = tx.Exec(ctx, insertQuery,
		movement.ID, movement.ProductID, movement.Type, movement.Quantity, movement.ReferenceType, movement.ReferenceID, movement.Notes, movement.CreatedBy, movement.CreatedAt,
	)
	if err != nil {
		return fmt.Errorf("gagal mencatat mutasi stok restock: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("gagal commit transaksi restock: %w", err)
	}

	return nil
}
