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
	"tomugo/backend/internal/infrastructure/database"
)

type userRepo struct {
	db *database.PostgresDB
}

// NewUserRepository membuat implementasi UserRepository menggunakan PostgresDB.
func NewUserRepository(db *database.PostgresDB) repository.UserRepository {
	return &userRepo{db: db}
}

func (r *userRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

func (r *userRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE id = $1
	`
	var u entity.User
	var phone string
	scanErr := p.QueryRow(ctx, query, id).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByID: %w", scanErr)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE email = $1
	`
	var u entity.User
	var phone string
	scanErr := p.QueryRow(ctx, query, email).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByEmail: %w", scanErr)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE google_id = $1
	`
	var u entity.User
	var phone string
	scanErr := p.QueryRow(ctx, query, googleID).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindByGoogleID: %w", scanErr)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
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
			name = COALESCE(NULLIF(users.name, ''), EXCLUDED.name),
			avatar_url = COALESCE(NULLIF(users.avatar_url, ''), EXCLUDED.avatar_url),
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
	scanErr := p.QueryRow(ctx, query,
		user.GoogleID, user.Email, user.Name, user.AvatarURL, user.Role, user.IsActive,
	).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if scanErr != nil {
		return nil, fmt.Errorf("gagal UpsertFromGoogle: %w", scanErr)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) Update(ctx context.Context, user *entity.User) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		UPDATE users
		SET
			name = $1,
			phone = $2,
			avatar_url = COALESCE(NULLIF($3, ''), avatar_url),
			updated_at = NOW()
		WHERE id = $4
	`
	_, execErr := p.Exec(ctx, query, user.Name, user.Phone, user.AvatarURL, user.ID)
	if execErr != nil {
		return fmt.Errorf("gagal update user: %w", execErr)
	}
	return nil
}

func (r *userRepo) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
		FROM users
		WHERE role = 'kasir'
		ORDER BY created_at DESC
	`
	rows, queryErr := p.Query(ctx, query)
	if queryErr != nil {
		return nil, fmt.Errorf("gagal query FindCashiers: %w", queryErr)
	}
	defer rows.Close()

	var cashiers []*entity.User
	for rows.Next() {
		var u entity.User
		var phone string
		if scanErr := rows.Scan(
			&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
		); scanErr != nil {
			return nil, fmt.Errorf("gagal scan data kasir: %w", scanErr)
		}
		u.Phone = phone
		cashiers = append(cashiers, &u)
	}
	if rowsErr := rows.Err(); rowsErr != nil {
		return nil, fmt.Errorf("error pada iterasi rows kasir: %w", rowsErr)
	}
	return cashiers, nil
}

func (r *userRepo) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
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
		WHERE users.role <> 'pemilik'::user_role
		RETURNING id, google_id, email, name, avatar_url, COALESCE(phone, ''), role, is_active, created_at, updated_at
	`
	var u entity.User
	var phone string
	scanErr := p.QueryRow(ctx, query, cashier.Name, cashier.Email, cashier.Phone).Scan(
		&u.ID, &u.GoogleID, &u.Email, &u.Name, &u.AvatarURL, &phone, &u.Role, &u.IsActive, &u.CreatedAt, &u.UpdatedAt,
	)
	if scanErr != nil {
		return nil, fmt.Errorf("gagal CreateCashier: %w", scanErr)
	}
	u.Phone = phone
	return &u, nil
}

func (r *userRepo) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		UPDATE users
		SET
			name = $1,
			email = $2,
			phone = $3,
			updated_at = NOW()
		WHERE id = $4 AND role = 'kasir'
	`
	_, execErr := p.Exec(ctx, query, cashier.Name, cashier.Email, cashier.Phone, cashier.ID)
	if execErr != nil {
		return fmt.Errorf("gagal UpdateCashier: %w", execErr)
	}
	return nil
}

func (r *userRepo) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		UPDATE users
		SET
			is_active = $1,
			updated_at = NOW()
		WHERE id = $2 AND role = 'kasir'
	`
	_, execErr := p.Exec(ctx, query, isActive, id)
	if execErr != nil {
		return fmt.Errorf("gagal SetCashierStatus: %w", execErr)
	}
	return nil
}

func (r *userRepo) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	// Cek apakah kasir sudah memiliki riwayat transaksi di POS
	var txCount int
	_ = p.QueryRow(ctx, "SELECT COUNT(*) FROM transactions WHERE cashier_id = $1", id).Scan(&txCount)
	if txCount > 0 {
		// Jika ada riwayat transaksi, turunkan peran menjadi pembeli dan nonaktifkan agar integritas FK data transaksi tetap utuh
		_, deactErr := p.Exec(ctx, "UPDATE users SET role = 'pembeli', is_active = false, updated_at = NOW() WHERE id = $1", id)
		if deactErr != nil {
			return fmt.Errorf("gagal deaktifkan kasir dengan riwayat transaksi: %w", deactErr)
		}
		return nil
	}

	_, delErr := p.Exec(ctx, "DELETE FROM users WHERE id = $1 AND role = 'kasir'", id)
	if delErr != nil {
		return fmt.Errorf("gagal DeleteCashier: %w", delErr)
	}
	return nil
}
