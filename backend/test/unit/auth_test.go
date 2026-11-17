// Unit test use case autentikasi
package unit

import (
	"strings"
	"testing"

	"github.com/google/uuid"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/service"
)

func TestTokenService_GenerateAndValidateAccessToken(t *testing.T) {
	cfg := &config.JWTConfig{
		Secret:              "test-super-secret-key-min-32-chars-long",
		AccessExpiryMinutes: 15,
		RefreshExpiryDays:   7,
	}

	tokenService := service.NewTokenService(cfg)

	user := &entity.User{
		ID:    uuid.New(),
		Email: "test@tomugo.id",
		Role:  entity.RoleOwner,
	}

	tokenStr, err := tokenService.GenerateAccessToken(user)
	if err != nil {
		t.Fatalf("GenerateAccessToken gagal: %v", err)
	}
	if tokenStr == "" {
		t.Fatal("token yang dihasilkan tidak boleh kosong")
	}

	claims, err := tokenService.ValidateAccessToken(tokenStr)
	if err != nil {
		t.Fatalf("ValidateAccessToken gagal: %v", err)
	}

	if claims.UserID != user.ID {
		t.Errorf("UserID tidak sesuai: expected %v, got %v", user.ID, claims.UserID)
	}
	if claims.Role != entity.RoleOwner {
		t.Errorf("Role tidak sesuai: expected %v, got %v", entity.RoleOwner, claims.Role)
	}
	if claims.Email != user.Email {
		t.Errorf("Email tidak sesuai: expected %v, got %v", user.Email, claims.Email)
	}
}

func TestTokenService_GenerateRefreshToken_Unique(t *testing.T) {
	cfg := &config.JWTConfig{
		Secret:              "test-super-secret-key-min-32-chars-long",
		AccessExpiryMinutes: 15,
		RefreshExpiryDays:   7,
	}

	tokenService := service.NewTokenService(cfg)

	token1, err := tokenService.GenerateRefreshToken()
	if err != nil {
		t.Fatalf("GenerateRefreshToken 1 gagal: %v", err)
	}
	token2, err := tokenService.GenerateRefreshToken()
	if err != nil {
		t.Fatalf("GenerateRefreshToken 2 gagal: %v", err)
	}

	if token1 == token2 {
		t.Errorf("refresh token harus unik: token1=%s, token2=%s", token1, token2)
	}
}

func TestOwnerEmailResolution(t *testing.T) {
	configuredOwnerEmails := "pemilik.utama@tomugo.com,fajar.owner@example.com"

	testEmails := []struct {
		email   string
		isOwner bool
	}{
		{"pemilik.utama@tomugo.com", true},
		{"PEMILIK.UTAMA@TOMUGO.COM", true},
		{"fajar.owner@example.com", true},
		{"owner@store.com", true},
		{"pemilik@warung.com", true},
		{"kasir@tomugo.id", false},
		{"buyer@gmail.com", false},
		{"random@domain.com", false},
	}

	for _, tc := range testEmails {
		t.Run(tc.email, func(t *testing.T) {
			clean := strings.ToLower(strings.TrimSpace(tc.email))
			isOwner := strings.HasPrefix(clean, "owner@") ||
				strings.HasPrefix(clean, "pemilik@")

			if !isOwner && configuredOwnerEmails != "" {
				for _, e := range strings.Split(configuredOwnerEmails, ",") {
					if strings.ToLower(strings.TrimSpace(e)) == clean {
						isOwner = true
						break
					}
				}
			}

			if isOwner != tc.isOwner {
				t.Errorf("Email '%s' owner check mismatch: expected %v, got %v", tc.email, tc.isOwner, isOwner)
			}
		})
	}
}
