// Handler endpoint pengguna
package v1

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/handler/http/middleware"
	"tomugo/backend/internal/infrastructure/storage"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/imageutil"
	"tomugo/backend/internal/pkg/response"
)

// UserHandler menangani endpoint profil pengguna.
type UserHandler struct {
	userUsecase    usecase.UserUsecase
	storageService storage.StorageService
}

// NewUserHandler membuat instance UserHandler baru.
func NewUserHandler(userUsecase usecase.UserUsecase, storageService storage.StorageService) *UserHandler {
	return &UserHandler{
		userUsecase:    userUsecase,
		storageService: storageService,
	}
}

// GetProfile menangani GET /api/v1/users/me.
func (h *UserHandler) GetProfile(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		response.Unauthorized(c, "sesi tidak sah")
		return
	}

	userResp, err := h.userUsecase.GetProfile(c.Request.Context(), userID)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengambil data profil")
		return
	}

	response.OK(c, "berhasil mengambil data profil", userResp)
}

// UpdateProfile menangani PATCH /api/v1/users/me.
func (h *UserHandler) UpdateProfile(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		response.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.UpdateProfileRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "format payload tidak valid", err.Error())
		return
	}

	userResp, err := h.userUsecase.UpdateProfile(c.Request.Context(), userID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memperbarui profil")
		return
	}

	response.OK(c, "profil berhasil diperbarui", userResp)
}

// UploadAvatar menangani POST /api/v1/users/me/avatar (Unggah foto profil pengguna).
func (h *UserHandler) UploadAvatar(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		response.Unauthorized(c, "sesi tidak sah")
		return
	}

	file, header, err := c.Request.FormFile("avatar")
	if err != nil {
		response.BadRequest(c, "file foto profil wajib diunggah (field: avatar)", err.Error())
		return
	}
	defer file.Close()

	if header.Size > 2*1024*1024 {
		response.BadRequest(c, "ukuran berkas foto profil maksimal 2 MB", nil)
		return
	}

	fileBytes, err := io.ReadAll(file)
	if err != nil {
		response.BadRequest(c, "gagal membaca berkas gambar", err.Error())
		return
	}

	webpBytes, err := imageutil.ConvertToWebP(fileBytes)
	if err != nil {
		webpBytes = fileBytes
	}

	key := fmt.Sprintf("avatars/%s-%d.webp", userID.String(), time.Now().Unix())
	imageURL := fmt.Sprintf("https://r2-tomugo.zenx.my.id/%s", key)
	if h.storageService != nil {
		uploadedURL, err := h.storageService.Upload(c.Request.Context(), key, bytes.NewReader(webpBytes), "image/webp")
		if err != nil {
			response.InternalServerError(c, "gagal mengunggah foto profil ke Cloudflare R2")
			return
		}
		if uploadedURL != "" {
			imageURL = uploadedURL
		}
	}

	userResp, err := h.userUsecase.UpdateProfile(c.Request.Context(), userID, request.UpdateProfileRequest{
		AvatarURL: imageURL,
	})
	if err != nil {
		response.InternalServerError(c, "gagal menyimpan foto profil pengguna")
		return
	}

	response.OK(c, "foto profil berhasil diperbarui", userResp)
}

// ListCashiers menangani GET /api/v1/cashiers.
func (h *UserHandler) ListCashiers(c *gin.Context) {
	cashiers, err := h.userUsecase.ListCashiers(c.Request.Context())
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengambil daftar kasir")
		return
	}

	response.OK(c, "daftar kasir berhasil diambil", cashiers)
}

// CreateCashier menangani POST /api/v1/cashiers.
func (h *UserHandler) CreateCashier(c *gin.Context) {
	var req request.CreateCashierRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload pembuatan kasir tidak valid", err.Error())
		return
	}

	cashierResp, err := h.userUsecase.CreateCashier(c.Request.Context(), req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal membuat akun kasir")
		return
	}

	response.Created(c, "akun kasir berhasil dibuat", cashierResp)
}

// UpdateCashier menangani PUT /api/v1/cashiers/:id.
func (h *UserHandler) UpdateCashier(c *gin.Context) {
	idStr := c.Param("id")
	cashierID, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id kasir tidak valid", err.Error())
		return
	}

	var req request.UpdateCashierRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload pembaruan kasir tidak valid", err.Error())
		return
	}

	cashierResp, err := h.userUsecase.UpdateCashier(c.Request.Context(), cashierID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memperbarui data kasir")
		return
	}

	response.OK(c, "data kasir berhasil diperbarui", cashierResp)
}

// SetCashierStatus menangani PATCH /api/v1/cashiers/:id/status.
func (h *UserHandler) SetCashierStatus(c *gin.Context) {
	idStr := c.Param("id")
	cashierID, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id kasir tidak valid", err.Error())
		return
	}

	var req request.SetCashierStatusRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload status kasir tidak valid", err.Error())
		return
	}

	cashierResp, err := h.userUsecase.SetCashierStatus(c.Request.Context(), cashierID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengubah status kasir")
		return
	}

	response.OK(c, "status akun kasir berhasil diperbarui", cashierResp)
}

// DeleteCashier menangani DELETE /api/v1/cashiers/:id.
func (h *UserHandler) DeleteCashier(c *gin.Context) {
	idStr := c.Param("id")
	cashierID, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id kasir tidak valid", err.Error())
		return
	}

	if err := h.userUsecase.DeleteCashier(c.Request.Context(), cashierID); err != nil {
		handleUserAppError(c, err, "gagal menghapus akun kasir")
		return
	}

	response.OK(c, "akun kasir berhasil dihapus", nil)
}

func handleUserAppError(c *gin.Context, err error, fallbackMsg string) {
	var appErr *appErrors.AppError
	if errors.As(err, &appErr) {
		response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
		return
	}
	response.InternalServerError(c, fallbackMsg)
}

// ListUsers menangani GET /api/v1/users khusus Pemilik Toko untuk melihat seluruh akun terdaftar.
func (h *UserHandler) ListUsers(c *gin.Context) {
	usersResp, err := h.userUsecase.ListUsers(c.Request.Context())
	if err != nil {
		handleUserAppError(c, err, "gagal mengambil daftar akun pengguna")
		return
	}

	response.OK(c, "daftar seluruh akun pengguna berhasil diambil", usersResp)
}

// UpdateUserRole menangani PATCH /api/v1/users/:id/role khusus Pemilik Toko untuk assign role & status aktif akun.
func (h *UserHandler) UpdateUserRole(c *gin.Context) {
	actorID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		response.Unauthorized(c, "sesi tidak sah")
		return
	}

	targetID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		response.BadRequest(c, "format id akun tidak valid", err.Error())
		return
	}

	var req request.UpdateUserRoleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload pembaruan role tidak valid", err.Error())
		return
	}

	updatedUser, err := h.userUsecase.UpdateUserRole(c.Request.Context(), actorID, targetID, req)
	if err != nil {
		handleUserAppError(c, err, "gagal mengubah role akun")
		return
	}

	response.OK(c, "role akun berhasil diperbarui", updatedUser)
}
