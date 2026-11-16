// Implementasi StoreRepository menggunakan PostgreSQL
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/infrastructure/database"
)

type storeRepo struct {
	db *database.PostgresDB
}

// NewStoreRepository membuat instance repositori StoreSettings baru.
func NewStoreRepository(db *database.PostgresDB) repository.StoreRepository {
	return &storeRepo{db: db}
}

func (r *storeRepo) pool() *pgxpool.Pool {
	if r.db == nil {
		return nil
	}
	return r.db.GetPool()
}

func (r *storeRepo) GetStore(ctx context.Context) (*entity.StoreSettings, error) {
	defaultStore := &entity.StoreSettings{
		ID:             "default",
		Name:           "TOMUGO (Toko Muttoyah Go)",
		Address:        "Jl. Raya Telang No. 12, Kamal, Bangkalan, Madura 69162",
		Phone:          "081234567890",
		OperatingHours: "07:00 - 21:00 WIB",
		Description:    "Toko Kelontong Modern Mitra Resmi TOMUGO (Toko Muttoyah Go) - Melayani Belanja Offline Kasir POS & Belanja Online Desa",
		LogoURL:        "https://r2-tomugo.zenx.my.id/store/logo.png",
		UpdatedAt:      time.Now(),
	}

	p := r.pool()
	if p == nil {
		return defaultStore, nil
	}

	query := `
		SELECT id, name, address, phone, operating_hours, description, COALESCE(logo_url, ''), updated_at
		FROM store_settings
		WHERE id = 'default'
		LIMIT 1
	`
	var s entity.StoreSettings
	var logoURL string
	err := p.QueryRow(ctx, query).Scan(
		&s.ID, &s.Name, &s.Address, &s.Phone, &s.OperatingHours, &s.Description, &logoURL, &s.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return defaultStore, nil
		}
		return nil, fmt.Errorf("gagal query GetStore: %w", err)
	}
	s.LogoURL = logoURL
	return &s, nil
}

func (r *storeRepo) UpdateStore(ctx context.Context, settings *entity.StoreSettings) (*entity.StoreSettings, error) {
	p := r.pool()
	if p == nil {
		settings.UpdatedAt = time.Now()
		return settings, nil
	}

	query := `
		INSERT INTO store_settings (id, name, address, phone, operating_hours, description, logo_url, updated_at)
		VALUES ('default', $1, $2, $3, $4, $5, $6, NOW())
		ON CONFLICT (id) DO UPDATE
		SET
			name = EXCLUDED.name,
			address = EXCLUDED.address,
			phone = EXCLUDED.phone,
			operating_hours = EXCLUDED.operating_hours,
			description = EXCLUDED.description,
			logo_url = COALESCE(NULLIF(EXCLUDED.logo_url, ''), store_settings.logo_url),
			updated_at = NOW()
		RETURNING id, name, address, phone, operating_hours, description, COALESCE(logo_url, ''), updated_at
	`
	var s entity.StoreSettings
	var logoURL string
	err := p.QueryRow(ctx, query,
		settings.Name, settings.Address, settings.Phone, settings.OperatingHours, settings.Description, settings.LogoURL,
	).Scan(
		&s.ID, &s.Name, &s.Address, &s.Phone, &s.OperatingHours, &s.Description, &logoURL, &s.UpdatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("gagal upsert StoreSettings: %w", err)
	}
	s.LogoURL = logoURL
	return &s, nil
}
