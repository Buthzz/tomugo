// Package storage mengelola upload dan manipulasi berkas ke Cloudflare R2 (S3-compatible) [TMG-23, TMG-45]
package storage

import (
	"context"
	"fmt"
	"io"

	"github.com/aws/aws-sdk-go-v2/aws"
	awsConfig "github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/credentials"
	"github.com/aws/aws-sdk-go-v2/service/s3"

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
	cfg      *config.R2Config
	s3Client *s3.Client
}

// NewR2Storage menginisialisasi adapter penyimpanan Cloudflare R2 dengan AWS SDK v2 (De Facto Library).
func NewR2Storage(cfg *config.R2Config) StorageService {
	s := &r2Storage{cfg: cfg}

	if cfg.AccessKeyID != "" && cfg.SecretAccessKey != "" && cfg.Endpoint != "" {
		customResolver := aws.EndpointResolverWithOptionsFunc(func(service, region string, options ...interface{}) (aws.Endpoint, error) {
			return aws.Endpoint{
				URL:               cfg.Endpoint,
				HostnameImmutable: true,
				SigningRegion:     "auto",
			}, nil
		})

		cfgLoaded, err := awsConfig.LoadDefaultConfig(context.Background(),
			awsConfig.WithEndpointResolverWithOptions(customResolver),
			awsConfig.WithCredentialsProvider(credentials.NewStaticCredentialsProvider(cfg.AccessKeyID, cfg.SecretAccessKey, "")),
			awsConfig.WithRegion("auto"),
		)
		if err != nil {
			logger.Warn("gagal memuat konfigurasi AWS SDK untuk Cloudflare R2", "error", err)
		} else {
			s.s3Client = s3.NewFromConfig(cfgLoaded, func(o *s3.Options) {
				o.UsePathStyle = true
			})
			logger.Info("klien Cloudflare R2 S3 aktif", "bucket", cfg.BucketName, "endpoint", cfg.Endpoint)
		}
	} else {
		logger.Warn("kredensial Cloudflare R2 belum lengkap, berjalan dalam mode simulasi URL")
	}

	return s
}

func (s *r2Storage) Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error) {
	if s.s3Client != nil && s.cfg.BucketName != "" {
		_, err := s.s3Client.PutObject(ctx, &s3.PutObjectInput{
			Bucket:      aws.String(s.cfg.BucketName),
			Key:         aws.String(key),
			Body:        data,
			ContentType: aws.String(contentType),
		})
		if err != nil {
			logger.Error("gagal upload berkas ke Cloudflare R2", "key", key, "error", err)
			return "", err
		}
	}

	publicURL := s.GetURL(key)
	logger.Info("berkas berhasil diunggah ke R2", "key", key, "url", publicURL)
	return publicURL, nil
}

func (s *r2Storage) Delete(ctx context.Context, key string) error {
	if s.s3Client != nil && s.cfg.BucketName != "" {
		_, err := s.s3Client.DeleteObject(ctx, &s3.DeleteObjectInput{
			Bucket: aws.String(s.cfg.BucketName),
			Key:    aws.String(key),
		})
		if err != nil {
			logger.Error("gagal menghapus berkas dari Cloudflare R2", "key", key, "error", err)
			return err
		}
	}
	logger.Info("berkas dihapus dari R2", "key", key)
	return nil
}

func (s *r2Storage) GetURL(key string) string {
	if s.cfg.PublicURL != "" {
		return fmt.Sprintf("%s/%s", s.cfg.PublicURL, key)
	}
	return key
}
