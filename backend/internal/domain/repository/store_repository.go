// Kontrak repositori informasi toko
package repository

import (
	"context"
	"tomugo/backend/internal/domain/entity"
)

// StoreRepository mendefinisikan metode akses data informasi toko.
type StoreRepository interface {
	GetStore(ctx context.Context) (*entity.StoreSettings, error)
	UpdateStore(ctx context.Context, settings *entity.StoreSettings) (*entity.StoreSettings, error)
}
