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

// GetSalesReport mengagregasi penjualan POS (tunai vs non-tunai) dan pesanan online berbasis BIGINT Rupiah & zona Asia/Jakarta (TMG-80).
func (r *reportRepo) GetSalesReport(ctx context.Context, startTime, endTime time.Time) (*entity.SalesReport, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}

	report := &entity.SalesReport{
		DailyPoints:         make([]entity.DailySalesPoint, 0),
		TopProducts:         make([]entity.TopProduct, 0),
		MissingCostProducts: make([]entity.MissingCostProduct, 0),
	}

	// 1. Ringkasan transaksi kasir (POS) tunai vs non-tunai
	posSummaryQuery := `
		SELECT
			COALESCE(SUM(CASE WHEN t.payment_method = 'cash' THEN ROUND(t.total_amount)::BIGINT ELSE 0 END), 0)::BIGINT,
			COALESCE(SUM(CASE WHEN t.payment_method <> 'cash' THEN ROUND(t.total_amount)::BIGINT ELSE 0 END), 0)::BIGINT,
			COUNT(*)::BIGINT
		FROM transactions t
		WHERE t.status <> 'cancelled'
		  AND t.created_at >= $1
		  AND t.created_at <= $2
	`
	if err := p.QueryRow(ctx, posSummaryQuery, startTime, endTime).Scan(
		&report.POSCashRevenue,
		&report.POSNonCashRevenue,
		&report.POSTransactionCount,
	); err != nil {
		return nil, fmt.Errorf("gagal query ringkasan transaksi POS: %w", err)
	}

	// 2. Ringkasan pesanan online (status terbayar s.d. selesai) berdasarkan item terjual & HPP snapshot historis
	onlineSummaryQuery := `
		SELECT
			COALESCE(SUM(ROUND(oi.subtotal)::BIGINT), 0)::BIGINT,
			COUNT(DISTINCT o.id)::BIGINT
		FROM orders o
		INNER JOIN order_items oi ON oi.order_id = o.id
		WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
		  AND o.created_at >= $1
		  AND o.created_at <= $2
	`
	if err := p.QueryRow(ctx, onlineSummaryQuery, startTime, endTime).Scan(
		&report.OnlineOrderRevenue,
		&report.OnlineOrderCount,
	); err != nil {
		return nil, fmt.Errorf("gagal query ringkasan order online: %w", err)
	}

	// 3. Total HPP historis gabungan (memprioritaskan cost_price_snapshot, fallback buy_price produk saat snapshot = 0)
	costQuery := `
		SELECT COALESCE(SUM(line_cost), 0)::BIGINT
		FROM (
			SELECT (ti.quantity * COALESCE(NULLIF(ti.cost_price_snapshot, 0), ROUND(p.buy_price)::BIGINT))::BIGINT AS line_cost
			FROM transaction_items ti
			INNER JOIN transactions t ON t.id = ti.transaction_id
			INNER JOIN products p ON p.id = ti.product_id
			WHERE t.status <> 'cancelled'
			  AND t.created_at >= $1
			  AND t.created_at <= $2
			UNION ALL
			SELECT (oi.quantity * COALESCE(NULLIF(oi.cost_price_snapshot, 0), ROUND(p.buy_price)::BIGINT))::BIGINT AS line_cost
			FROM order_items oi
			INNER JOIN orders o ON o.id = oi.order_id
			INNER JOIN products p ON p.id = oi.product_id
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered')
			  AND o.created_at >= $1
			  AND o.created_at <= $2
		) costs
	`
	if err := p.QueryRow(ctx, costQuery, startTime, endTime).Scan(&report.TotalCost); err != nil {
		return nil, fmt.Errorf("gagal query total HPP historis: %w", err)
	}

	report.TotalRevenue = report.POSCashRevenue + report.POSNonCashRevenue + report.OnlineOrderRevenue
	report.GrossProfit = report.TotalRevenue - report.TotalCost
	report.TotalTransactions = report.POSTransactionCount + report.OnlineOrderCount

	// 4. Tren harian dalam zona waktu Asia/Jakarta (WIB / UTC+7)
	dailyQuery := `
		SELECT
			TO_CHAR(day_wib, 'YYYY-MM-DD') AS day_label,
			COALESCE(SUM(revenue), 0)::BIGINT AS total_rev,
			COALESCE(SUM(cost), 0)::BIGINT AS total_cost,
			COALESCE(SUM(tx_count), 0)::BIGINT AS total_tx
		FROM (
			SELECT
				(t.created_at AT TIME ZONE 'Asia/Jakarta')::DATE AS day_wib,
				ROUND(ti.subtotal)::BIGINT AS revenue,
				(ti.quantity * COALESCE(NULLIF(ti.cost_price_snapshot, 0), ROUND(p.buy_price)::BIGINT))::BIGINT AS cost,
				0::BIGINT AS tx_count
			FROM transaction_items ti
			INNER JOIN transactions t ON t.id = ti.transaction_id
			INNER JOIN products p ON p.id = ti.product_id
			WHERE t.status <> 'cancelled' AND t.created_at >= $1 AND t.created_at <= $2
			UNION ALL
			SELECT
				(o.created_at AT TIME ZONE 'Asia/Jakarta')::DATE AS day_wib,
				ROUND(oi.subtotal)::BIGINT AS revenue,
				(oi.quantity * COALESCE(NULLIF(oi.cost_price_snapshot, 0), ROUND(p.buy_price)::BIGINT))::BIGINT AS cost,
				0::BIGINT AS tx_count
			FROM order_items oi
			INNER JOIN orders o ON o.id = oi.order_id
			INNER JOIN products p ON p.id = oi.product_id
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered') AND o.created_at >= $1 AND o.created_at <= $2
			UNION ALL
			SELECT
				(t.created_at AT TIME ZONE 'Asia/Jakarta')::DATE AS day_wib,
				0::BIGINT, 0::BIGINT, 1::BIGINT
			FROM transactions t
			WHERE t.status <> 'cancelled' AND t.created_at >= $1 AND t.created_at <= $2
			UNION ALL
			SELECT
				(o.created_at AT TIME ZONE 'Asia/Jakarta')::DATE AS day_wib,
				0::BIGINT, 0::BIGINT, 1::BIGINT
			FROM orders o
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered') AND o.created_at >= $1 AND o.created_at <= $2
		) daily
		GROUP BY day_wib
		ORDER BY day_wib ASC
	`
	dailyRows, err := p.Query(ctx, dailyQuery, startTime, endTime)
	if err != nil {
		return nil, fmt.Errorf("gagal query tren penjualan harian WIB: %w", err)
	}
	defer dailyRows.Close()

	for dailyRows.Next() {
		var pt entity.DailySalesPoint
		if scanErr := dailyRows.Scan(&pt.Date, &pt.Revenue, &pt.CostOfGoods, &pt.TransactionCount); scanErr != nil {
			return nil, fmt.Errorf("gagal scan tren penjualan harian: %w", scanErr)
		}
		pt.GrossProfit = pt.Revenue - pt.CostOfGoods
		report.DailyPoints = append(report.DailyPoints, pt)
	}
	if rowsErr := dailyRows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("gagal iterasi tren harian: %w", rowsErr)
	}

	// 5. Produk terlaris periode berjalan + identifikasi produk tanpa HPP (missing cost)
	topProducts, err := r.GetTopProducts(ctx, startTime, endTime, 5)
	if err != nil {
		return nil, err
	}
	report.TopProducts = topProducts

	missingQuery := `
		SELECT p.id, p.name, COALESCE(SUM(sales.quantity), 0)::BIGINT AS qty_sold
		FROM (
			SELECT ti.product_id, ti.quantity, COALESCE(NULLIF(ti.cost_price_snapshot, 0), ROUND(pr.buy_price)::BIGINT) AS eff_cost
			FROM transaction_items ti
			INNER JOIN transactions t ON t.id = ti.transaction_id
			INNER JOIN products pr ON pr.id = ti.product_id
			WHERE t.status <> 'cancelled' AND t.created_at >= $1 AND t.created_at <= $2
			UNION ALL
			SELECT oi.product_id, oi.quantity, COALESCE(NULLIF(oi.cost_price_snapshot, 0), ROUND(pr.buy_price)::BIGINT) AS eff_cost
			FROM order_items oi
			INNER JOIN orders o ON o.id = oi.order_id
			INNER JOIN products pr ON pr.id = oi.product_id
			WHERE o.status IN ('paid', 'processing', 'shipped', 'delivered') AND o.created_at >= $1 AND o.created_at <= $2
		) sales
		INNER JOIN products p ON p.id = sales.product_id
		WHERE sales.eff_cost <= 0
		GROUP BY p.id, p.name
		ORDER BY qty_sold DESC
	`
	missingRows, err := p.Query(ctx, missingQuery, startTime, endTime)
	if err != nil {
		return nil, fmt.Errorf("gagal memeriksa produk tanpa HPP: %w", err)
	}
	defer missingRows.Close()

	for missingRows.Next() {
		var mp entity.MissingCostProduct
		if scanErr := missingRows.Scan(&mp.ProductID, &mp.Name, &mp.QtySold); scanErr != nil {
			return nil, fmt.Errorf("gagal scan produk tanpa HPP: %w", scanErr)
		}
		report.MissingCostProducts = append(report.MissingCostProducts, mp)
	}
	if rowsErr := missingRows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("gagal iterasi produk tanpa HPP: %w", rowsErr)
	}

	return report, nil
}
