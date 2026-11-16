// Inisialisasi koneksi pool database PostgreSQL v18 menggunakan driver pgx/v5 (github.com/jackc/pgx/v5/pgxpool)
package database

import (
	"context"
	_ "embed"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

//go:embed seeds/seed_users.sql
var seedUsersSQL string

//go:embed seeds/seed_products.sql
var seedProductsSQL string

// PostgresDB membungkus pgxpool.Pool untuk koneksi terpusat.
type PostgresDB struct {
	Pool *pgxpool.Pool
}

// NewPostgresDB menginisialisasi connection pool PostgreSQL v18 menggunakan konfigurasi.
func NewPostgresDB(ctx context.Context, cfg *config.DatabaseConfig) (*PostgresDB, error) {
	poolConfig, err := pgxpool.ParseConfig(cfg.URL)
	if err != nil {
		return nil, fmt.Errorf("gagal mem-parsing DATABASE_URL: %w", err)
	}

	if cfg.MaxConns > 0 {
		poolConfig.MaxConns = int32(cfg.MaxConns)
	} else {
		poolConfig.MaxConns = 25
	}

	if cfg.MinConns > 0 {
		poolConfig.MinConns = int32(cfg.MinConns)
	} else {
		poolConfig.MinConns = 5
	}

	if cfg.MaxConnLifetime > 0 {
		poolConfig.MaxConnLifetime = time.Duration(cfg.MaxConnLifetime) * time.Minute
	} else {
		poolConfig.MaxConnLifetime = 30 * time.Minute
	}

	if cfg.MaxConnIdleTime > 0 {
		poolConfig.MaxConnIdleTime = time.Duration(cfg.MaxConnIdleTime) * time.Minute
	} else {
		poolConfig.MaxConnIdleTime = 5 * time.Minute
	}

	// Inisialisasi pool PostgreSQL dengan mekanisme retry (resiliensi startup container)
	var pool *pgxpool.Pool
	const maxRetries = 5
	const retryDelay = 2 * time.Second

	for attempt := 1; attempt <= maxRetries; attempt++ {
		pingCtx, cancel := context.WithTimeout(ctx, 5*time.Second)
		pool, err = pgxpool.NewWithConfig(pingCtx, poolConfig)
		if err == nil {
			if pingErr := pool.Ping(pingCtx); pingErr == nil {
				cancel()
				break
			} else {
				pool.Close()
				err = pingErr
			}
		}
		cancel()

		if attempt < maxRetries {
			logger.Warn("menunggu koneksi PostgreSQL siap...", "attempt", attempt, "max", maxRetries, "err", err)
			select {
			case <-ctx.Done():
				return nil, ctx.Err()
			case <-time.After(retryDelay):
			}
		}
	}

	if err != nil {
		return nil, fmt.Errorf("koneksi PostgreSQL gagal setelah %d percobaan: %w", maxRetries, err)
	}

	logger.Info("koneksi PostgreSQL v18 berhasil diinisialisasi",
		"max_conns", poolConfig.MaxConns,
		"min_conns", poolConfig.MinConns,
	)

	// Pastikan enum user_role di PostgreSQL menyertakan 'pemilik', 'kasir', 'pembeli'
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pemilik'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pembeli'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'kasir'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'buyer'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'owner'")
	_, _ = pool.Exec(ctx, "ALTER TABLE users ALTER COLUMN role SET DEFAULT 'pembeli'::user_role")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE role::text = 'owner'")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pembeli'::user_role WHERE role::text = 'buyer'")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE email = 'mfajarninforutm@gmail.com'")

	// Pastikan akun kasir zakariamujur6@gmail.com terdaftar resmi di database sebagai kasir aktif
	_, _ = pool.Exec(ctx, `
		INSERT INTO users (id, google_id, email, name, phone, role, is_active, created_at, updated_at)
		VALUES (
			'44444444-4444-4444-4444-444444444444',
			'google-dev-kasir-zakaria',
			'zakariamujur6@gmail.com',
			'Zakaria Mujur Prasetyo',
			'081311112222',
			'kasir'::user_role,
			TRUE,
			NOW(),
			NOW()
		)
		ON CONFLICT (email) DO UPDATE
		SET
			role = 'kasir'::user_role,
			is_active = TRUE,
			name = 'Zakaria Mujur Prasetyo'
	`)

	// Pastikan kolom category ada di tabel products (TMG-45 / TMG-45)
	_, _ = pool.Exec(ctx, "ALTER TABLE products ADD COLUMN IF NOT EXISTS category VARCHAR(100) NOT NULL DEFAULT 'Sembako'")
	_, _ = pool.Exec(ctx, "CREATE INDEX IF NOT EXISTS idx_products_category ON products (category)")

	// Pastikan enum payment_method dan transaction_status ada (TMG-38, TMG-39)
	_, _ = pool.Exec(ctx, "DO $$ BEGIN CREATE TYPE payment_method AS ENUM ('cash', 'online', 'qris', 'transfer'); EXCEPTION WHEN duplicate_object THEN null; END $$;")
	_, _ = pool.Exec(ctx, "DO $$ BEGIN CREATE TYPE transaction_status AS ENUM ('pending', 'completed', 'cancelled'); EXCEPTION WHEN duplicate_object THEN null; END $$;")

	// 1. Pastikan tabel users terisi pengguna default jika belum ada
	if seedUsersSQL != "" {
		_, errSeedUsers := pool.Exec(ctx, seedUsersSQL)
		if errSeedUsers != nil {
			logger.Warn("eksekusi seed_users.sql", "err", errSeedUsers)
		}
	}

	// 2. Otomatis seed 120 produk riil toko jika tabel produk masih kosong / kurang dari 5 item
	var prodCount int64
	if err := pool.QueryRow(ctx, "SELECT COUNT(*) FROM products").Scan(&prodCount); err == nil && prodCount < 5 {
		if seedProductsSQL != "" {
			_, errSeed := pool.Exec(ctx, seedProductsSQL)
			if errSeed == nil {
				logger.Info("berhasil melakukan auto-seeding produk toko", "count", 120)
			} else {
				logger.Warn("gagal auto-seeding produk toko", "err", errSeed)
			}
		}
	}

	// 3. Pastikan gambar produk mengarah ke Cloudflare R2 publik resmi
	_, _ = pool.Exec(ctx, "UPDATE products SET image_url = REPLACE(image_url, 'https://r2-tomugo.zenx.my.id/', 'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/') WHERE image_url LIKE 'https://r2-tomugo.zenx.my.id/%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET image_url = REPLACE(image_url, 'assets/images/products/', 'https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/products/') WHERE image_url LIKE 'assets/images/products/%'")

	// 4. Sinkronkan kategori produk dari deskripsi
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Minuman & Susu' WHERE description ILIKE '%Minuman & Susu%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Kebersihan' WHERE description ILIKE '%Kebersihan%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Makanan & Camilan' WHERE description ILIKE '%Makanan & Camilan%'")
	_, _ = pool.Exec(ctx, "UPDATE products SET category = 'Sembako' WHERE description ILIKE '%Sembako%'")

	return &PostgresDB{Pool: pool}, nil
}

// Close menutup semua koneksi di pool.
func (db *PostgresDB) Close() {
	if db.Pool != nil {
		db.Pool.Close()
		logger.Info("koneksi pool PostgreSQL telah ditutup")
	}
}

// Ping mengecek apakah koneksi database masih hidup.
func (db *PostgresDB) Ping(ctx context.Context) error {
	if db.Pool == nil {
		return fmt.Errorf("database pool belum diinisialisasi")
	}
	return db.Pool.Ping(ctx)
}
