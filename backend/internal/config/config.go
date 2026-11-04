// Konfigurasi utama aplikasi dari environment variable
package config

import (
	"os"
	"strconv"
)

// Config adalah konfigurasi induk seluruh layanan Tomugo.
type Config struct {
	App         AppConfig
	Server      ServerConfig
	Database    DatabaseConfig
	JWT         JWTConfig
	GoogleOAuth GoogleOAuthConfig
	R2          R2Config
	Redis       RedisConfig
}

// AppConfig menyimpan informasi dasar aplikasi.
type AppConfig struct {
	Env  string
	Name string
}

// JWTConfig menyimpan konfigurasi otorisasi token JWT.
type JWTConfig struct {
	Secret              string
	AccessExpiryMinutes int
	RefreshExpiryDays   int
}

// GoogleOAuthConfig menyimpan konfigurasi verifikasi Google OAuth.
type GoogleOAuthConfig struct {
	ClientID string
}

// R2Config menyimpan kredensial Cloudflare R2 S3-compatible storage.
type R2Config struct {
	AccountID       string
	AccessKeyID     string
	SecretAccessKey string
	BucketName      string
	Endpoint        string
	PublicURL       string
}

// RedisConfig menyimpan parameter koneksi Redis.
type RedisConfig struct {
	URL string
}

// Load membaca seluruh environment variable dan menyusun struct Config.
func Load() *Config {
	env := os.Getenv("APP_ENV")
	if env == "" {
		env = "development"
	}

	name := os.Getenv("APP_NAME")
	if name == "" {
		name = "Tomugo API"
	}

	jwtSecret := os.Getenv("JWT_SECRET")
	if jwtSecret == "" {
		jwtSecret = "tomugo-dev-secret-key-min-32-chars-long"
	}

	accessExpiry, _ := strconv.Atoi(os.Getenv("JWT_ACCESS_EXPIRES_MINUTES"))
	if accessExpiry <= 0 {
		accessExpiry = 60 // 1 jam default
	}

	refreshExpiry, _ := strconv.Atoi(os.Getenv("JWT_REFRESH_EXPIRES_DAYS"))
	if refreshExpiry <= 0 {
		refreshExpiry = 30 // 30 hari default
	}

	redisURL := os.Getenv("REDIS_URL")
	if redisURL == "" {
		redisURL = "redis://localhost:6379"
	}

	return &Config{
		App: AppConfig{
			Env:  env,
			Name: name,
		},
		Server:   loadServerConfig(),
		Database: loadDatabaseConfig(),
		JWT: JWTConfig{
			Secret:              jwtSecret,
			AccessExpiryMinutes: accessExpiry,
			RefreshExpiryDays:   refreshExpiry,
		},
		GoogleOAuth: GoogleOAuthConfig{
			ClientID: os.Getenv("GOOGLE_CLIENT_ID"),
		},
		R2: R2Config{
			AccountID:       os.Getenv("R2_ACCOUNT_ID"),
			AccessKeyID:     os.Getenv("R2_ACCESS_KEY_ID"),
			SecretAccessKey: os.Getenv("R2_SECRET_ACCESS_KEY"),
			BucketName:      os.Getenv("R2_BUCKET_NAME"),
			Endpoint:        os.Getenv("R2_ENDPOINT"),
			PublicURL:       os.Getenv("R2_PUBLIC_URL"),
		},
		Redis: RedisConfig{
			URL: redisURL,
		},
	}
}
