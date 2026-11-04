// Handler endpoint autentikasi Google OAuth
package v1

import (
	"errors"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/response"
)

// AuthHandler menangani alur autentikasi Google OAuth.
type AuthHandler struct {
	authUsecase usecase.AuthUsecase
}

// NewAuthHandler membuat instance AuthHandler baru.
func NewAuthHandler(authUsecase usecase.AuthUsecase) *AuthHandler {
	return &AuthHandler{authUsecase: authUsecase}
}

// GoogleLogin menangani POST /api/v1/auth/google.
func (h *AuthHandler) GoogleLogin(c *gin.Context) {
	var req request.GoogleLoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "body request tidak valid, periksa id_token", err.Error())
		return
	}

	userAgent := c.GetHeader("User-Agent")
	ipAddress := c.ClientIP()

	authResp, err := h.authUsecase.GoogleLogin(c.Request.Context(), req, userAgent, ipAddress)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "terjadi kesalahan saat proses login Google")
		return
	}

	response.OK(c, "berhasil login via Google", authResp)
}

// RefreshToken menangani POST /api/v1/auth/refresh.
func (h *AuthHandler) RefreshToken(c *gin.Context) {
	var req request.RefreshTokenRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "body request tidak valid, periksa refresh_token", err.Error())
		return
	}

	userAgent := c.GetHeader("User-Agent")
	ipAddress := c.ClientIP()

	authResp, err := h.authUsecase.RefreshToken(c.Request.Context(), req, userAgent, ipAddress)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memperbarui token")
		return
	}

	response.OK(c, "token berhasil diperbarui", authResp)
}

// Logout menangani POST /api/v1/auth/logout.
func (h *AuthHandler) Logout(c *gin.Context) {
	var req request.LogoutRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "body request tidak valid, periksa refresh_token", err.Error())
		return
	}

	if err := h.authUsecase.Logout(c.Request.Context(), req); err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memproses logout")
		return
	}

	response.OK(c, "berhasil logout", nil)
}
