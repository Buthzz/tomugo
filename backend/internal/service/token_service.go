// Layanan pembuatan dan validasi token JWT
package service

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
)

// JWTClaims menyimpan klaim data pengguna di dalam JWT.
type JWTClaims struct {
	UserID uuid.UUID       `json:"user_id"`
	Role   entity.UserRole `json:"role"`
	Email  string          `json:"email"`
	jwt.RegisteredClaims
}

// TokenService menyediakan fungsi pembuatan dan verifikasi JWT token serta refresh token.
type TokenService struct {
	cfg *config.JWTConfig
}

// NewTokenService membuat instance baru TokenService.
func NewTokenService(cfg *config.JWTConfig) *TokenService {
	return &TokenService{cfg: cfg}
}

// GenerateAccessToken membuat JWT access token bertanda tangan HMAC-SHA256.
func (s *TokenService) GenerateAccessToken(user *entity.User) (string, error) {
	expiry := time.Now().Add(time.Duration(s.cfg.AccessExpiryMinutes) * time.Minute)

	claims := JWTClaims{
		UserID: user.ID,
		Role:   user.Role,
		Email:  user.Email,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expiry),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
			Issuer:    "tomugo-api",
			Subject:   user.ID.String(),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	signedToken, err := token.SignedString([]byte(s.cfg.Secret))
	if err != nil {
		return "", fmt.Errorf("gagal menandatangani JWT token: %w", err)
	}

	return signedToken, nil
}

// GenerateRefreshToken membuat string acak 64 karakter heksadesimal untuk refresh token.
func (s *TokenService) GenerateRefreshToken() (string, error) {
	bytes := make([]byte, 32)
	if _, err := rand.Read(bytes); err != nil {
		return "", fmt.Errorf("gagal membuat random bytes refresh token: %w", err)
	}
	return hex.EncodeToString(bytes), nil
}

// ValidateAccessToken memvalidasi access token dan mengembalikan claims jika sah.
func (s *TokenService) ValidateAccessToken(tokenString string) (*JWTClaims, error) {
	token, err := jwt.ParseWithClaims(tokenString, &JWTClaims{}, func(t *jwt.Token) (any, error) {
		if _, ok := t.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, fmt.Errorf("metode signing token tidak terduga: %v", t.Header["alg"])
		}
		return []byte(s.cfg.Secret), nil
	})

	if err != nil {
		return nil, fmt.Errorf("token tidak valid atau kadaluarsa: %w", err)
	}

	claims, ok := token.Claims.(*JWTClaims)
	if !ok || !token.Valid {
		return nil, errors.New("klaim token tidak valid")
	}

	return claims, nil
}

// GetAccessExpirySeconds mengembalikan durasi kedaluwarsa access token dalam detik.
func (s *TokenService) GetAccessExpirySeconds() int {
	return s.cfg.AccessExpiryMinutes * 60
}

// GetRefreshExpiryTime mengembalikan waktu kedaluwarsa refresh token.
func (s *TokenService) GetRefreshExpiryTime() time.Time {
	return time.Now().AddDate(0, 0, s.cfg.RefreshExpiryDays)
}
