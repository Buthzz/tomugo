// Kontrak interface repository pengguna
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// UserRepository mendefinisikan operasi akses data untuk entitas User.
type UserRepository interface {
	FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error)
	FindByEmail(ctx context.Context, email string) (*entity.User, error)
	FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error)
	UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error)
	Update(ctx context.Context, user *entity.User) error

	// Operasi CRUD Akun Kasir oleh Pemilik Toko
	FindCashiers(ctx context.Context) ([]*entity.User, error)
	CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error)
	UpdateCashier(ctx context.Context, cashier *entity.User) error
	SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error
	DeleteCashier(ctx context.Context, id uuid.UUID) error

	// Operasi Manajemen Semua Akun & Role oleh Pemilik Toko
	FindAll(ctx context.Context) ([]*entity.User, error)
	UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error)
}
