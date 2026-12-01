// Worker latar belakang pembersihan berkas yatim Cloudflare R2 dan utilitas auto-attach media (TMG-134)
package service

import (
	"context"
	"strings"
	"time"

	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/pkg/logger"
)

const defaultOrphanCleanupInterval = time.Hour

// attachTrackedMedia menandai object_key media R2 sebagai ATTACHED secara best-effort saat entitas disimpan.
func attachTrackedMedia(ctx context.Context, mediaRepo repository.MediaRepository, cdnBaseURL, rawPathOrURL string) {
	if mediaRepo == nil || strings.TrimSpace(rawPathOrURL) == "" {
		return
	}
	objectKey := entity.NormalizeObjectKey(rawPathOrURL, cdnBaseURL)
	if objectKey == "" {
		return
	}
	if err := mediaRepo.MarkAttached(ctx, objectKey); err != nil {
		// Aset statis atau URL eksternal tidak tercatat pada tabel media_uploads sehingga aman diabaikan.
		logger.Debug("auto-attach media dilewati karena object_key belum terlacak di media_uploads", "objectKey", objectKey)
	}
}

// StartOrphanCleanupWorker menjalankan prosedur pembersihan berkas R2 berstatus PENDING (>24 jam) secara berkala.
func StartOrphanCleanupWorker(
	ctx context.Context,
	interval time.Duration,
	mediaUC usecase.MediaUsecase,
	isReady func() bool,
) {
	if mediaUC == nil {
		return
	}
	if interval <= 0 {
		interval = defaultOrphanCleanupInterval
	}

	go func() {
		ticker := time.NewTicker(interval)
		defer ticker.Stop()

		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				if isReady != nil && !isReady() {
					continue
				}
				runCtx, cancel := context.WithTimeout(ctx, 30*time.Second)
				res, err := mediaUC.CleanupOrphans(runCtx, 24*time.Hour)
				cancel()
				if err != nil {
					logger.Warn("background job orphan cleanup R2 gagal dijalankan", "error", err)
					continue
				}
				if res != nil && (res.ScannedCount > 0 || res.DeletedCount > 0) {
					logger.Info("background job orphan cleanup R2 selesai",
						"scanned", res.ScannedCount,
						"deleted", res.DeletedCount,
						"failed", len(res.FailedKeys),
					)
				}
			}
		}
	}()
}
