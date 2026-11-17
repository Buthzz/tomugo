// Implementasi repository autentikasi menggunakan PostgreSQL v18 dan driver pgx/v5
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

type authRepo struct {
	db *database.PostgresDB
}

// NewAuthRepository membuat implementasi AuthRepository menggunakan PostgresDB.
func NewAuthRepository(db *database.PostgresDB) repository.AuthRepository {
	return &authRepo{db: db}
}

func (r *authRepo) pool() (*pgxpool.Pool, error) {
	if r.db == nil {
		return nil, errors.New("koneksi basis data belum diinisialisasi")
	}
	p := r.db.GetPool()
	if p == nil {
		return nil, errors.New("koneksi basis data tidak terhubung")
	}
	return p, nil
}

func (r *authRepo) CreateSession(ctx context.Context, s *entity.Session) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		INSERT INTO sessions (user_id, refresh_token, user_agent, ip_address, is_revoked, expires_at)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id, created_at
	`
	return p.QueryRow(ctx, query,
		s.UserID, s.RefreshToken, s.UserAgent, s.IPAddress, s.IsRevoked, s.ExpiresAt,
	).Scan(&s.ID, &s.CreatedAt)
}

func (r *authRepo) FindSessionByRefreshToken(ctx context.Context, refreshToken string) (*entity.Session, error) {
	p, err := r.pool()
	if err != nil {
		return nil, err
	}
	query := `
		SELECT id, user_id, refresh_token, user_agent, ip_address, is_revoked, expires_at, created_at
		FROM sessions
		WHERE refresh_token = $1
	`
	var s entity.Session
	scanErr := p.QueryRow(ctx, query, refreshToken).Scan(
		&s.ID, &s.UserID, &s.RefreshToken, &s.UserAgent, &s.IPAddress, &s.IsRevoked, &s.ExpiresAt, &s.CreatedAt,
	)
	if scanErr != nil {
		if errors.Is(scanErr, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindSessionByRefreshToken: %w", scanErr)
	}
	return &s, nil
}

func (r *authRepo) RevokeSession(ctx context.Context, refreshToken string) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		UPDATE sessions
		SET is_revoked = TRUE
		WHERE refresh_token = $1
	`
	_, execErr := p.Exec(ctx, query, refreshToken)
	if execErr != nil {
		return fmt.Errorf("gagal revoke session: %w", execErr)
	}
	return nil
}

func (r *authRepo) RevokeAllUserSessions(ctx context.Context, userID uuid.UUID) error {
	p, err := r.pool()
	if err != nil {
		return err
	}
	query := `
		UPDATE sessions
		SET is_revoked = TRUE
		WHERE user_id = $1
	`
	_, execErr := p.Exec(ctx, query, userID)
	if execErr != nil {
		return fmt.Errorf("gagal revoke all user sessions: %w", execErr)
	}
	return nil
}
