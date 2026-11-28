// Implementasi repository pelacakan presigned upload R2 menggunakan PostgreSQL v18 (TMG-134)
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/infrastructure/database"
)

type mediaRepo struct {
	db *database.PostgresDB
}

// NewMediaRepository membuat instance MediaRepository berbasis PostgreSQL.
func NewMediaRepository(db *database.PostgresDB) repository.MediaRepository {
	return &mediaRepo{db: db}
}

func (r *mediaRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

// CreatePending menyimpan rekam jejak URL presigned yang baru diterbitkan dalam status PENDING.
func (r *mediaRepo) CreatePending(ctx context.Context, upload *entity.MediaUpload) error {
	p, err := r.pool()
	if err != nil {
		return err
	}

	query := `
		INSERT INTO media_uploads (object_key, bucket, asset_type, visibility, content_type, size_bytes, status, uploaded_by)
		VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
		RETURNING id, created_at, updated_at
	`
	return p.QueryRow(ctx, query,
		upload.ObjectKey,
		upload.Bucket,
		upload.AssetType,
		upload.Visibility,
		upload.ContentType,
		upload.SizeBytes,
		entity.MediaStatusPending,
		upload.UploadedBy,
	).Scan(&upload.ID, &upload.CreatedAt, &upload.UpdatedAt)
}

// FindByObjectKey mencari metadata unggahan berdasarkan object_key relatif.
func (r *mediaRepo) FindByObjectKey(ctx context.Context, objectKey string) (*entity.MediaUpload, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}

	query := `
		SELECT id, object_key, bucket, asset_type, visibility, content_type, size_bytes, status, uploaded_by, created_at, updated_at
		FROM media_uploads
		WHERE object_key = $1
	`
	var m entity.MediaUpload
	scanErr := p.QueryRow(ctx, query, objectKey).Scan(
		&m.ID, &m.ObjectKey, &m.Bucket, &m.AssetType, &m.Visibility,
		&m.ContentType, &m.SizeBytes, &m.Status, &m.UploadedBy, &m.CreatedAt, &m.UpdatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByObjectKey media: %w", scanErr)
	}
	return &m, nil
}

// MarkAttached menandai media upload telah tertaut pada entitas database agar tidak dihapus oleh job orphan cleanup.
func (r *mediaRepo) MarkAttached(ctx context.Context, objectKey string) error {
	p, err := r.pool()
	if err != nil {
		return err
	}

	tag, execErr := p.Exec(ctx, `
		UPDATE media_uploads
		SET status = $1, updated_at = NOW()
		WHERE object_key = $2 AND status <> $3
	`, entity.MediaStatusAttached, objectKey, entity.MediaStatusDeleted)
	if execErr != nil {
		return fmt.Errorf("gagal menandai media ATTACHED: %w", execErr)
	}
	if tag.RowsAffected() == 0 {
		return fmt.Errorf("media dengan object_key %s tidak ditemukan atau sudah dihapus", objectKey)
	}
	return nil
}

// ListStalePending mengambil daftar upload berstatus PENDING yang berusia melebihi batas waktu retensi (mis. > 24 jam).
func (r *mediaRepo) ListStalePending(ctx context.Context, olderThan time.Time, limit int) ([]entity.MediaUpload, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	if limit <= 0 || limit > 200 {
		limit = 100
	}

	query := `
		SELECT id, object_key, bucket, asset_type, visibility, content_type, size_bytes, status, uploaded_by, created_at, updated_at
		FROM media_uploads
		WHERE status = $1 AND created_at < $2
		ORDER BY created_at ASC
		LIMIT $3
	`
	rows, qErr := p.Query(ctx, query, entity.MediaStatusPending, olderThan, limit)
	if qErr != nil {
		return nil, fmt.Errorf("gagal mengambil daftar media yatim PENDING: %w", qErr)
	}
	defer rows.Close()

	results := make([]entity.MediaUpload, 0)
	for rows.Next() {
		var m entity.MediaUpload
		if scanErr := rows.Scan(
			&m.ID, &m.ObjectKey, &m.Bucket, &m.AssetType, &m.Visibility,
			&m.ContentType, &m.SizeBytes, &m.Status, &m.UploadedBy, &m.CreatedAt, &m.UpdatedAt,
		); scanErr != nil {
			return nil, fmt.Errorf("gagal scan baris media yatim: %w", scanErr)
		}
		results = append(results, m)
	}
	if rowsErr := rows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("gagal iterasi media yatim: %w", rowsErr)
	}
	return results, nil
}

// MarkDeleted menandai catatan media upload telah dihapus dari R2.
func (r *mediaRepo) MarkDeleted(ctx context.Context, objectKey string) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	_, execErr := p.Exec(ctx, `
		UPDATE media_uploads
		SET status = $1, updated_at = NOW()
		WHERE object_key = $2
	`, entity.MediaStatusDeleted, objectKey)
	return execErr
}
