// Layanan bisnis pengguna
package service

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type userService struct {
	userRepo repository.UserRepository
}

// NewUserService membuat implementasi UserUsecase.
func NewUserService(userRepo repository.UserRepository) usecase.UserUsecase {
	return &userService{userRepo: userRepo}
}

func (s *userService) GetProfile(ctx context.Context, userID uuid.UUID) (*response.UserResponse, error) {
	user, err := s.userRepo.FindByID(ctx, userID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data profil pengguna", err)
	}
	if user == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "pengguna tidak ditemukan")
	}

	res := response.FromUserEntity(user)
	return &res, nil
}

func (s *userService) UpdateProfile(ctx context.Context, userID uuid.UUID, req request.UpdateProfileRequest) (*response.UserResponse, error) {
	user, err := s.userRepo.FindByID(ctx, userID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari pengguna", err)
	}
	if user == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "pengguna tidak ditemukan")
	}

	if req.Name != "" {
		user.Name = req.Name
	}
	if req.Phone != "" {
		user.Phone = req.Phone
	}

	if err := s.userRepo.Update(ctx, user); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui profil pengguna", err)
	}

	res := response.FromUserEntity(user)
	return &res, nil
}
