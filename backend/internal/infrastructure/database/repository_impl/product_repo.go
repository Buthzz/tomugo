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
	"tomugo/backend/internal/infrastructure/database"
)

type productRepo struct {
	db *database.PostgresDB
}

// NewProductRepository membuat implementasi ProductRepository menggunakan PostgresDB.
func NewProductRepository(db *database.PostgresDB) repository.ProductRepository {
	return &productRepo{db: db}
}

func (r *productRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

func (r *productRepo) Create(ctx context.Context, p *entity.Product) error {
	pool, err := r.pool()
	if err != nil {
		return err
	}
	category := p.Category
	if category == "" {
		category = "Sembako"
	}
	p.Category = category
	if strings.TrimSpace(p.ImageURL) == "" {
		p.ImagePath = ""
	} else if p.ImagePath == "" {
		p.ImagePath = entity.NormalizeObjectKey(p.ImageURL, "")
	}

	query := `
		INSERT INTO products (name, description, image_url, image_path, category, sell_price, buy_price, stock, min_stock, unit, is_active, created_by)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
		RETURNING id, created_at, updated_at
	`
	return pool.QueryRow(ctx, query,
		p.Name, p.Description, p.ImageURL, p.ImagePath, p.Category, p.SellPrice, p.BuyPrice, p.Stock, p.MinStock, p.Unit, p.IsActive, p.CreatedBy,
	).Scan(&p.ID, &p.CreatedAt, &p.UpdatedAt)
}

func (r *productRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	pool, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, name, COALESCE(description, ''), COALESCE(image_url, ''), COALESCE(image_path, ''), COALESCE(category, 'Sembako'), sell_price, buy_price, stock, min_stock, unit, is_active, created_by, created_at, updated_at
		FROM products
		WHERE id = $1
	`
	var p entity.Product
	var desc, img, imgPath, cat string
	scanErr := pool.QueryRow(ctx, query, id).Scan(
		&p.ID, &p.Name, &desc, &img, &imgPath, &cat, &p.SellPrice, &p.BuyPrice, &p.Stock, &p.MinStock, &p.Unit, &p.IsActive, &p.CreatedBy, &p.CreatedAt, &p.UpdatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByID product: %w", scanErr)
	}
	p.Description = desc
	p.ImageURL = img
	p.ImagePath = imgPath
	p.Category = cat
	return &p, nil
}

func (r *productRepo) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	pool, err := r.pool()
	if err != nil {
		return nil, 0, err
	}
	var conditions []string
	var args []any
	argIndex := 1

	if filter.Search != "" {
		conditions = append(conditions, fmt.Sprintf("(name ILIKE $%d OR COALESCE(description, '') ILIKE $%d)", argIndex, argIndex))
		args = append(args, "%"+filter.Search+"%")
		argIndex++
	}

	if filter.Category != "" {
		conditions = append(conditions, fmt.Sprintf("category ILIKE $%d", argIndex))
		args = append(args, filter.Category)
		argIndex++
	}

	if filter.InStockOnly != nil && *filter.InStockOnly {
		conditions = append(conditions, "stock > 0")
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
	if countErr := pool.QueryRow(ctx, countQuery, args...).Scan(&totalItems); countErr != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total produk: %w", countErr)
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
		SELECT id, name, COALESCE(description, ''), COALESCE(image_url, ''), COALESCE(image_path, ''), COALESCE(category, 'Sembako'), sell_price, buy_price, stock, min_stock, unit, is_active, created_by, created_at, updated_at
		FROM products
		%s
		ORDER BY created_at DESC
		LIMIT $%d OFFSET $%d
	`, whereClause, argIndex, argIndex+1)

	args = append(args, limit, offset)

	rows, queryErr := pool.Query(ctx, dataQuery, args...)
	if queryErr != nil {
		return nil, 0, fmt.Errorf("gagal query list produk: %w", queryErr)
	}
	defer rows.Close()

	var products []entity.Product
	for rows.Next() {
		var p entity.Product
		var desc, img, imgPath, cat string
		if scanErr := rows.Scan(
			&p.ID, &p.Name, &desc, &img, &imgPath, &cat, &p.SellPrice, &p.BuyPrice, &p.Stock, &p.MinStock, &p.Unit, &p.IsActive, &p.CreatedBy, &p.CreatedAt, &p.UpdatedAt,
		); scanErr != nil {
			return nil, 0, fmt.Errorf("gagal scan baris produk: %w", scanErr)
		}
		p.Description = desc
		p.ImageURL = img
		p.ImagePath = imgPath
		p.Category = cat
		products = append(products, p)
	}

	return products, totalItems, nil
}

func (r *productRepo) Update(ctx context.Context, p *entity.Product) error {
	pool, err := r.pool()
	if err != nil {
		return err
	}
	category := p.Category
	if category == "" {
		category = "Sembako"
	}

	if strings.TrimSpace(p.ImageURL) == "" {
		p.ImagePath = ""
	} else if p.ImagePath == "" {
		p.ImagePath = entity.NormalizeObjectKey(p.ImageURL, "")
	}

	query := `
		UPDATE products
		SET
			name = $1,
			description = $2,
			image_url = $3,
			image_path = $4,
			category = $5,
			sell_price = $6,
			buy_price = $7,
			stock = $8,
			min_stock = $9,
			unit = $10,
			is_active = $11,
			updated_at = NOW()
		WHERE id = $12
	`
	_, execErr := pool.Exec(ctx, query,
		p.Name, p.Description, p.ImageURL, p.ImagePath, category, p.SellPrice, p.BuyPrice, p.Stock, p.MinStock, p.Unit, p.IsActive, p.ID,
	)
	if execErr != nil {
		return fmt.Errorf("gagal update produk: %w", execErr)
	}
	return nil
}

func (r *productRepo) Delete(ctx context.Context, id uuid.UUID) error {
	pool, err := r.pool()
	if err != nil {
		return err
	}

	// Cek apakah produk pernah tercatat di mutasi stok, transaksi POS, atau pesanan online (ON DELETE RESTRICT).
	var hasReferences bool
	refQuery := `
		SELECT (
			EXISTS(SELECT 1 FROM stock_movements WHERE product_id = $1) OR
			EXISTS(SELECT 1 FROM transaction_items WHERE product_id = $1) OR
			EXISTS(SELECT 1 FROM order_items WHERE product_id = $1)
		)
	`
	if refErr := pool.QueryRow(ctx, refQuery, id).Scan(&hasReferences); refErr != nil {
		return fmt.Errorf("gagal memeriksa keterkaitan data produk: %w", refErr)
	}

	if hasReferences {
		// Soft-delete (nonaktifkan) agar integritas riwayat transaksi, pesanan, dan mutasi stok tetap terjaga.
		if _, deactErr := pool.Exec(ctx, `UPDATE products SET is_active = false, updated_at = NOW() WHERE id = $1`, id); deactErr != nil {
			return fmt.Errorf("gagal menonaktifkan produk: %w", deactErr)
		}
		return nil
	}

	query := `DELETE FROM products WHERE id = $1`
	if _, execErr := pool.Exec(ctx, query, id); execErr != nil {
		return fmt.Errorf("gagal delete produk: %w", execErr)
	}
	return nil
}
