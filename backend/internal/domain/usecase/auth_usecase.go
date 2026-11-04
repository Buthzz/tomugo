// Kontrak interface use case autentikasi
package usecase

import (
	"context"

	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
)

// AuthUsecase mendefinisikan logika bisnis autentikasi Google OAuth dan sesi token.
type AuthUsecase interface {
	GoogleLogin(ctx context.Context, req request.GoogleLoginRequest, userAgent, ipAddress string) (*response.AuthResponse, error)
	RefreshToken(ctx context.Context, req request.RefreshTokenRequest, userAgent, ipAddress string) (*response.AuthResponse, error)
	Logout(ctx context.Context, req request.LogoutRequest) error
	ValidateAccessToken(tokenString string) (*entity.User, error)
}
