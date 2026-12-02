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

	// Manajemen Kasir oleh Pemilik Toko (CRUD Kasir)
	ListCashiers(ctx context.Context) ([]*response.UserResponse, error)
	CreateCashier(ctx context.Context, req request.CreateCashierRequest) (*response.UserResponse, error)
	UpdateCashier(ctx context.Context, cashierID uuid.UUID, req request.UpdateCashierRequest) (*response.UserResponse, error)
	SetCashierStatus(ctx context.Context, cashierID uuid.UUID, req request.SetCashierStatusRequest) (*response.UserResponse, error)
	DeleteCashier(ctx context.Context, cashierID uuid.UUID) error

	// Manajemen Semua Akun & Role oleh Pemilik Toko
	ListUsers(ctx context.Context) ([]*response.UserResponse, error)
	UpdateUserRole(ctx context.Context, actorID, targetUserID uuid.UUID, req request.UpdateUserRoleRequest) (*response.UserResponse, error)
}
