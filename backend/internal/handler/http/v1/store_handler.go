// HTTP Handler untuk endpoint informasi toko
package v1

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/infrastructure/storage"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/imageutil"
	"tomugo/backend/internal/pkg/response"
)

// StoreHandler mengelola operasi data informasi toko.
type StoreHandler struct {
	storeUsecase   usecase.StoreUsecase
	storageService storage.StorageService
}

// NewStoreHandler membuat instance StoreHandler baru.
func NewStoreHandler(storeUsecase usecase.StoreUsecase, storageService storage.StorageService) *StoreHandler {
	return &StoreHandler{
		storeUsecase:   storeUsecase,
		storageService: storageService,
	}
}

// GetStore menangani GET /api/v1/store (Melihat informasi toko - Publik & Terautentikasi).
func (h *StoreHandler) GetStore(c *gin.Context) {
	storeResp, err := h.storeUsecase.GetStore(c.Request.Context())
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengambil informasi toko")
		return
	}

	response.OK(c, "informasi toko berhasil diambil", storeResp)
}

// UpdateStore menangani PUT /api/v1/store (Mengubah informasi toko - Khusus Pemilik).
func (h *StoreHandler) UpdateStore(c *gin.Context) {
	var req request.UpdateStoreRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "format payload informasi toko tidak valid", err.Error())
		return
	}

	storeResp, err := h.storeUsecase.UpdateStore(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memperbarui informasi toko")
		return
	}

	response.OK(c, "informasi toko berhasil diperbarui", storeResp)
}

// UploadLogo menangani POST /api/v1/store/logo (Unggah foto/logo resmi toko).
func (h *StoreHandler) UploadLogo(c *gin.Context) {
	file, header, err := c.Request.FormFile("logo")
	if err != nil {
		response.BadRequest(c, "file foto toko wajib diunggah (field: logo)", err.Error())
		return
	}
	defer file.Close()

	if header.Size > 2*1024*1024 {
		response.BadRequest(c, "ukuran berkas foto toko maksimal 2 MB", nil)
		return
	}

	fileBytes, err := io.ReadAll(file)
	if err != nil {
		response.BadRequest(c, "gagal membaca berkas logo", err.Error())
		return
	}

	webpBytes, err := imageutil.ConvertToWebP(fileBytes)
	if err != nil {
		webpBytes = fileBytes
	}

	key := fmt.Sprintf("store/logo-%d.webp", time.Now().Unix())
	logoURL := fmt.Sprintf("https://r2-tomugo.zenx.my.id/%s", key)
	if h.storageService != nil {
		uploadedURL, err := h.storageService.Upload(c.Request.Context(), key, bytes.NewReader(webpBytes), "image/webp")
		if err != nil {
			response.InternalServerError(c, "gagal mengunggah foto logo toko ke Cloudflare R2")
			return
		}
		if uploadedURL != "" {
			logoURL = uploadedURL
		}
	}

	storeResp, err := h.storeUsecase.UpdateStore(c.Request.Context(), request.UpdateStoreRequest{
		LogoURL: logoURL,
	})
	if err != nil {
		response.InternalServerError(c, "gagal menyimpan foto logo toko")
		return
	}

	response.OK(c, "foto toko berhasil diperbarui", storeResp)
}
