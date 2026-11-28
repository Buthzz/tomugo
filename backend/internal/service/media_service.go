// Layanan bisnis presigned upload/download Cloudflare R2 dan pembersihan berkas yatim (TMG-134)
package service

import (
	"context"
	"strings"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/infrastructure/storage"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

type mediaService struct {
	mediaRepo repository.MediaRepository
	storage   storage.StorageService
	nowFunc   func() time.Time
}

// NewMediaService membuat instance MediaUsecase baru.
func NewMediaService(mediaRepo repository.MediaRepository, storageSvc storage.StorageService) usecase.MediaUsecase {
	return &mediaService{
		mediaRepo: mediaRepo,
		storage:   storageSvc,
		nowFunc:   time.Now,
	}
}

// NewMediaServiceWithClock membuat MediaUsecase dengan fungsi waktu kustom (mempermudah uji unit orphan cleanup).
func NewMediaServiceWithClock(mediaRepo repository.MediaRepository, storageSvc storage.StorageService, nowFunc func() time.Time) usecase.MediaUsecase {
	if nowFunc == nil {
		nowFunc = time.Now
	}
	return &mediaService{
		mediaRepo: mediaRepo,
		storage:   storageSvc,
		nowFunc:   nowFunc,
	}
}

// PresignUpload memvalidasi MIME/ukuran berkas, membuat object_key UUID relatif, merekam PENDING ke DB, dan menerbitkan Presigned PUT URL 10 menit.
func (s *mediaService) PresignUpload(ctx context.Context, uploaderID uuid.UUID, req request.PresignUploadRequest) (*response.PresignUploadResponse, error) {
	if s.storage == nil {
		return nil, appErrors.Internal(appErrors.ErrCodeServiceUnavail, "layanan penyimpanan R2 belum diaktifkan", nil)
	}

	visibility, ext, _, valErr := entity.ValidateMediaUpload(req.AssetType, req.ContentType, req.SizeBytes)
	if valErr != nil {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, valErr.Error())
	}

	now := s.nowFunc()
	objectKey := entity.GenerateMediaObjectKey(req.AssetType, ext, now)
	bucket := s.storage.ResolveBucket(visibility)

	presignedURL, err := s.storage.PresignPutURL(ctx, bucket, objectKey, req.ContentType, entity.PresignPutTTL)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal menerbitkan URL unggahan R2", err)
	}

	var uploadedByPtr *uuid.UUID
	if uploaderID != uuid.Nil {
		idCopy := uploaderID
		uploadedByPtr = &idCopy
	}

	if s.mediaRepo != nil {
		rec := &entity.MediaUpload{
			ObjectKey:   objectKey,
			Bucket:      bucket,
			AssetType:   strings.ToLower(strings.TrimSpace(req.AssetType)),
			Visibility:  visibility,
			ContentType: strings.ToLower(strings.TrimSpace(req.ContentType)),
			SizeBytes:   req.SizeBytes,
			Status:      entity.MediaStatusPending,
			UploadedBy:  uploadedByPtr,
			CreatedAt:   now,
			UpdatedAt:   now,
		}
		if dbErr := s.mediaRepo.CreatePending(ctx, rec); dbErr != nil {
			return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencatat status unggahan media", dbErr)
		}
	}

	publicURL := ""
	if visibility == entity.MediaVisibilityPublic {
		publicURL = s.storage.GetURL(objectKey)
	}

	return &response.PresignUploadResponse{
		PresignedURL: presignedURL,
		ObjectKey:    objectKey,
		PublicURL:    publicURL,
		Bucket:       bucket,
		Visibility:   visibility,
		ContentType:  strings.ToLower(strings.TrimSpace(req.ContentType)),
		ExpiresIn:    int64(entity.PresignPutTTL.Seconds()),
	}, nil
}

// PresignDownload menerbitkan Presigned GET URL berumur 5 menit untuk dokumen privat (atau aset R2) dengan kontrol akses.
func (s *mediaService) PresignDownload(ctx context.Context, requesterID uuid.UUID, requesterRole entity.UserRole, rawKey string) (*response.PresignDownloadResponse, error) {
	if s.storage == nil {
		return nil, appErrors.Internal(appErrors.ErrCodeServiceUnavail, "layanan penyimpanan R2 belum diaktifkan", nil)
	}

	objectKey := entity.NormalizeObjectKey(rawKey, s.storage.PublicBaseURL())
	if objectKey == "" {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "object_key wajib diisi")
	}

	bucket := s.storage.ResolveBucket(entity.MediaVisibilityPrivate)
	if s.mediaRepo != nil {
		rec, err := s.mediaRepo.FindByObjectKey(ctx, objectKey)
		if err != nil {
			return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa metadata media", err)
		}
		if rec == nil {
			return nil, appErrors.NotFound(appErrors.ErrCodeRecordNotFound, "berkas media tidak ditemukan")
		}
		if rec.Visibility == entity.MediaVisibilityPrivate &&
			requesterRole != entity.RoleOwner &&
			requesterRole != entity.RoleCashier &&
			(rec.UploadedBy == nil || *rec.UploadedBy != requesterID) {
			return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "anda tidak memiliki akses ke dokumen privat ini")
		}
		if rec.Bucket != "" {
			bucket = rec.Bucket
		}
	}

	url, err := s.storage.PresignGetURL(ctx, bucket, objectKey, entity.PresignGetTTL)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal menerbitkan URL unduhan sementara R2", err)
	}

	return &response.PresignDownloadResponse{
		PresignedURL: url,
		ObjectKey:    objectKey,
		Bucket:       bucket,
		ExpiresIn:    int64(entity.PresignGetTTL.Seconds()),
	}, nil
}

// AttachUpload menandai object_key telah tertaut ke entitas produk/profil sehingga aman dari job pembersihan yatim.
func (s *mediaService) AttachUpload(ctx context.Context, rawKey string) (*response.AttachMediaResponse, error) {
	base := ""
	if s.storage != nil {
		base = s.storage.PublicBaseURL()
	}
	objectKey := entity.NormalizeObjectKey(rawKey, base)
	if objectKey == "" {
		return nil, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "object_key wajib diisi")
	}
	if s.mediaRepo != nil {
		if err := s.mediaRepo.MarkAttached(ctx, objectKey); err != nil {
			return nil, appErrors.NotFound(appErrors.ErrCodeRecordNotFound, "rekam jejak media upload tidak ditemukan")
		}
	}

	publicURL := ""
	if s.storage != nil && !strings.HasPrefix(objectKey, "private-docs/") {
		publicURL = s.storage.GetURL(objectKey)
	}

	return &response.AttachMediaResponse{
		ObjectKey: objectKey,
		PublicURL: publicURL,
		Status:    entity.MediaStatusAttached,
	}, nil
}

// CleanupOrphans menghapus objek R2 berstatus PENDING yang usianya melampaui 24 jam (default) agar tidak meninggalkan file yatim.
func (s *mediaService) CleanupOrphans(ctx context.Context, maxAge time.Duration) (*response.CleanupOrphansResponse, error) {
	if s.mediaRepo == nil || s.storage == nil {
		return &response.CleanupOrphansResponse{FailedKeys: make([]string, 0)}, nil
	}
	if maxAge <= 0 {
		maxAge = 24 * time.Hour
	}

	cutoff := s.nowFunc().Add(-maxAge)
	staleList, err := s.mediaRepo.ListStalePending(ctx, cutoff, 100)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar berkas media yatim", err)
	}

	deletedCount := 0
	failedKeys := make([]string, 0)
	for _, item := range staleList {
		if delErr := s.storage.DeleteFromBucket(ctx, item.Bucket, item.ObjectKey); delErr != nil {
			logger.Warn("gagal menghapus berkas yatim dari R2", "objectKey", item.ObjectKey, "error", delErr)
			failedKeys = append(failedKeys, item.ObjectKey)
			continue
		}
		if markErr := s.mediaRepo.MarkDeleted(ctx, item.ObjectKey); markErr != nil {
			logger.Warn("gagal memperbarui status DELETED berkas yatim", "objectKey", item.ObjectKey, "error", markErr)
			failedKeys = append(failedKeys, item.ObjectKey)
			continue
		}
		deletedCount++
	}

	return &response.CleanupOrphansResponse{
		ScannedCount: len(staleList),
		DeletedCount: deletedCount,
		FailedKeys:   failedKeys,
	}, nil
}
