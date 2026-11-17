// Implementasi repository mutasi stok menggunakan PostgreSQL v18 dan driver pgx/v5 (TMG-33, TMG-33)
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
	"tomugo/backend/internal/infrastructure/database"
)

type stockRepo struct {
	db *database.PostgresDB
}

// NewStockRepository membuat implementasi StockRepository berbasis PostgreSQL.
func NewStockRepository(db *database.PostgresDB) repository.StockRepository {
	return &stockRepo{db: db}
}

func (r *stockRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// RecordMovement mencatat riwayat mutasi stok ke tabel stock_movements.
func (r *stockRepo) RecordMovement(ctx context.Context, m *entity.StockMovement) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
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
	return p.QueryRow(ctx, query,
		m.ID, m.ProductID, m.Type, m.Quantity, m.ReferenceType, m.ReferenceID, m.Notes, m.CreatedBy, m.CreatedAt,
	).Scan(&m.CreatedAt)
}

// GetMovementsByProductID mengambil riwayat mutasi stok suatu produk dengan paginasi.
func (r *stockRepo) GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	p, err := r.pool()
	if err != nil {
		return nil, 0, err
	}
	countQuery := `SELECT COUNT(*) FROM stock_movements WHERE product_id = $1`
	var total int64
	if countErr := p.QueryRow(ctx, countQuery, productID).Scan(&total); countErr != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total mutasi stok: %w", countErr)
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
	rows, queryErr := p.Query(ctx, query, productID, limit, offset)
	if queryErr != nil {
		return nil, 0, fmt.Errorf("gagal query riwayat mutasi stok: %w", queryErr)
	}
	defer rows.Close()

	var movements []entity.StockMovement
	for rows.Next() {
		var m entity.StockMovement
		var refType, notes string
		var refID *uuid.UUID

		if scanErr := rows.Scan(
			&m.ID, &m.ProductID, &m.Type, &m.Quantity, &refType, &refID, &notes, &m.CreatedBy, &m.CreatedAt,
		); scanErr != nil {
			return nil, 0, fmt.Errorf("gagal scan mutasi stok: %w", scanErr)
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
	p, err := r.pool()
	if err != nil {
		return err
	}
	tx, beginErr := p.Begin(ctx)
	if beginErr != nil {
		return fmt.Errorf("gagal memulai transaksi database: %w", beginErr)
	}
	defer tx.Rollback(ctx)

	// Kurangi stok dengan klausa pengaman stok mencukupi
	updateQuery := `
		UPDATE products
		SET stock = stock - $1, updated_at = NOW()
		WHERE id = $2 AND stock >= $1
	`
	tag, execErr := tx.Exec(ctx, updateQuery, quantity, productID)
	if execErr != nil {
		return fmt.Errorf("gagal mengeksekusi update stok: %w", execErr)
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
	_, insertErr := tx.Exec(ctx, insertQuery,
		movement.ID, movement.ProductID, movement.Type, movement.Quantity, movement.ReferenceType, movement.ReferenceID, movement.Notes, movement.CreatedBy, movement.CreatedAt,
	)
	if insertErr != nil {
		return fmt.Errorf("gagal mencatat mutasi stok: %w", insertErr)
	}

	if commitErr := tx.Commit(ctx); commitErr != nil {
		return fmt.Errorf("gagal commit transaksi mutasi stok: %w", commitErr)
	}

	return nil
}

// AddStockAtomic menambah kuantitas stok produk dan mencatat mutasi masuk secara atomik (ACID).
func (r *stockRepo) AddStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	tx, beginErr := p.Begin(ctx)
	if beginErr != nil {
		return fmt.Errorf("gagal memulai transaksi database: %w", beginErr)
	}
	defer tx.Rollback(ctx)

	updateQuery := `
		UPDATE products
		SET stock = stock + $1, updated_at = NOW()
		WHERE id = $2
	`
	tag, execErr := tx.Exec(ctx, updateQuery, quantity, productID)
	if execErr != nil {
		return fmt.Errorf("gagal mengeksekusi penambahan stok: %w", execErr)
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
	_, insertErr := tx.Exec(ctx, insertQuery,
		movement.ID, movement.ProductID, movement.Type, movement.Quantity, movement.ReferenceType, movement.ReferenceID, movement.Notes, movement.CreatedBy, movement.CreatedAt,
	)
	if insertErr != nil {
		return fmt.Errorf("gagal mencatat mutasi stok restock: %w", insertErr)
	}

	if commitErr := tx.Commit(ctx); commitErr != nil {
		return fmt.Errorf("gagal commit transaksi restock: %w", commitErr)
	}

	return nil
}
