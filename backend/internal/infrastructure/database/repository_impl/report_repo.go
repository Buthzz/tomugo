// Implementasi repository laporan dan analitik menggunakan PostgreSQL v18 (TMG-83, TMG-84)
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/infrastructure/database"
)

type reportRepo struct {
	db *database.PostgresDB
}

// NewReportRepository membuat instance ReportRepository berbasis PostgreSQL.
func NewReportRepository(db *database.PostgresDB) repository.ReportRepository {
	return &reportRepo{db: db}
}

func (r *reportRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// GetTopProducts mengambil daftar produk dengan jumlah terjual terbanyak dari gabungan transaksi kasir POS dan order online.
func (r *reportRepo) GetTopProducts(ctx context.Context, startTime, endTime time.Time, limit int) ([]entity.TopProduct, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}

	if limit <= 0 || limit > 5 {
		limit = 5
	}

	query := `
		SELECT
			p.id,
			p.name,
			COALESCE(p.category, 'Sembako'),
			COALESCE(p.image_url, ''),
			p.unit,
			COALESCE(SUM(sales.quantity), 0)::BIGINT AS total_sold,
			COALESCE(SUM(sales.subtotal), 0)::BIGINT AS total_revenue
		FROM (
			SELECT ti.product_id, ti.quantity, ti.subtotal
			FROM transaction_items ti
			INNER JOIN transactions t ON t.id = ti.transaction_id
			WHERE t.status <> 'cancelled'
			  AND t.created_at >= $1
			  AND t.created_at <= $2
			UNION ALL
			SELECT oi.product_id, oi.quantity, oi.subtotal
			FROM order_items oi
			INNER JOIN orders o ON o.id = oi.order_id
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
			  AND o.created_at >= $1
			  AND o.created_at <= $2
		) sales
		INNER JOIN products p ON p.id = sales.product_id
		GROUP BY p.id, p.name, p.category, p.image_url, p.unit
		ORDER BY total_sold DESC, total_revenue DESC, p.name ASC
		LIMIT $3
	`

	rows, err := p.Query(ctx, query, startTime, endTime, limit)
	if err != nil {
		return nil, fmt.Errorf("gagal query GetTopProducts: %w", err)
	}
	defer rows.Close()

	results := make([]entity.TopProduct, 0)
	for rows.Next() {
		var item entity.TopProduct
		if scanErr := rows.Scan(
			&item.ProductID,
			&item.Name,
			&item.Category,
			&item.ImageURL,
			&item.Unit,
			&item.TotalSold,
			&item.TotalRevenue,
		); scanErr != nil {
			return nil, fmt.Errorf("gagal scan baris GetTopProducts: %w", scanErr)
		}
		results = append(results, item)
	}

	if rowsErr := rows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("gagal iterasi hasil GetTopProducts: %w", rowsErr)
	}

	return results, nil
}
