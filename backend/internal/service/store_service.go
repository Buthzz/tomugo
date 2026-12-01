// Implementasi StoreService untuk pengelolaan informasi toko
package service

import (
	"context"
	"strings"

	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
)

type storeService struct {
	storeRepo  repository.StoreRepository
	mediaRepo  repository.MediaRepository
	cdnBaseURL string
}

// NewStoreService membuat instance usecase StoreUsecase baru.
func NewStoreService(storeRepo repository.StoreRepository) usecase.StoreUsecase {
	return &storeService{storeRepo: storeRepo}
}

// NewStoreServiceWithMedia membuat instance StoreUsecase dengan dukungan auto-attach logo R2.
func NewStoreServiceWithMedia(storeRepo repository.StoreRepository, mediaRepo repository.MediaRepository, cdnBaseURL string) usecase.StoreUsecase {
	return &storeService{
		storeRepo:  storeRepo,
		mediaRepo:  mediaRepo,
		cdnBaseURL: cdnBaseURL,
	}
}

func (s *storeService) GetStore(ctx context.Context) (*response.StoreResponse, error) {
	settings, err := s.storeRepo.GetStore(ctx)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil informasi toko", err)
	}

	res := response.FromStoreEntity(settings)
	return &res, nil
}

func (s *storeService) UpdateStore(ctx context.Context, req request.UpdateStoreRequest) (*response.StoreResponse, error) {
	current, err := s.storeRepo.GetStore(ctx)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mengambil data toko", err)
	}

	if req.Name != "" {
		current.Name = strings.TrimSpace(req.Name)
	}
	if req.Address != "" {
		current.Address = strings.TrimSpace(req.Address)
	}
	if req.Phone != "" {
		current.Phone = strings.TrimSpace(req.Phone)
	}
	if req.OperatingHours != "" {
		current.OperatingHours = strings.TrimSpace(req.OperatingHours)
	}
	if req.Description != "" {
		current.Description = strings.TrimSpace(req.Description)
	}
	if req.LogoURL != "" {
		current.LogoURL = strings.TrimSpace(req.LogoURL)
	}

	saved, err := s.storeRepo.UpdateStore(ctx, current)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan informasi toko", err)
	}
	attachTrackedMedia(ctx, s.mediaRepo, s.cdnBaseURL, saved.LogoURL)

	res := response.FromStoreEntity(saved)
	return &res, nil
}
