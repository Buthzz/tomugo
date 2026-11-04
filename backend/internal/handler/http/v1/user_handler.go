// Handler endpoint pengguna
package v1

import (
	"errors"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/handler/http/middleware"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/response"
)

// UserHandler menangani endpoint profil pengguna.
type UserHandler struct {
	userUsecase usecase.UserUsecase
}

// NewUserHandler membuat instance UserHandler baru.
func NewUserHandler(userUsecase usecase.UserUsecase) *UserHandler {
	return &UserHandler{userUsecase: userUsecase}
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
