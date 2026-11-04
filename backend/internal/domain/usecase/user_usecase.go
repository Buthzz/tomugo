// Kontrak interface use case pengguna
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
)

// UserUsecase mendefinisikan logika bisnis pengelolaan data pengguna.
type UserUsecase interface {
	GetProfile(ctx context.Context, userID uuid.UUID) (*response.UserResponse, error)
	UpdateProfile(ctx context.Context, userID uuid.UUID, req request.UpdateProfileRequest) (*response.UserResponse, error)
}
