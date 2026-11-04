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
)

type authRepo struct {
	pool *pgxpool.Pool
}

// NewAuthRepository membuat implementasi AuthRepository menggunakan pgxpool.Pool.
func NewAuthRepository(pool *pgxpool.Pool) repository.AuthRepository {
	return &authRepo{pool: pool}
}

func (r *authRepo) CreateSession(ctx context.Context, s *entity.Session) error {
	query := `
		INSERT INTO sessions (user_id, refresh_token, user_agent, ip_address, is_revoked, expires_at)
		VALUES ($1, $2, $3, $4, $5, $6)
		RETURNING id, created_at
	`
	return r.pool.QueryRow(ctx, query,
		s.UserID, s.RefreshToken, s.UserAgent, s.IPAddress, s.IsRevoked, s.ExpiresAt,
	).Scan(&s.ID, &s.CreatedAt)
}

func (r *authRepo) FindSessionByRefreshToken(ctx context.Context, refreshToken string) (*entity.Session, error) {
	query := `
		SELECT id, user_id, refresh_token, user_agent, ip_address, is_revoked, expires_at, created_at
		FROM sessions
		WHERE refresh_token = $1
	`
	var s entity.Session
	err := r.pool.QueryRow(ctx, query, refreshToken).Scan(
		&s.ID, &s.UserID, &s.RefreshToken, &s.UserAgent, &s.IPAddress, &s.IsRevoked, &s.ExpiresAt, &s.CreatedAt,
	)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, nil
		}
		return nil, fmt.Errorf("gagal query FindSessionByRefreshToken: %w", err)
	}
	return &s, nil
}

func (r *authRepo) RevokeSession(ctx context.Context, refreshToken string) error {
	query := `
		UPDATE sessions
		SET is_revoked = TRUE
		WHERE refresh_token = $1
	`
	_, err := r.pool.Exec(ctx, query, refreshToken)
	if err != nil {
		return fmt.Errorf("gagal revoke session: %w", err)
	}
	return nil
}

func (r *authRepo) RevokeAllUserSessions(ctx context.Context, userID uuid.UUID) error {
	query := `
		UPDATE sessions
		SET is_revoked = TRUE
		WHERE user_id = $1
	`
	_, err := r.pool.Exec(ctx, query, userID)
	if err != nil {
		return fmt.Errorf("gagal revoke all user sessions: %w", err)
	}
	return nil
}
