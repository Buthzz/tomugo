// Middleware validasi JWT token menggunakan Gin HandlerFunc
package middleware

import (
	"errors"
	"strings"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/usecase"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/response"
)

const (
	ContextKeyUserID    = "user_id"
	ContextKeyUserRole  = "user_role"
	ContextKeyUserEmail = "user_email"
)

// AuthMiddleware membungkus logika pengecekan token JWT.
type AuthMiddleware struct {
	authUsecase usecase.AuthUsecase
}

// NewAuthMiddleware membuat instance AuthMiddleware baru.
func NewAuthMiddleware(authUsecase usecase.AuthUsecase) *AuthMiddleware {
	return &AuthMiddleware{authUsecase: authUsecase}
}

// RequireAuth memverifikasi Authorization: Bearer token pada header HTTP.
func (m *AuthMiddleware) RequireAuth() gin.HandlerFunc {
	return func(c *gin.Context) {
		authHeader := c.GetHeader("Authorization")
		if authHeader == "" {
			response.Unauthorized(c, "header Authorization diperlukan")
			c.Abort()
			return
		}

		parts := strings.SplitN(authHeader, " ", 2)
		if len(parts) != 2 || !strings.EqualFold(parts[0], "Bearer") {
			response.Unauthorized(c, "format header Authorization harus 'Bearer <token>'")
			c.Abort()
			return
		}

		user, err := m.authUsecase.ValidateAccessToken(parts[1])
		if err != nil {
			var appErr *appErrors.AppError
			if errors.As(err, &appErr) {
				response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
				c.Abort()
				return
			}
			response.Unauthorized(c, "token akses tidak sah atau telah kadaluarsa")
			c.Abort()
			return
		}

		c.Set(ContextKeyUserID, user.ID)
		c.Set(ContextKeyUserRole, user.Role)
		c.Set(ContextKeyUserEmail, user.Email)
		c.Next()
	}
}

// RequireRoles membatasi akses endpoint hanya untuk peran tertentu.
func (m *AuthMiddleware) RequireRoles(allowedRoles ...entity.UserRole) gin.HandlerFunc {
	return func(c *gin.Context) {
		roleVal, exists := c.Get(ContextKeyUserRole)
		if !exists {
			response.Forbidden(c, "peran pengguna tidak ditemukan di konteks")
			c.Abort()
			return
		}

		userRole, ok := roleVal.(entity.UserRole)
		if !ok {
			response.Forbidden(c, "tipe peran tidak valid")
			c.Abort()
			return
		}

		normalizedUserRole := entity.NormalizeRole(userRole)
		for _, allowed := range allowedRoles {
			if normalizedUserRole == entity.NormalizeRole(allowed) {
				c.Next()
				return
			}
		}

		response.Forbidden(c, "Anda tidak memiliki izin untuk mengakses sumber daya ini")
		c.Abort()
	}
}

// GetUserIDFromContext mengambil UUID user dari context request.
func GetUserIDFromContext(c *gin.Context) (uuid.UUID, error) {
	val, exists := c.Get(ContextKeyUserID)
	if !exists {
		return uuid.Nil, appErrors.Unauthorized(appErrors.ErrCodeUnauthorized, "user id tidak ditemukan di konteks")
	}

	if userID, ok := val.(uuid.UUID); ok {
		return userID, nil
	}

	if idStr, ok := val.(string); ok {
		parsed, err := uuid.Parse(idStr)
		if err == nil {
			return parsed, nil
		}
	}

	return uuid.Nil, appErrors.Unauthorized(appErrors.ErrCodeUnauthorized, "format user id tidak valid")
}

// GetUserRoleFromContext mengambil UserRole dari context request.
func GetUserRoleFromContext(c *gin.Context) (entity.UserRole, error) {
	val, exists := c.Get(ContextKeyUserRole)
	if !exists {
		return "", appErrors.Unauthorized(appErrors.ErrCodeUnauthorized, "user role tidak ditemukan di konteks")
	}

	if role, ok := val.(entity.UserRole); ok {
		return role, nil
	}

	if roleStr, ok := val.(string); ok {
		return entity.UserRole(roleStr), nil
	}

	return "", appErrors.Unauthorized(appErrors.ErrCodeUnauthorized, "format user role tidak valid")
}
