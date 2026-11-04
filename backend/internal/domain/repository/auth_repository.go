// Kontrak interface repository autentikasi
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// AuthRepository mendefinisikan operasi akses data untuk sesi dan refresh token.
type AuthRepository interface {
	CreateSession(ctx context.Context, session *entity.Session) error
	FindSessionByRefreshToken(ctx context.Context, refreshToken string) (*entity.Session, error)
	RevokeSession(ctx context.Context, refreshToken string) error
	RevokeAllUserSessions(ctx context.Context, userID uuid.UUID) error
}
