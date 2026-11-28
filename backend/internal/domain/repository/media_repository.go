// Kontrak repository pelacakan media upload R2 dan orphan cleanup (TMG-134)
package repository

import (
	"context"
	"time"

	"tomugo/backend/internal/domain/entity"
)

// MediaRepository mendefinisikan operasi persistensi status presigned upload di PostgreSQL.
type MediaRepository interface {
	CreatePending(ctx context.Context, upload *entity.MediaUpload) error
	FindByObjectKey(ctx context.Context, objectKey string) (*entity.MediaUpload, error)
	MarkAttached(ctx context.Context, objectKey string) error
	ListStalePending(ctx context.Context, olderThan time.Time, limit int) ([]entity.MediaUpload, error)
	MarkDeleted(ctx context.Context, objectKey string) error
}
