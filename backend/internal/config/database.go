// Konfigurasi koneksi database PostgreSQL
package config

import (
	"os"
	"strconv"
)

// DatabaseConfig menyimpan parameter koneksi PostgreSQL.
type DatabaseConfig struct {
	URL             string
	MaxConns        int
	MinConns        int
	MaxConnLifetime int // dalam menit
	MaxConnIdleTime int // dalam menit
}

func loadDatabaseConfig() DatabaseConfig {
	url := os.Getenv("DATABASE_URL")
	if url == "" {
		url = "postgres://tomugo:password@localhost:5432/tomugo_db?sslmode=disable"
	}

	maxConns, _ := strconv.Atoi(os.Getenv("DB_MAX_CONNS"))
	minConns, _ := strconv.Atoi(os.Getenv("DB_MIN_CONNS"))
	maxConnLifetime, _ := strconv.Atoi(os.Getenv("DB_MAX_CONN_LIFETIME_MINUTES"))
	maxConnIdleTime, _ := strconv.Atoi(os.Getenv("DB_MAX_CONN_IDLE_TIME_MINUTES"))

	return DatabaseConfig{
		URL:             url,
		MaxConns:        maxConns,
		MinConns:        minConns,
		MaxConnLifetime: maxConnLifetime,
		MaxConnIdleTime: maxConnIdleTime,
	}
}
