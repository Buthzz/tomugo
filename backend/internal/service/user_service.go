// Layanan bisnis pengguna
package service

import (
	"context"
	"strings"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type userService struct {
	userRepo   repository.UserRepository
	mediaRepo  repository.MediaRepository
	cdnBaseURL string
}

// NewUserService membuat implementasi UserUsecase.
func NewUserService(userRepo repository.UserRepository) usecase.UserUsecase {
	return &userService{userRepo: userRepo}
}

// NewUserServiceWithMedia membuat implementasi UserUsecase dengan dukungan auto-attach avatar R2.
func NewUserServiceWithMedia(userRepo repository.UserRepository, mediaRepo repository.MediaRepository, cdnBaseURL string) usecase.UserUsecase {
	return &userService{
		userRepo:   userRepo,
		mediaRepo:  mediaRepo,
		cdnBaseURL: cdnBaseURL,
	}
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
		user.Name = strings.TrimSpace(req.Name)
	}
	if req.Phone != "" {
		user.Phone = strings.TrimSpace(req.Phone)
	}
	if req.AvatarURL != "" {
		user.AvatarURL = strings.TrimSpace(req.AvatarURL)
	}

	if err := s.userRepo.Update(ctx, user); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui profil pengguna", err)
	}
	attachTrackedMedia(ctx, s.mediaRepo, s.cdnBaseURL, user.AvatarURL)

	res := response.FromUserEntity(user)
	return &res, nil
}

func (s *userService) ListCashiers(ctx context.Context) ([]*response.UserResponse, error) {
	cashiers, err := s.userRepo.FindCashiers(ctx)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar kasir", err)
	}

	var res []*response.UserResponse
	for _, c := range cashiers {
		userRes := response.FromUserEntity(c)
		res = append(res, &userRes)
	}
	return res, nil
}

func (s *userService) CreateCashier(ctx context.Context, req request.CreateCashierRequest) (*response.UserResponse, error) {
	cleanEmail := strings.ToLower(strings.TrimSpace(req.Email))
	newCashier := &entity.User{
		Email:    cleanEmail,
		Name:     strings.TrimSpace(req.Name),
		Phone:    strings.TrimSpace(req.Phone),
		Role:     entity.RoleKasir,
		IsActive: true,
	}

	created, err := s.userRepo.CreateCashier(ctx, newCashier)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal membuat akun kasir", err)
	}

	res := response.FromUserEntity(created)
	return &res, nil
}

func (s *userService) UpdateCashier(ctx context.Context, cashierID uuid.UUID, req request.UpdateCashierRequest) (*response.UserResponse, error) {
	existing, err := s.userRepo.FindByID(ctx, cashierID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari data kasir", err)
	}
	if existing == nil || existing.Role != entity.RoleKasir {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "akun kasir tidak ditemukan")
	}

	existing.Name = strings.TrimSpace(req.Name)
	existing.Email = strings.ToLower(strings.TrimSpace(req.Email))
	existing.Phone = strings.TrimSpace(req.Phone)

	if err := s.userRepo.UpdateCashier(ctx, existing); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui data kasir", err)
	}

	res := response.FromUserEntity(existing)
	return &res, nil
}

func (s *userService) SetCashierStatus(ctx context.Context, cashierID uuid.UUID, req request.SetCashierStatusRequest) (*response.UserResponse, error) {
	existing, err := s.userRepo.FindByID(ctx, cashierID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari data kasir", err)
	}
	if existing == nil || existing.Role != entity.RoleKasir {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "akun kasir tidak ditemukan")
	}

	isActive := true
	if req.IsActive != nil {
		isActive = *req.IsActive
	}
	existing.IsActive = isActive

	if err := s.userRepo.SetCashierStatus(ctx, cashierID, isActive); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui status kasir", err)
	}

	res := response.FromUserEntity(existing)
	return &res, nil
}

func (s *userService) DeleteCashier(ctx context.Context, cashierID uuid.UUID) error {
	existing, err := s.userRepo.FindByID(ctx, cashierID)
	if err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari data kasir", err)
	}
	if existing == nil || existing.Role != entity.RoleKasir {
		return appErrors.NotFound(appErrors.ErrCodeUserNotFound, "akun kasir tidak ditemukan")
	}

	if err := s.userRepo.DeleteCashier(ctx, cashierID); err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menghapus akun kasir", err)
	}
	return nil
}
