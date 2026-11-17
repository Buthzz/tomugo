// Implementasi repository pesanan belanja online menggunakan PostgreSQL v18 (TMG-58, TMG-59)
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/infrastructure/database"
)

type orderRepo struct {
	db *database.PostgresDB
}

// NewOrderRepository membuat instance baru OrderRepository berbasis PostgreSQL.
func NewOrderRepository(db *database.PostgresDB) repository.OrderRepository {
	return &orderRepo{db: db}
}

func (r *orderRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// Create menyimpan header pesanan beserta seluruh baris item pesanan secara atomik dalam satu DB transaction.
func (r *orderRepo) Create(ctx context.Context, order *entity.Order) error {
	p, poolErr := r.pool()
	if poolErr != nil {
		return poolErr
	}

	tx, err := p.Begin(ctx)
	if err != nil {
		return fmt.Errorf("gagal memulai transaksi database order: %w", err)
	}
	defer tx.Rollback(ctx)

	if order.ID == uuid.Nil {
		order.ID = uuid.New()
	}
	if order.CreatedAt.IsZero() {
		order.CreatedAt = time.Now()
	}
	order.UpdatedAt = order.CreatedAt

	insertOrderQuery := `
		INSERT INTO orders (
			id, order_number, buyer_id, status, delivery_type, shipping_address,
			subtotal, shipping_cost, total_amount, payment_method, payment_ref, notes,
			created_at, updated_at
		) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14)
	`
	_, err = tx.Exec(ctx, insertOrderQuery,
		order.ID,
		order.OrderNumber,
		order.BuyerID,
		string(order.Status),
		string(order.DeliveryType),
		order.ShippingAddress,
		float64(order.Subtotal),
		float64(order.ShippingCost),
		float64(order.TotalAmount),
		order.PaymentMethod,
		order.PaymentRef,
		order.Notes,
		order.CreatedAt,
		order.UpdatedAt,
	)
	if err != nil {
		return fmt.Errorf("gagal insert header pesanan (%s): %w", order.OrderNumber, err)
	}

	insertItemQuery := `
		INSERT INTO order_items (id, order_id, product_id, quantity, unit_price, subtotal)
		VALUES ($1, $2, $3, $4, $5, $6)
	`
	for i := range order.Items {
		item := &order.Items[i]
		if item.ID == uuid.Nil {
			item.ID = uuid.New()
		}
		item.OrderID = order.ID

		_, err = tx.Exec(ctx, insertItemQuery,
			item.ID,
			item.OrderID,
			item.ProductID,
			item.Quantity,
			float64(item.UnitPrice),
			float64(item.Subtotal),
		)
		if err != nil {
			return fmt.Errorf("gagal insert baris item pesanan (produk %s): %w", item.ProductID, err)
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("gagal commit transaksi pesanan: %w", err)
	}

	return nil
}

// FindByID mengambil pesanan berdasarkan UUID beserta item barang dan profil pembeli.
func (r *orderRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Order, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT o.id, o.order_number, o.buyer_id, COALESCE(u.name, '') AS buyer_name,
		       COALESCE(u.phone, '') AS buyer_phone, COALESCE(u.email, '') AS buyer_email,
		       o.status, o.delivery_type, COALESCE(o.shipping_address, '') AS shipping_address,
		       o.subtotal, o.shipping_cost, o.total_amount,
		       COALESCE(o.payment_method, '') AS payment_method,
		       COALESCE(o.payment_ref, '') AS payment_ref,
		       COALESCE(o.notes, '') AS notes,
		       o.created_at, o.updated_at
		FROM orders o
		LEFT JOIN users u ON o.buyer_id = u.id
		WHERE o.id = $1
	`

	var o entity.Order
	var subtotal, shippingCost, totalAmount float64
	var statusStr, deliveryTypeStr string

	err := p.QueryRow(ctx, query, id).Scan(
		&o.ID,
		&o.OrderNumber,
		&o.BuyerID,
		&o.BuyerName,
		&o.BuyerPhone,
		&o.BuyerEmail,
		&statusStr,
		&deliveryTypeStr,
		&o.ShippingAddress,
		&subtotal,
		&shippingCost,
		&totalAmount,
		&o.PaymentMethod,
		&o.PaymentRef,
		&o.Notes,
		&o.CreatedAt,
		&o.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query detail pesanan: %w", err)
	}

	o.Status = entity.OrderStatus(statusStr)
	o.DeliveryType = entity.DeliveryType(deliveryTypeStr)
	o.Subtotal = int64(subtotal)
	o.ShippingCost = int64(shippingCost)
	o.TotalAmount = int64(totalAmount)

	// Ambil item produk
	items, err := r.loadOrderItems(ctx, o.ID)
	if err != nil {
		return nil, err
	}
	o.Items = items

	return &o, nil
}

// FindByOrderNumber mengambil pesanan berdasarkan kode pesanan unik.
func (r *orderRepo) FindByOrderNumber(ctx context.Context, orderNumber string) (*entity.Order, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT o.id, o.order_number, o.buyer_id, COALESCE(u.name, '') AS buyer_name,
		       COALESCE(u.phone, '') AS buyer_phone, COALESCE(u.email, '') AS buyer_email,
		       o.status, o.delivery_type, COALESCE(o.shipping_address, '') AS shipping_address,
		       o.subtotal, o.shipping_cost, o.total_amount,
		       COALESCE(o.payment_method, '') AS payment_method,
		       COALESCE(o.payment_ref, '') AS payment_ref,
		       COALESCE(o.notes, '') AS notes,
		       o.created_at, o.updated_at
		FROM orders o
		LEFT JOIN users u ON o.buyer_id = u.id
		WHERE o.order_number = $1
	`

	var o entity.Order
	var subtotal, shippingCost, totalAmount float64
	var statusStr, deliveryTypeStr string

	err := p.QueryRow(ctx, query, orderNumber).Scan(
		&o.ID,
		&o.OrderNumber,
		&o.BuyerID,
		&o.BuyerName,
		&o.BuyerPhone,
		&o.BuyerEmail,
		&statusStr,
		&deliveryTypeStr,
		&o.ShippingAddress,
		&subtotal,
		&shippingCost,
		&totalAmount,
		&o.PaymentMethod,
		&o.PaymentRef,
		&o.Notes,
		&o.CreatedAt,
		&o.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query pesanan by order_number: %w", err)
	}

	o.Status = entity.OrderStatus(statusStr)
	o.DeliveryType = entity.DeliveryType(deliveryTypeStr)
	o.Subtotal = int64(subtotal)
	o.ShippingCost = int64(shippingCost)
	o.TotalAmount = int64(totalAmount)

	items, err := r.loadOrderItems(ctx, o.ID)
	if err != nil {
		return nil, err
	}
	o.Items = items

	return &o, nil
}

// FindAllByBuyer mengambil riwayat pesanan milik pembeli tertentu, terurut dari yang terbaru (PPL-14, PPL-15).
func (r *orderRepo) FindAllByBuyer(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]entity.Order, int64, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, 0, poolErr
	}

	whereClauses := []string{"o.buyer_id = $1"}
	args := []any{buyerID}
	argIdx := 2

	if filter.Status != nil && *filter.Status != "" {
		whereClauses = append(whereClauses, fmt.Sprintf("o.status = $%d", argIdx))
		args = append(args, string(*filter.Status))
		argIdx++
	}

	whereSQL := strings.Join(whereClauses, " AND ")

	// Hitung total items
	countQuery := fmt.Sprintf("SELECT COUNT(*) FROM orders o WHERE %s", whereSQL)
	var totalItems int64
	if err := p.QueryRow(ctx, countQuery, args...).Scan(&totalItems); err != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total riwayat pesanan pembeli: %w", err)
	}

	// Paginasi
	page := filter.Page
	if page < 1 {
		page = 1
	}
	limit := filter.Limit
	if limit < 1 || limit > 100 {
		limit = 10
	}
	offset := (page - 1) * limit

	query := fmt.Sprintf(`
		SELECT o.id, o.order_number, o.buyer_id, o.status, o.delivery_type,
		       COALESCE(o.shipping_address, '') AS shipping_address,
		       o.subtotal, o.shipping_cost, o.total_amount,
		       COALESCE(o.payment_method, '') AS payment_method,
		       COALESCE(o.payment_ref, '') AS payment_ref,
		       COALESCE(o.notes, '') AS notes,
		       o.created_at, o.updated_at
		FROM orders o
		WHERE %s
		ORDER BY o.created_at DESC
		LIMIT $%d OFFSET $%d
	`, whereSQL, argIdx, argIdx+1)

	queryArgs := append(args, limit, offset)

	rows, err := p.Query(ctx, query, queryArgs...)
	if err != nil {
		return nil, 0, fmt.Errorf("gagal query riwayat pesanan pembeli: %w", err)
	}
	defer rows.Close()

	var orders []entity.Order
	var orderIDs []uuid.UUID

	for rows.Next() {
		var o entity.Order
		var subtotal, shippingCost, totalAmount float64
		var statusStr, deliveryTypeStr string

		if err := rows.Scan(
			&o.ID,
			&o.OrderNumber,
			&o.BuyerID,
			&statusStr,
			&deliveryTypeStr,
			&o.ShippingAddress,
			&subtotal,
			&shippingCost,
			&totalAmount,
			&o.PaymentMethod,
			&o.PaymentRef,
			&o.Notes,
			&o.CreatedAt,
			&o.UpdatedAt,
		); err != nil {
			return nil, 0, fmt.Errorf("gagal scan riwayat pesanan pembeli: %w", err)
		}

		o.Status = entity.OrderStatus(statusStr)
		o.DeliveryType = entity.DeliveryType(deliveryTypeStr)
		o.Subtotal = int64(subtotal)
		o.ShippingCost = int64(shippingCost)
		o.TotalAmount = int64(totalAmount)

		orders = append(orders, o)
		orderIDs = append(orderIDs, o.ID)
	}

	if err := rows.Err(); err != nil {
		return nil, 0, fmt.Errorf("error iterasi baris pesanan pembeli: %w", err)
	}

	// Batch load item barang untuk seluruh pesanan yang diambil
	if len(orderIDs) > 0 {
		itemMap, err := r.batchLoadOrderItems(ctx, orderIDs)
		if err == nil {
			for i := range orders {
				orders[i].Items = itemMap[orders[i].ID]
			}
		}
	}

	return orders, totalItems, nil
}

// FindAllForStore mengambil daftar pesanan masuk untuk operasional Kasir dan pengantar toko desa (PPL-16, PPL-17).
func (r *orderRepo) FindAllForStore(ctx context.Context, filter request.StoreOrderFilter) ([]entity.Order, int64, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, 0, poolErr
	}

	var whereClauses []string
	var args []any
	argIdx := 1

	// Filter delivery_only=true: hanya pesanan yang perlu diantar kurir toko desa (PPL-17)
	if filter.DeliveryOnly != nil && *filter.DeliveryOnly {
		whereClauses = append(whereClauses, "o.delivery_type = 'store_delivery'")
		// Pesanan aktif yang belum dibatalkan dan belum selesai
		whereClauses = append(whereClauses, "o.status IN ('paid', 'processing', 'shipped')")
	} else {
		if filter.DeliveryType != nil && *filter.DeliveryType != "" {
			whereClauses = append(whereClauses, fmt.Sprintf("o.delivery_type = $%d", argIdx))
			args = append(args, string(*filter.DeliveryType))
			argIdx++
		}
		if filter.Status != nil && *filter.Status != "" {
			whereClauses = append(whereClauses, fmt.Sprintf("o.status = $%d", argIdx))
			args = append(args, string(*filter.Status))
			argIdx++
		}
	}

	if filter.Search != "" {
		searchPattern := "%" + filter.Search + "%"
		whereClauses = append(whereClauses, fmt.Sprintf("(o.order_number ILIKE $%d OR u.name ILIKE $%d)", argIdx, argIdx))
		args = append(args, searchPattern)
		argIdx++
	}

	whereSQL := ""
	if len(whereClauses) > 0 {
		whereSQL = "WHERE " + strings.Join(whereClauses, " AND ")
	}

	countQuery := fmt.Sprintf(`
		SELECT COUNT(*)
		FROM orders o
		LEFT JOIN users u ON o.buyer_id = u.id
		%s
	`, whereSQL)

	var totalItems int64
	if err := p.QueryRow(ctx, countQuery, args...).Scan(&totalItems); err != nil {
		return nil, 0, fmt.Errorf("gagal menghitung total pesanan toko: %w", err)
	}

	page := filter.Page
	if page < 1 {
		page = 1
	}
	limit := filter.Limit
	if limit < 1 || limit > 100 {
		limit = 10
	}
	offset := (page - 1) * limit

	query := fmt.Sprintf(`
		SELECT o.id, o.order_number, o.buyer_id, COALESCE(u.name, 'Pelanggan') AS buyer_name,
		       COALESCE(u.phone, '') AS buyer_phone, COALESCE(u.email, '') AS buyer_email,
		       o.status, o.delivery_type, COALESCE(o.shipping_address, '') AS shipping_address,
		       o.subtotal, o.shipping_cost, o.total_amount,
		       COALESCE(o.payment_method, '') AS payment_method,
		       COALESCE(o.payment_ref, '') AS payment_ref,
		       COALESCE(o.notes, '') AS notes,
		       o.created_at, o.updated_at
		FROM orders o
		LEFT JOIN users u ON o.buyer_id = u.id
		%s
		ORDER BY o.created_at DESC
		LIMIT $%d OFFSET $%d
	`, whereSQL, argIdx, argIdx+1)

	queryArgs := append(args, limit, offset)

	rows, err := p.Query(ctx, query, queryArgs...)
	if err != nil {
		return nil, 0, fmt.Errorf("gagal query pesanan toko: %w", err)
	}
	defer rows.Close()

	var orders []entity.Order
	var orderIDs []uuid.UUID

	for rows.Next() {
		var o entity.Order
		var subtotal, shippingCost, totalAmount float64
		var statusStr, deliveryTypeStr string

		if err := rows.Scan(
			&o.ID,
			&o.OrderNumber,
			&o.BuyerID,
			&o.BuyerName,
			&o.BuyerPhone,
			&o.BuyerEmail,
			&statusStr,
			&deliveryTypeStr,
			&o.ShippingAddress,
			&subtotal,
			&shippingCost,
			&totalAmount,
			&o.PaymentMethod,
			&o.PaymentRef,
			&o.Notes,
			&o.CreatedAt,
			&o.UpdatedAt,
		); err != nil {
			return nil, 0, fmt.Errorf("gagal scan pesanan toko: %w", err)
		}

		o.Status = entity.OrderStatus(statusStr)
		o.DeliveryType = entity.DeliveryType(deliveryTypeStr)
		o.Subtotal = int64(subtotal)
		o.ShippingCost = int64(shippingCost)
		o.TotalAmount = int64(totalAmount)

		orders = append(orders, o)
		orderIDs = append(orderIDs, o.ID)
	}

	if err := rows.Err(); err != nil {
		return nil, 0, fmt.Errorf("error iterasi baris pesanan toko: %w", err)
	}

	if len(orderIDs) > 0 {
		itemMap, err := r.batchLoadOrderItems(ctx, orderIDs)
		if err == nil {
			for i := range orders {
				orders[i].Items = itemMap[orders[i].ID]
			}
		}
	}

	return orders, totalItems, nil
}

// UpdateStatus memperbarui status pesanan dan catatan operasional.
func (r *orderRepo) UpdateStatus(ctx context.Context, id uuid.UUID, status entity.OrderStatus, notes string) error {
	p, poolErr := r.pool()
	if poolErr != nil {
		return poolErr
	}

	query := `
		UPDATE orders
		SET status = $1,
		    notes = CASE WHEN $2 <> '' THEN $2 ELSE notes END,
		    updated_at = NOW()
		WHERE id = $3
	`
	tag, err := p.Exec(ctx, query, string(status), notes, id)
	if err != nil {
		return fmt.Errorf("gagal update status pesanan: %w", err)
	}
	if tag.RowsAffected() == 0 {
		return fmt.Errorf("pesanan ID %s tidak ditemukan untuk update status", id)
	}

	return nil
}

// UpdatePaymentInfo memperbarui metode dan referensi tagihan Duitku pada pesanan.
func (r *orderRepo) UpdatePaymentInfo(ctx context.Context, id uuid.UUID, paymentMethod, paymentRef string) error {
	p, poolErr := r.pool()
	if poolErr != nil {
		return poolErr
	}

	query := `
		UPDATE orders
		SET payment_method = $1,
		    payment_ref = $2,
		    updated_at = NOW()
		WHERE id = $3
	`
	tag, err := p.Exec(ctx, query, paymentMethod, paymentRef, id)
	if err != nil {
		return fmt.Errorf("gagal update info pembayaran pesanan: %w", err)
	}
	if tag.RowsAffected() == 0 {
		return fmt.Errorf("pesanan ID %s tidak ditemukan untuk update pembayaran", id)
	}

	return nil
}

// loadOrderItems memuat daftar item barang untuk satu pesanan.
func (r *orderRepo) loadOrderItems(ctx context.Context, orderID uuid.UUID) ([]entity.OrderItem, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT oi.id, oi.order_id, oi.product_id, COALESCE(p.name, 'Produk') AS product_name,
		       COALESCE(p.unit, 'pcs') AS product_unit, oi.quantity, oi.unit_price, oi.subtotal
		FROM order_items oi
		LEFT JOIN products p ON oi.product_id = p.id
		WHERE oi.order_id = $1
		ORDER BY oi.id ASC
	`
	rows, err := p.Query(ctx, query, orderID)
	if err != nil {
		return nil, fmt.Errorf("gagal query item pesanan: %w", err)
	}
	defer rows.Close()

	var items []entity.OrderItem
	for rows.Next() {
		var it entity.OrderItem
		var uPrice, subtotal float64
		if err := rows.Scan(
			&it.ID,
			&it.OrderID,
			&it.ProductID,
			&it.ProductName,
			&it.ProductUnit,
			&it.Quantity,
			&uPrice,
			&subtotal,
		); err != nil {
			return nil, fmt.Errorf("gagal scan baris item pesanan: %w", err)
		}
		it.UnitPrice = int64(uPrice)
		it.Subtotal = int64(subtotal)
		items = append(items, it)
	}

	return items, nil
}

// batchLoadOrderItems memuat item barang untuk banyak pesanan sekaligus guna menghindari masalah N+1 queries.
func (r *orderRepo) batchLoadOrderItems(ctx context.Context, orderIDs []uuid.UUID) (map[uuid.UUID][]entity.OrderItem, error) {
	p, poolErr := r.pool()
	if poolErr != nil {
		return nil, poolErr
	}

	query := `
		SELECT oi.id, oi.order_id, oi.product_id, COALESCE(p.name, 'Produk') AS product_name,
		       COALESCE(p.unit, 'pcs') AS product_unit, oi.quantity, oi.unit_price, oi.subtotal
		FROM order_items oi
		LEFT JOIN products p ON oi.product_id = p.id
		WHERE oi.order_id = ANY($1)
		ORDER BY oi.id ASC
	`
	rows, err := p.Query(ctx, query, orderIDs)
	if err != nil {
		return nil, fmt.Errorf("gagal batch load item pesanan: %w", err)
	}
	defer rows.Close()

	res := make(map[uuid.UUID][]entity.OrderItem)
	for rows.Next() {
		var it entity.OrderItem
		var uPrice, subtotal float64
		if err := rows.Scan(
			&it.ID,
			&it.OrderID,
			&it.ProductID,
			&it.ProductName,
			&it.ProductUnit,
			&it.Quantity,
			&uPrice,
			&subtotal,
		); err != nil {
			return nil, fmt.Errorf("gagal scan batch item pesanan: %w", err)
		}
		it.UnitPrice = int64(uPrice)
		it.Subtotal = int64(subtotal)
		res[it.OrderID] = append(res[it.OrderID], it)
	}

	return res, nil
}
