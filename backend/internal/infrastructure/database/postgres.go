// Inisialisasi koneksi pool database PostgreSQL v18 menggunakan driver pgx/v5 (github.com/jackc/pgx/v5/pgxpool)
package database

import (
	"context"
	_ "embed"
	"fmt"
	"os"
	"strings"
	"sync"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

//go:embed seeds/seed_users.sql
var seedUsersSQL string

//go:embed seeds/seed_store.sql
var seedStoreSQL string

//go:embed seeds/seed_products.sql
var seedProductsSQL string

//go:embed seeds/seed_pos_ecommerce.sql
var seedPosEcommerceSQL string

//go:embed migrations/000010_add_shipping_and_biteship_columns.up.sql
var migration010SQL string

//go:embed migrations/000011_add_cost_price_snapshot.up.sql
var migration011SQL string

//go:embed migrations/000012_add_media_uploads_and_product_image_path.up.sql
var migration012SQL string

// PostgresDB membungkus pgxpool.Pool untuk koneksi terpusat dan resiliensi pemulihan otomatis.
type PostgresDB struct {
	Pool *pgxpool.Pool
	cfg  *config.DatabaseConfig
	mu   sync.RWMutex
}

// NewPostgresDB menginisialisasi connection pool PostgreSQL v18 menggunakan konfigurasi.
// Jika koneksi awal belum berhasil (misal Postgres container masih booting),
// instance PostgresDB tetap dikembalikan agar aplikasi dapat hidup dan memulihkan koneksi secara self-healing.
func NewPostgresDB(ctx context.Context, cfg *config.DatabaseConfig) (*PostgresDB, error) {
	db := &PostgresDB{cfg: cfg}
	err := db.connect(ctx)
	if err != nil {
		return db, err
	}
	return db, nil
}

// connect melakukan percobaan koneksi ke PostgreSQL dengan dukungan fallback hostname.
func (db *PostgresDB) connect(ctx context.Context) error {
	db.mu.Lock()
	defer db.mu.Unlock()

	if db.cfg == nil || db.cfg.URL == "" {
		return fmt.Errorf("DATABASE_URL kosong atau tidak terkonfigurasi")
	}

	urlsToTry := []string{db.cfg.URL}

	// Dukungan fallback hostname: jika URL menggunakan localhost tetapi gagal (misal backend di dalam Docker),
	// coba juga hostname 'postgres'. Sebaliknya jika 'postgres' (misal dev lokal di host OS), coba 'localhost'.
	if strings.Contains(db.cfg.URL, "@localhost:") || strings.Contains(db.cfg.URL, "@127.0.0.1:") {
		alt := strings.Replace(db.cfg.URL, "@localhost:", "@postgres:", 1)
		alt = strings.Replace(alt, "@127.0.0.1:", "@postgres:", 1)
		urlsToTry = append(urlsToTry, alt)
	} else if strings.Contains(db.cfg.URL, "@postgres:") {
		alt := strings.Replace(db.cfg.URL, "@postgres:", "@localhost:", 1)
		urlsToTry = append(urlsToTry, alt)
	}

	var pool *pgxpool.Pool
	var lastErr error

	const maxRetries = 3
	const retryDelay = 1 * time.Second

	for _, tryURL := range urlsToTry {
		poolConfig, err := pgxpool.ParseConfig(tryURL)
		if err != nil {
			lastErr = err
			continue
		}

		if db.cfg.MaxConns > 0 {
			poolConfig.MaxConns = int32(db.cfg.MaxConns)
		} else {
			poolConfig.MaxConns = 25
		}

		if db.cfg.MinConns > 0 {
			poolConfig.MinConns = int32(db.cfg.MinConns)
		} else {
			poolConfig.MinConns = 5
		}

		if db.cfg.MaxConnLifetime > 0 {
			poolConfig.MaxConnLifetime = time.Duration(db.cfg.MaxConnLifetime) * time.Minute
		} else {
			poolConfig.MaxConnLifetime = 30 * time.Minute
		}

		if db.cfg.MaxConnIdleTime > 0 {
			poolConfig.MaxConnIdleTime = time.Duration(db.cfg.MaxConnIdleTime) * time.Minute
		} else {
			poolConfig.MaxConnIdleTime = 5 * time.Minute
		}

		for attempt := 1; attempt <= maxRetries; attempt++ {
			pingCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
			p, err := pgxpool.NewWithConfig(pingCtx, poolConfig)
			if err == nil {
				if pingErr := p.Ping(pingCtx); pingErr == nil {
					cancel()
					pool = p
					break
				} else {
					p.Close()
					lastErr = pingErr
				}
			} else {
				lastErr = err
			}
			cancel()

			if attempt < maxRetries {
				select {
				case <-ctx.Done():
					return ctx.Err()
				case <-time.After(retryDelay):
				}
			}
		}

		if pool != nil {
			break
		}
	}

	if pool == nil {
		return fmt.Errorf("koneksi PostgreSQL gagal: %w", lastErr)
	}

	if db.Pool != nil {
		db.Pool.Close()
	}
	db.Pool = pool

	logger.Info("koneksi PostgreSQL v18 berhasil diinisialisasi",
		"max_conns", db.cfg.MaxConns,
		"min_conns", db.cfg.MinConns,
	)

	// Pastikan enum dan tabel termigrasi secara otomatis
	db.runMigrations(ctx, pool)

	return nil
}

// ensureTables membuat skema DDL seluruh tabel secara terpusat (POS & Ecommerce).
func (db *PostgresDB) ensureTables(ctx context.Context, pool *pgxpool.Pool) {
	ddl := `
	CREATE EXTENSION IF NOT EXISTS "pgcrypto";

	DO $$ BEGIN
		CREATE TYPE user_role AS ENUM ('pemilik', 'kasir', 'pembeli', 'owner', 'buyer');
	EXCEPTION WHEN duplicate_object THEN null;
	END $$;

	DO $$ BEGIN
		CREATE TYPE payment_method AS ENUM ('cash', 'online', 'qris', 'transfer');
	EXCEPTION WHEN duplicate_object THEN null;
	END $$;

	DO $$ BEGIN
		CREATE TYPE transaction_status AS ENUM ('pending', 'completed', 'cancelled');
	EXCEPTION WHEN duplicate_object THEN null;
	END $$;

	DO $$ BEGIN
		CREATE TYPE order_status AS ENUM ('pending_payment', 'paid', 'processing', 'shipped', 'delivered', 'cancelled');
	EXCEPTION WHEN duplicate_object THEN null;
	END $$;

	DO $$ BEGIN
		CREATE TYPE delivery_type AS ENUM ('pickup', 'store_delivery', 'courier');
	EXCEPTION WHEN duplicate_object THEN null;
	END $$;

	CREATE TABLE IF NOT EXISTS users (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		google_id VARCHAR(255) UNIQUE,
		email VARCHAR(255) NOT NULL UNIQUE,
		name VARCHAR(255) NOT NULL,
		avatar_url TEXT,
		phone VARCHAR(50),
		role user_role NOT NULL DEFAULT 'pembeli',
		is_active BOOLEAN NOT NULL DEFAULT true,
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
		updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS sessions (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
		refresh_token TEXT NOT NULL UNIQUE,
		user_agent TEXT,
		ip_address VARCHAR(50),
		is_revoked BOOLEAN NOT NULL DEFAULT false,
		expires_at TIMESTAMPTZ NOT NULL,
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS products (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		name VARCHAR(255) NOT NULL,
		description TEXT,
		image_url TEXT,
		category VARCHAR(100) NOT NULL DEFAULT 'Sembako',
		sell_price NUMERIC(15,2) NOT NULL CHECK (sell_price >= 0),
		buy_price NUMERIC(15,2) NOT NULL CHECK (buy_price >= 0),
		stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
		min_stock INTEGER NOT NULL DEFAULT 0 CHECK (min_stock >= 0),
		unit VARCHAR(50) NOT NULL DEFAULT 'pcs',
		is_active BOOLEAN NOT NULL DEFAULT true,
		created_by UUID NOT NULL REFERENCES users(id),
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
		updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS stock_movements (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		product_id UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
		type VARCHAR(50) NOT NULL,
		quantity INTEGER NOT NULL CHECK (quantity > 0),
		reference_type VARCHAR(50),
		reference_id UUID,
		notes TEXT,
		created_by UUID NOT NULL REFERENCES users(id),
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS transactions (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		code VARCHAR(50) NOT NULL UNIQUE,
		cashier_id UUID NOT NULL REFERENCES users(id),
		total_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
		paid_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
		change_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
		payment_method payment_method NOT NULL DEFAULT 'cash',
		status transaction_status NOT NULL DEFAULT 'completed',
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
		updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS transaction_items (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		transaction_id UUID NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
		product_id UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
		quantity INTEGER NOT NULL CHECK (quantity > 0),
		unit_price NUMERIC(15, 2) NOT NULL DEFAULT 0,
		subtotal NUMERIC(15, 2) NOT NULL DEFAULT 0
	);

	CREATE TABLE IF NOT EXISTS orders (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		order_number VARCHAR(50) NOT NULL UNIQUE,
		buyer_id UUID NOT NULL REFERENCES users(id),
		status order_status NOT NULL DEFAULT 'pending_payment',
		delivery_type delivery_type NOT NULL DEFAULT 'pickup',
		shipping_address TEXT,
		subtotal NUMERIC(15, 2) NOT NULL DEFAULT 0,
		shipping_cost NUMERIC(15, 2) NOT NULL DEFAULT 0,
		total_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
		payment_method VARCHAR(50),
		payment_ref VARCHAR(255),
		notes TEXT,
		created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
		updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);

	CREATE TABLE IF NOT EXISTS order_items (
		id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
		order_id UUID NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
		product_id UUID NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
		quantity INTEGER NOT NULL CHECK (quantity > 0),
		unit_price NUMERIC(15, 2) NOT NULL DEFAULT 0,
		subtotal NUMERIC(15, 2) NOT NULL DEFAULT 0
	);

	CREATE TABLE IF NOT EXISTS store_settings (
		id VARCHAR(50) PRIMARY KEY DEFAULT 'default',
		name VARCHAR(255) NOT NULL,
		address TEXT NOT NULL,
		phone VARCHAR(50) NOT NULL,
		operating_hours VARCHAR(100) NOT NULL,
		description TEXT NOT NULL,
		logo_url TEXT,
		updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
	);
	`
	_, err := pool.Exec(ctx, ddl)
	if err != nil {
		logger.Warn("eksekusi ensureTables DDL", "err", err)
	}
}

// runMigrations menjalankan penyesuaian skema dan seeding secara aman.
func (db *PostgresDB) runMigrations(ctx context.Context, pool *pgxpool.Pool) {
	// 1. Pastikan tabel terpusat DDL ada
	db.ensureTables(ctx, pool)

	// Pastikan enum user_role di PostgreSQL menyertakan 'pemilik', 'kasir', 'pembeli'
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pemilik'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pembeli'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'kasir'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'buyer'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'owner'")
	_, _ = pool.Exec(ctx, "ALTER TABLE users ALTER COLUMN role SET DEFAULT 'pembeli'::user_role")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE role::text = 'owner'")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pembeli'::user_role WHERE role::text = 'buyer'")

	// Sinkronisasi peran pemilik dan kasir resmi dari variabel lingkungan serta daftar tetap sistem
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE LOWER(email) LIKE '%mfajarninforutm%'")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'kasir'::user_role WHERE (LOWER(email) LIKE '%zakaria%' OR LOWER(email) = 'michaell.deverell@gmail.com') AND role <> 'pemilik'::user_role")
	_, _ = pool.Exec(ctx, `
		INSERT INTO users (id, google_id, email, name, avatar_url, role, is_active)
		VALUES (gen_random_uuid(), 'cashier-pending-michaell.deverell@gmail.com', 'michaell.deverell@gmail.com', 'Michaell Deverell', '', 'kasir'::user_role, true)
		ON CONFLICT (email) DO NOTHING
	`)

	ownerEmails := os.Getenv("OWNER_EMAILS")
	if ownerEmails != "" {
		for _, e := range strings.Split(ownerEmails, ",") {
			cleaned := strings.ToLower(strings.TrimSpace(e))
			if cleaned != "" {
				_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE LOWER(email) = $1", cleaned)
			}
		}
	}

	cashierEmails := os.Getenv("CASHIER_EMAILS")
	if cashierEmails != "" {
		for _, e := range strings.Split(cashierEmails, ",") {
			cleaned := strings.ToLower(strings.TrimSpace(e))
			if cleaned != "" {
				_, _ = pool.Exec(ctx, "UPDATE users SET role = 'kasir'::user_role WHERE LOWER(email) = $1 AND role <> 'pemilik'::user_role", cleaned)
			}
		}
	}

	// Pastikan kolom category ada di tabel products (TMG-45)
	_, _ = pool.Exec(ctx, "ALTER TABLE products ADD COLUMN IF NOT EXISTS category VARCHAR(100) NOT NULL DEFAULT 'Sembako'")
	_, _ = pool.Exec(ctx, "CREATE INDEX IF NOT EXISTS idx_products_category ON products (category)")

	// Pastikan enum payment_method dan transaction_status ada (TMG-38, TMG-39)
	_, _ = pool.Exec(ctx, "DO $$ BEGIN CREATE TYPE payment_method AS ENUM ('cash', 'online', 'qris', 'transfer'); EXCEPTION WHEN duplicate_object THEN null; END $$;")
	_, _ = pool.Exec(ctx, "DO $$ BEGIN CREATE TYPE transaction_status AS ENUM ('pending', 'completed', 'cancelled'); EXCEPTION WHEN duplicate_object THEN null; END $$;")

	// Pastikan fungsi trigger updated_at tersedia sebelum migrasi media_uploads (000012)
	_, _ = pool.Exec(ctx, `
		CREATE OR REPLACE FUNCTION trigger_set_timestamp()
		RETURNS TRIGGER AS $$
		BEGIN
			NEW.updated_at = NOW();
			RETURN NEW;
		END;
		$$ LANGUAGE plpgsql;
	`)

	// Pastikan migrasi Sprint 4 (000010 Biteship/Resi, 000011 HPP Snapshot, 000012 R2 Media) selalu tereksekusi idempoten
	for _, mig := range []struct {
		name string
		sql  string
	}{
		{name: "000010_add_shipping_and_biteship_columns", sql: migration010SQL},
		{name: "000011_add_cost_price_snapshot", sql: migration011SQL},
		{name: "000012_add_media_uploads_and_product_image_path", sql: migration012SQL},
	} {
		if strings.TrimSpace(mig.sql) == "" {
			continue
		}
		if _, errMig := pool.Exec(ctx, mig.sql); errMig != nil {
			logger.Warn("eksekusi migrasi otomatis gagal", "migration", mig.name, "err", errMig)
		}
	}

	// 2. Seed pengaturan toko TOMUGO (Toko Muttoyah Go)
	if seedStoreSQL != "" {
		_, errSeedStore := pool.Exec(ctx, seedStoreSQL)
		if errSeedStore != nil {
			logger.Warn("eksekusi seed_store.sql", "err", errSeedStore)
		}
	}

	// 3. Pastikan tabel users terisi pengguna default jika belum ada
	if seedUsersSQL != "" {
		_, errSeedUsers := pool.Exec(ctx, seedUsersSQL)
		if errSeedUsers != nil {
			logger.Warn("eksekusi seed_users.sql", "err", errSeedUsers)
		}
	}

	// 4. Otomatis seed 125 produk riil toko jika tabel produk masih kosong / kurang dari 5 item
	var prodCount int64
	if err := pool.QueryRow(ctx, "SELECT COUNT(*) FROM products").Scan(&prodCount); err == nil && prodCount < 5 {
		if seedProductsSQL != "" {
			_, errSeed := pool.Exec(ctx, seedProductsSQL)
			if errSeed == nil {
				logger.Info("berhasil melakukan auto-seeding produk toko", "count", 125)
			} else {
				logger.Warn("gagal auto-seeding produk toko", "err", errSeed)
			}
		}
	}

	// 5. Seed transaksi POS & pesanan Ecommerce jika kosong
	if seedPosEcommerceSQL != "" {
		var txCount int64
		if err := pool.QueryRow(ctx, "SELECT COUNT(*) FROM transactions").Scan(&txCount); err == nil && txCount == 0 {
			_, errSeedPos := pool.Exec(ctx, seedPosEcommerceSQL)
			if errSeedPos == nil {
				logger.Info("berhasil melakukan auto-seeding POS & Ecommerce transaksi")
			} else {
				logger.Warn("gagal auto-seeding POS & Ecommerce", "err", errSeedPos)
			}
		}
	}

	// 6. Pastikan gambar produk mengarah ke domain resmi Cloudflare R2: https://r2-tomugo.zenx.my.id/
	_, _ = pool.Exec(ctx, "UPDATE products SET image_url = REPLACE(image_url, 'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/', 'https://r2-tomugo.zenx.my.id/') WHERE image_url LIKE 'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET image_url = REPLACE(image_url, 'https://r2-storage.zenx.my.id/', 'https://r2-tomugo.zenx.my.id/') WHERE image_url LIKE 'https://r2-storage.zenx.my.id/%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET image_url = REPLACE(image_url, 'assets/images/products/', 'https://r2-tomugo.zenx.my.id/products/') WHERE image_url LIKE 'assets/images/products/%'")

	// 7. Sinkronkan kategori produk dari deskripsi
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Minuman & Susu' WHERE description ILIKE '%Minuman & Susu%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Kebersihan' WHERE description ILIKE '%Kebersihan%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Makanan & Camilan' WHERE description ILIKE '%Makanan & Camilan%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Sembako' WHERE description ILIKE '%Sembako%'")
}

// Close menutup semua koneksi di pool.
func (db *PostgresDB) Close() {
	db.mu.Lock()
	defer db.mu.Unlock()
	if db.Pool != nil {
		db.Pool.Close()
		db.Pool = nil
		logger.Info("koneksi pool PostgreSQL telah ditutup")
	}
}

// GetPool mengembalikan active connection pool secara thread-safe.
func (db *PostgresDB) GetPool() *pgxpool.Pool {
	if db == nil {
		return nil
	}
	db.mu.RLock()
	defer db.mu.RUnlock()
	return db.Pool
}

// Ping mengecek apakah koneksi database masih hidup.
// Jika pool belum terhubung atau ping gagal, metode ini akan mencoba memulihkan koneksi secara otomatis (Reconnect).
func (db *PostgresDB) Ping(ctx context.Context) error {
	db.mu.RLock()
	pool := db.Pool
	db.mu.RUnlock()

	if pool != nil {
		pingCtx, cancel := context.WithTimeout(ctx, 3*time.Second)
		defer cancel()
		if err := pool.Ping(pingCtx); err == nil {
			return nil
		}
	}

	// Mencoba memulihkan koneksi secara mandiri jika belum terhubung
	return db.Reconnect(ctx)
}

// Reconnect mencoba menghubungkan kembali koneksi PostgreSQL secara mandiri.
func (db *PostgresDB) Reconnect(ctx context.Context) error {
	return db.connect(ctx)
}
