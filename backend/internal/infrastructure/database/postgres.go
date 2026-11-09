// Inisialisasi koneksi pool database PostgreSQL v18 menggunakan driver pgx/v5 (github.com/jackc/pgx/v5/pgxpool)
package database

import (
	"context"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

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

	// Gunakan timeout untuk ping koneksi awal
	pingCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
	defer cancel()

	pool, err := pgxpool.NewWithConfig(pingCtx, poolConfig)
	if err != nil {
		return nil, fmt.Errorf("gagal membuat connection pool PostgreSQL: %w", err)
	}

	if err := pool.Ping(pingCtx); err != nil {
		pool.Close()
		return nil, fmt.Errorf("koneksi PostgreSQL berhasil dibuat tapi ping gagal: %w", err)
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
	_, _ = pool.Exec(ctx, "UPDATE users SET role = 'pemilik'::user_role WHERE email IN ('mfajarninforutm@gmail.com', 'zakariamujur6@gmail.com')")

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
