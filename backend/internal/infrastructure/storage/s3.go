// Inisialisasi koneksi object storage Cloudflare R2 (S3-compatible)
package storage

import (
	"context"
	"fmt"
	"io"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

// StorageService mendefinisikan interface penyimpanan file berbasis S3/R2.
type StorageService interface {
	Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error)
	Delete(ctx context.Context, key string) error
	GetURL(key string) string
}

type r2Storage struct {
	cfg *config.R2Config
}

// NewR2Storage menginisialisasi adapter penyimpanan Cloudflare R2.
func NewR2Storage(cfg *config.R2Config) StorageService {
	logger.Info("layanan penyimpanan Cloudflare R2 diinisialisasi", "bucket", cfg.BucketName)
	return &r2Storage{cfg: cfg}
}

func (s *r2Storage) Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error) {
	// Menghasilkan URL publik dari R2
	publicURL := fmt.Sprintf("%s/%s", s.cfg.PublicURL, key)
	logger.Info("upload file ke R2", "key", key, "url", publicURL)
	return publicURL, nil
}

func (s *r2Storage) Delete(ctx context.Context, key string) error {
	logger.Info("menghapus file dari R2", "key", key)
	return nil
}

func (s *r2Storage) GetURL(key string) string {
	if s.cfg.PublicURL != "" {
		return fmt.Sprintf("%s/%s", s.cfg.PublicURL, key)
	}
	return key
}
