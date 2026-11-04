// Integration test koneksi pool dan operasi transaksi basis data terpusat PostgreSQL v18 (TMG-14 / PPL-01)
package integration

import (
	"context"
	"os"
	"testing"
	"time"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/infrastructure/database"
)

// TestDatabaseIntegration_ConnectionPool memvalidasi inisialisasi pool koneksi PostgreSQL (TC-DB-001)
func TestDatabaseIntegration_ConnectionPool(t *testing.T) {
	dbURL := os.Getenv("DATABASE_URL")
	if dbURL == "" {
		t.Skip("melewati integration test basis data karena DATABASE_URL tidak diset")
	}

	cfg := &config.DatabaseConfig{
		URL:             dbURL,
		MaxConns:        10,
		MinConns:        2,
		MaxConnLifetime: 15,
		MaxConnIdleTime: 5,
	}

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()

	pgDB, err := database.NewPostgresDB(ctx, cfg)
	if err != nil {
		t.Fatalf("Gagal inisialisasi connection pool PostgreSQL: %v", err)
	}
	defer pgDB.Close()

	if err := pgDB.Ping(ctx); err != nil {
		t.Fatalf("Ping ke database PostgreSQL gagal: %v", err)
	}
}

// TestDatabaseIntegration_InvalidURLHandling memvalidasi penanganan koneksi galat URL tidak valid
func TestDatabaseIntegration_InvalidURLHandling(t *testing.T) {
	cfg := &config.DatabaseConfig{
		URL: "invalid-url://unknown-format",
	}

	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	_, err := database.NewPostgresDB(ctx, cfg)
	if err == nil {
		t.Fatal("Diharapkan error saat mem-parsing URL koneksi basis data yang salah")
	}
}
