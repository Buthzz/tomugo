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

func mapUsersToResponses(users []*entity.User) []*response.UserResponse {
	res := make([]*response.UserResponse, 0, len(users))
	for _, u := range users {
		userRes := response.FromUserEntity(u)
		res = append(res, &userRes)
	}
	return res
}

func (s *userService) ListCashiers(ctx context.Context) ([]*response.UserResponse, error) {
	cashiers, err := s.userRepo.FindCashiers(ctx)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar kasir", err)
	}
	return mapUsersToResponses(cashiers), nil
}

func (s *userService) ListUsers(ctx context.Context) ([]*response.UserResponse, error) {
	users, err := s.userRepo.FindAll(ctx)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil daftar semua akun", err)
	}
	return mapUsersToResponses(users), nil
}

func (s *userService) UpdateUserRole(ctx context.Context, actorID, targetUserID uuid.UUID, req request.UpdateUserRoleRequest) (*response.UserResponse, error) {
	normalizedRole := entity.NormalizeRole(entity.UserRole(strings.TrimSpace(req.Role)))
	switch normalizedRole {
	case entity.RolePemilik, entity.RoleKasir, entity.RolePembeli:
	default:
		return nil, appErrors.BadRequest(appErrors.ErrCodeUserInvalidInput, "role harus berupa 'pemilik', 'kasir', atau 'pembeli'")
	}

	existing, err := s.userRepo.FindByID(ctx, targetUserID)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari data akun pengguna", err)
	}
	if existing == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "akun pengguna tidak ditemukan")
	}

	isActive := existing.IsActive
	if req.IsActive != nil {
		isActive = *req.IsActive
	}

	// Cegah pemilik toko menurunkan atau menonaktifkan akun dirinya sendiri agar tidak terkunci keluar sistem.
	if actorID == targetUserID {
		if normalizedRole != entity.RolePemilik {
			return nil, appErrors.BadRequest(appErrors.ErrCodeUserInvalidInput, "Anda tidak dapat menurunkan peran akun pemilik yang sedang login")
		}
		if !isActive {
			return nil, appErrors.BadRequest(appErrors.ErrCodeUserInvalidInput, "Anda tidak dapat menonaktifkan akun Anda sendiri")
		}
	}

	updated, err := s.userRepo.UpdateRoleAndStatus(ctx, targetUserID, normalizedRole, isActive)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memperbarui role akun", err)
	}
	if updated == nil {
		return nil, appErrors.NotFound(appErrors.ErrCodeUserNotFound, "akun pengguna tidak ditemukan")
	}

	res := response.FromUserEntity(updated)
	return &res, nil
}

func (s *userService) CreateCashier(ctx context.Context, req request.CreateCashierRequest) (*response.UserResponse, error) {
	cleanEmail := strings.ToLower(strings.TrimSpace(req.Email))
	existing, findErr := s.userRepo.FindByEmail(ctx, cleanEmail)
	if findErr != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa akun pengguna", findErr)
	}
	if existing != nil && entity.NormalizeRole(existing.Role) == entity.RolePemilik {
		return nil, appErrors.Conflict(appErrors.ErrCodeUserAlreadyExists, "email milik Pemilik Toko tidak dapat didaftarkan sebagai akun Kasir")
	}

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

	cleanEmail := strings.ToLower(strings.TrimSpace(req.Email))
	duplicate, dupErr := s.userRepo.FindByEmail(ctx, cleanEmail)
	if dupErr != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa duplikasi email", dupErr)
	}
	if duplicate != nil && duplicate.ID != cashierID {
		return nil, appErrors.Conflict(appErrors.ErrCodeUserAlreadyExists, "email sudah digunakan oleh pengguna lain")
	}

	existing.Name = strings.TrimSpace(req.Name)
	existing.Email = cleanEmail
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
