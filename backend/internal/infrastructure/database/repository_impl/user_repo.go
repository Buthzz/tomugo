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
				WHEN $5::text IN ('pemilik', 'owner') THEN 'pemilik'::user_role
				WHEN $5::text IN ('kasir', 'cashier') THEN 'kasir'::user_role
				ELSE 'pembeli'::user_role
			END, 
			$6
		)
		ON CONFLICT (email) DO UPDATE
		SET
			google_id = EXCLUDED.google_id,
			name = COALESCE(NULLIF(EXCLUDED.name, ''), users.name),
			avatar_url = COALESCE(NULLIF(EXCLUDED.avatar_url, ''), users.avatar_url),
			role = CASE
				WHEN users.role = 'pemilik'::user_role THEN 'pemilik'::user_role
				WHEN users.role = 'kasir'::user_role THEN 'kasir'::user_role
				ELSE EXCLUDED.role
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
			avatar_url = COALESCE(NULLIF($3, ''), avatar_url),
			updated_at = NOW()
		WHERE id = $4
	`
	_, err := r.pool.Exec(ctx, query, user.Name, user.Phone, user.AvatarURL, user.ID)
	if err != nil {
		return fmt.Errorf("gagal update user: %w", err)
	}
	return nil
}

func (r *userRepo) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE role = 'kasir'
		ORDER BY created_at DESC
	`
	rows, err := r.pool.Query(ctx, query)
	if err != nil {
		return nil, fmt.Errorf("gagal query FindCashiers: %w", err)
	}
	defer rows.Close()

	var cashiers []*entity.User
	for rows.Next() {
		var u entity.User
		var phone string
		if err := rows.Scan(
			&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
		); err != nil {
			return nil, fmt.Errorf("gagal scan data kasir: %w", err)
		}
		u.Phone = phone
		cashiers = append(cashiers, &u)
	}
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("error pada iterasi rows kasir: %w", err)
	}
	return cashiers, nil
}

func (r *userRepo) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	query := `
		INSERT INTO users (id, google_id, email, name, phone, role, is_active)
		VALUES (gen_random_uuid(), 'cashier-pending-' || $2, $2, $1, $3, 'kasir', true)
		ON CONFLICT (email) DO UPDATE
		SET
			name = EXCLUDED.name,
			phone = EXCLUDED.phone,
			role = 'kasir',
			is_active = true,
			updated_at = NOW()
		RETURNING id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
	`
	var u entity.User
	var phone string
	err := r.pool.QueryRow(ctx, query, cashier.Name, cashier.Email, cashier.Phone).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if err != nil {
		return nil, fmt.Errorf("gagal CreateCashier: %w", err)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	query := `
		UPDATE users
		SET
			name = $1,
			email = $2,
			phone = $3,
			updated_at = NOW()
		WHERE id = $4 AND role = 'kasir'
	`
	_, err := r.pool.Exec(ctx, query, cashier.Name, cashier.Email, cashier.Phone, cashier.ID)
	if err != nil {
		return fmt.Errorf("gagal UpdateCashier: %w", err)
	}
	return nil
}

func (r *userRepo) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	query := `
		UPDATE users
		SET
			is_active = $1,
			updated_at = NOW()
		WHERE id = $2 AND role = 'kasir'
	`
	_, err := r.pool.Exec(ctx, query, isActive, id)
	if err != nil {
		return fmt.Errorf("gagal SetCashierStatus: %w", err)
	}
	return nil
}

func (r *userRepo) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	// Cek apakah kasir sudah memiliki riwayat transaksi di POS
	var txCount int
	_ = r.pool.QueryRow(ctx, "SELECT COUNT(*) FROM transactions WHERE cashier_id = $1", id).Scan(&txCount)
	if txCount > 0 {
		// Jika ada riwayat transaksi, turunkan peran menjadi pembeli dan nonaktifkan agar integritas FK data transaksi tetap utuh
		_, err := r.pool.Exec(ctx, "UPDATE users SET role = 'pembeli', is_active = false, updated_at = NOW() WHERE id = $1", id)
		if err != nil {
			return fmt.Errorf("gagal deaktifkan kasir dengan riwayat transaksi: %w", err)
		}
		return nil
	}

	_, err := r.pool.Exec(ctx, "DELETE FROM users WHERE id = $1 AND role = 'kasir'", id)
	if err != nil {
		return fmt.Errorf("gagal DeleteCashier: %w", err)
	}
	return nil
}
