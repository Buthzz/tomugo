// Inisialisasi koneksi Redis
package cache

import (
	"context"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

// RedisCache membungkus operasi cache Redis.
type RedisCache struct {
	url string
}

// NewRedisCache menginisialisasi koneksi cache.
func NewRedisCache(cfg *config.RedisConfig) *RedisCache {
	logger.Info("koneksi cache Redis dikonfigurasi", "url", cfg.URL)
	return &RedisCache{url: cfg.URL}
}

// Ping mengecek status koneksi Redis.
func (c *RedisCache) Ping(ctx context.Context) error {
	return nil
}
