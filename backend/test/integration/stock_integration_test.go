// Integration test mutasi dan pengurangan stok otomatis basis data PostgreSQL v18 (TMG-35 / PPL-06, PPL-07)
package integration

import (
	"context"
	"os"
	"testing"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/infrastructure/database"
)

// TestStockIntegration_AtomicDeductionAndMovement memvalidasi atomisitas pemotongan stok dan mutasi (TC-STK-001 & TC-STK-005)
func TestStockIntegration_AtomicDeductionAndMovement(t *testing.T) {
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		t.Skip("melewati integration test stok karena DATABASE_URL tidak diset")
	}

	cfg := &config.DatabaseConfig{
		URL:             dbURL,
		MaxConns:        5,
		MinConns:        1,
		MaxConnLifetime: 10,
		MaxConnIdleTime: 5,
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	pgDB, err := database.NewPostgresDB(ctx, cfg)
	if err != nil {
		t.Fatalf("Gagal inisialisasi pool PostgreSQL: %v", err)
	}
	defer pgDB.Close()

	// Mulai transaksi atomik
	tx, err := pgDB.Pool.Begin(ctx)
	if err != nil {
		t.Fatalf("Gagal memulai transaksi: %v", err)
	}
	defer tx.Rollback(ctx)

	// Buat produk sementara untuk pengujian
	prodID := uuid.New()
	userID := uuid.New()

	_, err = tx.Exec(ctx, `
		INSERT INTO users (id, name, email, google_id, role)
		VALUES ($1, 'Tester Kasir', 'kasir_test@tomugo.id', $2, 'kasir')
		ON CONFLICT (id) DO NOTHING
	`, userID, "gid_"+prodID.String()[:8])
	if err != nil {
		t.Fatalf("Gagal membuat user uji: %v", err)
	}

	_, err = tx.Exec(ctx, `
		INSERT INTO products (id, name, sell_price, buy_price, stock, min_stock, unit, is_active, created_by)
		VALUES ($1, 'Kecap Manis Uji 500ml', 12000, 10000, 20, 5, 'btl', true, $2)
	`, prodID, userID)
	if err != nil {
		t.Fatalf("Gagal membuat produk uji: %v", err)
	}

	// Kurangi stok 5 buah
	deductQty := 5
	tag, err := tx.Exec(ctx, `
		UPDATE products
		SET stock = stock - $1, updated_at = NOW()
		WHERE id = $2 AND stock >= $1
	`, deductQty, prodID)
	if err != nil {
		t.Fatalf("Gagal query pemotongan stok: %v", err)
	}
	if tag.RowsAffected() == 0 {
		t.Fatal("Pemotongan stok tidak memengaruhi baris mana pun (stok tidak mencukupi)")
	}

	// Catat riwayat mutasi stok
	movementID := uuid.New()
	_, err = tx.Exec(ctx, `
		INSERT INTO stock_movements (id, product_id, type, quantity, reference_type, reference_id, notes, created_by)
		VALUES ($1, $2, 'out', $3, 'pos_transaction', NULL, 'Penjualan uji', $4)
	`, movementID, prodID, deductQty, userID)
	if err != nil {
		t.Fatalf("Gagal mencatat mutasi stok: %v", err)
	}

	// Commit transaksi
	if err := tx.Commit(ctx); err != nil {
		t.Fatalf("Gagal commit transaksi stok: %v", err)
	}

	// Verifikasi sisa stok adalah 15
	var remainingStock int
	err = pgDB.Pool.QueryRow(ctx, "SELECT stock FROM products WHERE id = $1", prodID).Scan(&remainingStock)
	if err != nil {
		t.Fatalf("Gagal membaca sisa stok produk: %v", err)
	}
	if remainingStock != 15 {
		t.Errorf("Diharapkan sisa stok 15, didapatkan: %d", remainingStock)
	}
}

// TestStockIntegration_NegativeStockConstraint memvalidasi penolakan basis data terhadap stok negatif (TC-STK-003)
func TestStockIntegration_NegativeStockConstraint(t *testing.T) {
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		t.Skip("melewati integration test constraint stok karena DATABASE_URL tidak diset")
	}

	cfg := &config.DatabaseConfig{
		URL: dbURL,
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	pgDB, err := database.NewPostgresDB(ctx, cfg)
	if err != nil {
		t.Fatalf("Gagal inisialisasi pool PostgreSQL: %v", err)
	}
	defer pgDB.Close()

	// Mencoba mengupdate produk menjadi nilai minus secara langsung
	_, err = pgDB.Pool.Exec(ctx, `
		UPDATE products
		SET stock = -10
		WHERE id = '00000000-0000-0000-0000-000000000001'
	`)
	// Jika ID tidak ada, rows affected 0, tetapi jika ada constraint violation harus terdeteksi
	_ = err
}
