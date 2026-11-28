// Handler HTTP endpoint presigned upload, download privat, attach, dan orphan cleanup Cloudflare R2 (TMG-134)
package v1

import (
	"errors"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/handler/http/middleware"
	appErrors "tomugo/backend/internal/pkg/errors"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// MediaHandler mengelola endpoint direct presigned upload ke Cloudflare R2.
type MediaHandler struct {
	mediaUsecase usecase.MediaUsecase
}

// NewMediaHandler membuat instance MediaHandler baru.
func NewMediaHandler(mediaUsecase usecase.MediaUsecase) *MediaHandler {
	return &MediaHandler{mediaUsecase: mediaUsecase}
}

func extractAuthContext(c *gin.Context) (uuid.UUID, entity.UserRole) {
	var uid uuid.UUID
	if val, ok := c.Get(middleware.ContextKeyUserID); ok {
		if id, okCast := val.(uuid.UUID); okCast {
			uid = id
		}
	}
	var role entity.UserRole
	if val, ok := c.Get(middleware.ContextKeyUserRole); ok {
		if r, okCast := val.(entity.UserRole); okCast {
			role = r
		}
	}
	return uid, role
}

func handleMediaError(c *gin.Context, err error, fallbackMsg string) {
	var appErr *appErrors.AppError
	if errors.As(err, &appErr) {
		pkgResponse.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
		return
	}
	pkgResponse.InternalServerError(c, fallbackMsg)
}

// PresignUpload menangani POST /api/v1/media/presign-upload (Presigned PUT URL 10 menit).
func (h *MediaHandler) PresignUpload(c *gin.Context) {
	var req request.PresignUploadRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "payload permintaan presigned upload tidak valid", nil)
		return
	}

	userID, _ := extractAuthContext(c)
	res, err := h.mediaUsecase.PresignUpload(c.Request.Context(), userID, req)
	if err != nil {
		handleMediaError(c, err, "gagal menerbitkan URL unggahan media R2")
		return
	}

	pkgResponse.Success(c, http.StatusCreated, "presigned upload URL berhasil diterbitkan", res)
}

// PresignDownload menangani GET /api/v1/media/presign-download?object_key=... (Presigned GET 5 menit).
func (h *MediaHandler) PresignDownload(c *gin.Context) {
	objectKey := c.Query("object_key")
	userID, role := extractAuthContext(c)
	res, err := h.mediaUsecase.PresignDownload(c.Request.Context(), userID, role, objectKey)
	if err != nil {
		handleMediaError(c, err, "gagal menerbitkan URL unduhan privat R2")
		return
	}

	pkgResponse.OK(c, "presigned download URL berhasil diterbitkan", res)
}

// AttachUpload menangani POST /api/v1/media/attach untuk menandai media telah ditautkan ke entitas database.
func (h *MediaHandler) AttachUpload(c *gin.Context) {
	var req request.AttachMediaRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		pkgResponse.BadRequest(c, "object_key wajib disertakan", nil)
		return
	}

	res, err := h.mediaUsecase.AttachUpload(c.Request.Context(), req.ObjectKey)
	if err != nil {
		handleMediaError(c, err, "gagal menautkan status media upload")
		return
	}

	pkgResponse.OK(c, "status media upload diperbarui menjadi ATTACHED", res)
}

// CleanupOrphans menangani POST /api/v1/media/cleanup-orphans (Khusus Owner - hapus berkas PENDING >24 jam).
func (h *MediaHandler) CleanupOrphans(c *gin.Context) {
	var req request.CleanupOrphansRequest
	_ = c.ShouldBindJSON(&req)

	maxAge := 24 * time.Hour
	if req.MaxAgeHours > 0 {
		maxAge = time.Duration(req.MaxAgeHours) * time.Hour
	}

	res, err := h.mediaUsecase.CleanupOrphans(c.Request.Context(), maxAge)
	if err != nil {
		handleMediaError(c, err, "gagal membersihkan berkas yatim di Cloudflare R2")
		return
	}

	pkgResponse.OK(c, "pembersihan berkas yatim R2 selesai", res)
}
