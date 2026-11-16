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

//go:embed seeds/seed_products.sql
var seedProductsSQL string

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

// runMigrations menjalankan penyesuaian skema dan seeding secara aman.
func (db *PostgresDB) runMigrations(ctx context.Context, pool *pgxpool.Pool) {
	// Pastikan enum user_role di PostgreSQL menyertakan 'pemilik', 'kasir', 'pembeli'
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pemilik'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'pembeli'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'kasir'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'buyer'")
	_, _ = pool.Exec(ctx, "ALTER TYPE user_role ADD VALUE IF NOT EXISTS 'owner'")
	_, _ = pool.Exec(ctx, "ALTER TABLE users ALTER COLUMN role SET DEFAULT 'pembeli'::user_role")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE role::text = 'owner'")
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pembeli'::user_role WHERE role::text = 'buyer'")

	// Sinkronisasi peran pemilik dari variabel lingkungan OWNER_EMAILS (.env)
	ownerEmails := os.Getenv("OWNER_EMAILS")
	if ownerEmails != "" {
		for _, e := range strings.Split(ownerEmails, ",") {
			cleaned := strings.ToLower(strings.TrimSpace(e))
			if cleaned != "" {
				_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE LOWER(email) = $1", cleaned)
			}
		}
	}

	// Pastikan kolom category ada di tabel products (TMG-45)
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
