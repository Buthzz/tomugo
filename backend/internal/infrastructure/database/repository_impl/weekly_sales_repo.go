// Implementasi repository histori penjualan 3 minggu terakhir menggunakan PostgreSQL v18 (TMG-121)
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/infrastructure/database"
)

type weeklySalesRepo struct {
	db *database.PostgresDB
}

// NewWeeklySalesRepository membuat instance WeeklySalesRepository berbasis PostgreSQL.
func NewWeeklySalesRepository(db *database.PostgresDB) repository.WeeklySalesRepository {
	return &weeklySalesRepo{db: db}
}

func (r *weeklySalesRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// GetWeeklySalesLast3Weeks menghitung total unit terjual per produk per minggu selama 21 hari terakhir (kasir POS + online).
func (r *weeklySalesRepo) GetWeeklySalesLast3Weeks(ctx context.Context, productIDs []uuid.UUID, refTime time.Time) (map[uuid.UUID][3]int, error) {
	result := make(map[uuid.UUID][3]int, len(productIDs))
	if len(productIDs) == 0 {
		return result, nil
	}

	p, err := r.pool()
	if err != nil {
		return nil, err
	}

	w1Start := refTime.AddDate(0, 0, -21)
	w2Start := refTime.AddDate(0, 0, -14)
	w3Start := refTime.AddDate(0, 0, -7)

	query := `
		SELECT
			sales.product_id,
			COALESCE(SUM(CASE WHEN sales.sold_at >= $2 AND sales.sold_at < $3 THEN sales.quantity ELSE 0 END), 0)::INT AS week1,
			COALESCE(SUM(CASE WHEN sales.sold_at >= $3 AND sales.sold_at < $4 THEN sales.quantity ELSE 0 END), 0)::INT AS week2,
			COALESCE(SUM(CASE WHEN sales.sold_at >= $4 AND sales.sold_at <= $5 THEN sales.quantity ELSE 0 END), 0)::INT AS week3
		FROM (
			SELECT ti.product_id, ti.quantity, t.created_at AS sold_at
			FROM transaction_items ti
			INNER JOIN transactions t ON t.id = ti.transaction_id
			WHERE t.status <> 'cancelled'
			  AND ti.product_id = ANY($1)
			  AND t.created_at >= $2
			  AND t.created_at <= $5
			UNION ALL
			SELECT oi.product_id, oi.quantity, o.created_at AS sold_at
			FROM order_items oi
			INNER JOIN orders o ON o.id = oi.order_id
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
			  AND oi.product_id = ANY($1)
			  AND o.created_at >= $2
			  AND o.created_at <= $5
		) sales
		GROUP BY sales.product_id
	`

	rows, err := p.Query(ctx, query, productIDs, w1Start, w2Start, w3Start, refTime)
	if err != nil {
		return nil, fmt.Errorf("gagal query GetWeeklySalesLast3Weeks: %w", err)
	}
	defer rows.Close()

	for rows.Next() {
		var pid uuid.UUID
		var w1, w2, w3 int
		if scanErr := rows.Scan(&pid, &w1, &w2, &w3); scanErr != nil {
			return nil, fmt.Errorf("gagal scan baris GetWeeklySalesLast3Weeks: %w", scanErr)
		}
		result[pid] = [3]int{w1, w2, w3}
	}

	if rowsErr := rows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("gagal iterasi hasil GetWeeklySalesLast3Weeks: %w", rowsErr)
	}

	return result, nil
}
