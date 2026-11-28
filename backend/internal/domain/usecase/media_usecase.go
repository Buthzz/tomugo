// Kontrak use case presigned upload/download Cloudflare R2 & pembersihan file yatim (TMG-134)
package usecase

import (
	"context"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
)

// MediaUsecase mendefinisikan orkestrasi presigned upload, download privat, attach, dan orphan cleanup R2.
type MediaUsecase interface {
	PresignUpload(ctx context.Context, uploaderID uuid.UUID, req request.PresignUploadRequest) (*response.PresignUploadResponse, error)
	PresignDownload(ctx context.Context, requesterID uuid.UUID, requesterRole entity.UserRole, objectKey string) (*response.PresignDownloadResponse, error)
	AttachUpload(ctx context.Context, objectKey string) (*response.AttachMediaResponse, error)
	CleanupOrphans(ctx context.Context, maxAge time.Duration) (*response.CleanupOrphansResponse, error)
}
