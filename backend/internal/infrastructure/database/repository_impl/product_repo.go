// Implementasi repository produk menggunakan PostgreSQL v18 dan driver pgx/v5
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"strings"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
)

type productRepo struct {
	pool *pgxpool.Pool
}

// NewProductRepository membuat implementasi ProductRepository menggunakan pgxpool.Pool.
func NewProductRepository(pool *pgxpool.Pool) repository.ProductRepository {
	return &productRepo{pool: pool}
}

func (r *productRepo) Create(ctx context.Context, p *entity.Product) error {
	query := `
		INSERT INTO products (name, description, image_url, sell_price, buy_price, stock, min_stock, unit, is_active, created_by)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
		RETURNING id, created_at, updated_at
	`
	return r.pool.QueryRow(ctx, query,
		p.Name, p.Description, p.ImageURL, p.SellPrice, p.BuyPrice, p.Stock, p.MinStock, p.Unit, p.IsActive, p.CreatedBy,
	).Scan(&p.ID, &p.CreatedAt, &p.UpdatedAt)
}

func (r *productRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	query := `
		SELECT id, name, COALESCE(description, ''), COALESCE(image_url, ''), sell_price, buy_price, stock, min_stock, unit, is_active, created_by, created_at, updated_at
		FROM products
		WHERE id = $1
	`
	var p entity.Product
	var desc, img string
	err := r.pool.QueryRow(ctx, query, id).Scan(
		&p.ID, &p.Name, &desc, &img, &p.SellPrice, &p.BuyPrice, &p.Stock, &p.MinStock, &p.Unit, &p.IsActive, &p.CreatedBy, &p.CreatedAt, &p.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByID product: %w", err)
	}
	p.Description = desc
	p.ImageURL = img
	return &p, nil
}

func (r *productRepo) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	var conditions []string
	var args []any
	argIndex := 1

	if filter.Search != "" {
		conditions = append(conditions, fmt.Sprintf("name ILIKE $%d", argIndex))
		args = append(args, "%"+filter.Search+"%")
		argIndex++
	}

	if filter.IsActive != nil {
		conditions = append(conditions, fmt.Sprintf("is_active = $%d", argIndex))
		args = append(args, *filter.IsActive)
		argIndex++
	}

	if filter.LowStockOnly != nil && *filter.LowStockOnly {
		conditions = append(conditions, "stock <= min_stock")
	}

	whereClause := ""
	if len(conditions) > 0 {
		whereClause = "WHERE " + strings.Join(conditions, " AND ")
	}

	// Hitung total items
	countQuery := fmt.Sprintf("SELECT COUNT(*) FROM products %s", whereClause)
	var totalItems int64
	if err := r.pool.QueryRow(ctx, countQuery, args...).Scan(&totalItems); err != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total produk: %w", err)
	}

	// Ambil data dengan pagination
	page := filter.Page
	if page <= 0 {
		page = 1
	}
	limit := filter.Limit
	if limit <= 0 {
		limit = 10
	}
	offset := (page - 1) * limit

	dataQuery := fmt.Sprintf(`
		SELECT id, name, COALESCE(description, ''), COALESCE(image_url, ''), sell_price, buy_price, stock, min_stock, unit, is_active, created_by, created_at, updated_at
		FROM products
		%s
		ORDER BY created_at DESC
		LIMIT $%d OFFSET $%d
	`, whereClause, argIndex, argIndex+1)

	args = append(args, limit, offset)

	rows, err := r.pool.Query(ctx, dataQuery, args...)
	if err != nil {
		return nil, 0, fmt.Errorf("gagal query list produk: %w", err)
	}
	defer rows.Close()

	var products []entity.Product
	for rows.Next() {
		var p entity.Product
		var desc, img string
		if err := rows.Scan(
			&p.ID, &p.Name, &desc, &img, &p.SellPrice, &p.BuyPrice, &p.Stock, &p.MinStock, &p.Unit, &p.IsActive, &p.CreatedBy, &p.CreatedAt, &p.UpdatedAt,
		); err != nil {
			return nil, 0, fmt.Errorf("gagal scan baris produk: %w", err)
		}
		p.Description = desc
		p.ImageURL = img
		products = append(products, p)
	}

	return products, totalItems, nil
}

func (r *productRepo) Update(ctx context.Context, p *entity.Product) error {
	query := `
		UPDATE products
		SET
			name = $1,
			description = $2,
			image_url = $3,
			sell_price = $4,
			buy_price = $5,
			stock = $6,
			min_stock = $7,
			unit = $8,
			is_active = $9,
			updated_at = NOW()
		WHERE id = $10
	`
	_, err := r.pool.Exec(ctx, query,
		p.Name, p.Description, p.ImageURL, p.SellPrice, p.BuyPrice, p.Stock, p.MinStock, p.Unit, p.IsActive, p.ID,
	)
	if err != nil {
		return fmt.Errorf("gagal update produk: %w", err)
	}
	return nil
}

func (r *productRepo) Delete(ctx context.Context, id uuid.UUID) error {
	query := `DELETE FROM products WHERE id = $1`
	_, err := r.pool.Exec(ctx, query, id)
	if err != nil {
		return fmt.Errorf("gagal delete produk: %w", err)
	}
	return nil
}
