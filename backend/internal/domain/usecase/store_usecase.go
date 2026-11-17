// Kontrak usecase informasi toko
package usecase

import (
	"context"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
)

// StoreUsecase mendefinisikan operasi bisnis informasi toko.
type StoreUsecase interface {
	GetStore(ctx context.Context) (*response.StoreResponse, error)
	UpdateStore(ctx context.Context, req request.UpdateStoreRequest) (*response.StoreResponse, error)
}
