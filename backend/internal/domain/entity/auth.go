// Entitas autentikasi dan sesi
package entity

import (
	"time"

	"github.com/google/uuid"
)

// Session menyimpan informasi refresh token dan metadata perangkat pengguna.
type Session struct {
	ID           uuid.UUID `json:"id"`
	UserID       uuid.UUID `json:"user_id"`
	RefreshToken string    `json:"refresh_token"`
	UserAgent    string    `json:"user_agent"`
	IPAddress    string    `json:"ip_address"`
	IsRevoked    bool      `json:"is_revoked"`
	ExpiresAt    time.Time `json:"expires_at"`
	CreatedAt    time.Time `json:"created_at"`
}

// TokenPair adalah pasangan access token dan refresh token yang diterbitkan.
type TokenPair struct {
	AccessToken  string `json:"access_token"`
	RefreshToken string `json:"refresh_token"`
	ExpiresIn    int    `json:"expires_in"` // durasi detik access token
}

// GoogleUserInfo adalah data pengguna yang diperoleh dari verifikasi Google ID Token.
type GoogleUserInfo struct {
	Sub           string `json:"sub"` // Google Subject ID unik
	Email         string `json:"email"`
	EmailVerified string `json:"email_verified"`
	Name          string `json:"name"`
	Picture       string `json:"picture"`
}
