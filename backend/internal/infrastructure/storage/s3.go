// Package storage mengelola upload dan manipulasi berkas ke Cloudflare R2 (S3-compatible) [TMG-23, TMG-45]
package storage

import (
	"context"
	"fmt"
	"io"
	"strings"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	awsConfig "github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/credentials"
	"github.com/aws/aws-sdk-go-v2/service/s3"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/pkg/logger"
)

// StorageService mendefinisikan interface penyimpanan file berbasis S3/R2 beserta presigned URL (TMG-134).
type StorageService interface {
	Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error)
	Delete(ctx context.Context, key string) error
	DeleteFromBucket(ctx context.Context, bucket, key string) error
	GetURL(key string) string
	PublicBaseURL() string
	ResolveBucket(visibility string) string
	PresignPutURL(ctx context.Context, bucket, key, contentType string, ttl time.Duration) (string, error)
	PresignGetURL(ctx context.Context, bucket, key string, ttl time.Duration) (string, error)
}

type r2Storage struct {
	cfg           *config.R2Config
	s3Client      *s3.Client
	presignClient *s3.PresignClient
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
			s.presignClient = s3.NewPresignClient(s.s3Client)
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
	return s.DeleteFromBucket(ctx, s.ResolveBucket("public"), key)
}

func (s *r2Storage) DeleteFromBucket(ctx context.Context, bucket, key string) error {
	if bucket == "" {
		bucket = s.ResolveBucket("public")
	}
	if s.s3Client != nil && bucket != "" {
		_, err := s.s3Client.DeleteObject(ctx, &s3.DeleteObjectInput{
			Bucket: aws.String(bucket),
			Key:    aws.String(key),
		})
		if err != nil {
			logger.Error("gagal menghapus berkas dari Cloudflare R2", "bucket", bucket, "key", key, "error", err)
			return err
		}
	}
	logger.Info("berkas dihapus dari R2", "bucket", bucket, "key", key)
	return nil
}

func (s *r2Storage) GetURL(key string) string {
	cleanKey := strings.TrimLeft(strings.TrimSpace(key), "/")
	if cleanKey == "" {
		return ""
	}
	base := s.PublicBaseURL()
	if base != "" {
		return fmt.Sprintf("%s/%s", base, cleanKey)
	}
	return cleanKey
}

func (s *r2Storage) PublicBaseURL() string {
	if s.cfg == nil {
		return ""
	}
	return strings.TrimRight(strings.TrimSpace(s.cfg.PublicURL), "/")
}

func (s *r2Storage) ResolveBucket(visibility string) string {
	if s.cfg == nil {
		return "public-assets"
	}
	if strings.EqualFold(strings.TrimSpace(visibility), "private") {
		if strings.TrimSpace(s.cfg.PrivateBucketName) != "" {
			return strings.TrimSpace(s.cfg.PrivateBucketName)
		}
		if strings.TrimSpace(s.cfg.BucketName) != "" {
			return strings.TrimSpace(s.cfg.BucketName)
		}
		return "private-docs"
	}
	if strings.TrimSpace(s.cfg.BucketName) != "" {
		return strings.TrimSpace(s.cfg.BucketName)
	}
	return "public-assets"
}

// PresignPutURL menerbitkan Presigned PUT URL S3v4 berumur pendek (default 10 menit) untuk upload biner langsung ke R2.
func (s *r2Storage) PresignPutURL(ctx context.Context, bucket, key, contentType string, ttl time.Duration) (string, error) {
	if bucket == "" {
		bucket = s.ResolveBucket("public")
	}
	if ttl <= 0 {
		ttl = 10 * time.Minute
	}
	if s.presignClient != nil {
		req, err := s.presignClient.PresignPutObject(ctx, &s3.PutObjectInput{
			Bucket:      aws.String(bucket),
			Key:         aws.String(key),
			ContentType: aws.String(contentType),
		}, s3.WithPresignExpires(ttl))
		if err != nil {
			return "", fmt.Errorf("gagal menerbitkan presigned PUT URL R2: %w", err)
		}
		return req.URL, nil
	}
	return fmt.Sprintf("%s/%s/%s?X-Amz-Expires=%d", strings.TrimRight(s.GetURL(""), "/"), bucket, strings.TrimLeft(key, "/"), int(ttl.Seconds())), nil
}

// PresignGetURL menerbitkan Presigned GET URL S3v4 berumur pendek (default 5 menit) untuk dokumen privat.
func (s *r2Storage) PresignGetURL(ctx context.Context, bucket, key string, ttl time.Duration) (string, error) {
	if bucket == "" {
		bucket = s.ResolveBucket("private")
	}
	if ttl <= 0 {
		ttl = 5 * time.Minute
	}
	if s.presignClient != nil {
		req, err := s.presignClient.PresignGetObject(ctx, &s3.GetObjectInput{
			Bucket: aws.String(bucket),
			Key:    aws.String(key),
		}, s3.WithPresignExpires(ttl))
		if err != nil {
			return "", fmt.Errorf("gagal menerbitkan presigned GET URL R2: %w", err)
		}
		return req.URL, nil
	}
	return fmt.Sprintf("%s/%s/%s?X-Amz-Expires=%d", strings.TrimRight(s.GetURL(""), "/"), bucket, strings.TrimLeft(key, "/"), int(ttl.Seconds())), nil
}
