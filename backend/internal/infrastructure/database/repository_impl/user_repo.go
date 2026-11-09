// Implementasi repository pengguna menggunakan PostgreSQL v18 dan driver pgx/v5
package repositoryimpl

import (
	"context"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
)

type userRepo struct {
	pool *pgxpool.Pool
}

// NewUserRepository membuat implementasi UserRepository menggunakan pgxpool.Pool.
func NewUserRepository(pool *pgxpool.Pool) repository.UserRepository {
	return &userRepo{pool: pool}
}

func (r *userRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE id = $1
	`
	var u entity.User
	var phone string
	err := r.pool.QueryRow(ctx, query, id).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByID: %w", err)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE email = $1
	`
	var u entity.User
	var phone string
	err := r.pool.QueryRow(ctx, query, email).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByEmail: %w", err)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE google_id = $1
	`
	var u entity.User
	var phone string
	err := r.pool.QueryRow(ctx, query, googleID).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByGoogleID: %w", err)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	query := `
		INSERT INTO users (google_id, email, name, avatar_url, role, is_active)
		VALUES (
			$1, $2, $3, $4, 
			CASE 
				WHEN $5 IN ('pemilik', 'owner') THEN 'pemilik'::user_role
				WHEN $5 IN ('kasir', 'cashier') THEN 'kasir'::user_role
				WHEN $5 IN ('pembeli', 'buyer') THEN 'pembeli'::user_role
				ELSE 'pembeli'::user_role
			END, 
			$6
		)
		ON CONFLICT (email) DO UPDATE
		SET
			google_id = EXCLUDED.google_id,
			name = EXCLUDED.name,
			avatar_url = EXCLUDED.avatar_url,
			role = CASE 
				WHEN EXCLUDED.role IN ('pemilik', 'owner') THEN 'pemilik'::user_role
				WHEN EXCLUDED.role IN ('kasir', 'cashier') THEN 'kasir'::user_role
				WHEN EXCLUDED.role IN ('pembeli', 'buyer') THEN 'pembeli'::user_role
				ELSE users.role 
			END,
			updated_at = NOW()
		RETURNING id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
	`
	var u entity.User
	var phone string
	err := r.pool.QueryRow(ctx, query,
		user.GoogleID, user.Email, user.Name, user.AvatarURL, user.Role, user.IsActive,
	).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("gagal UpsertFromGoogle: %w", err)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) Update(ctx context.Context, user *entity.User) error {
	query := `
		UPDATE users
		SET
			name = $1,
			phone = $2,
			updated_at = NOW()
		WHERE id = $3
	`
	_, err := r.pool.Exec(ctx, query, user.Name, user.Phone, user.ID)
	if err != nil {
		return fmt.Errorf("gagal update user: %w", err)
	}
	return nil
}
