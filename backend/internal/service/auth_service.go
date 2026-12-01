// Layanan bisnis autentikasi Google OAuth
package service

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
	"time"

	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

type authService struct {
	userRepo     repository.UserRepository
	authRepo     repository.AuthRepository
	tokenService *TokenService
	httpClient   *http.Client
}

// NewAuthService membuat implementasi AuthUsecase.
func NewAuthService(
	userRepo repository.UserRepository,
	authRepo repository.AuthRepository,
	tokenService *TokenService,
) usecase.AuthUsecase {
	return &authService{
		userRepo:     userRepo,
		authRepo:     authRepo,
		tokenService: tokenService,
		httpClient:   &http.Client{Timeout: 10 * time.Second},
	}
}

func (s *authService) verifyGoogleIDToken(ctx context.Context, idToken string) (*entity.GoogleUserInfo, error) {
	// Dukungan mock token HANYA untuk pengujian lokal / non-produksi
	if strings.HasPrefix(idToken, "mock-google-") {
		if strings.EqualFold(strings.TrimSpace(os.Getenv("APP_ENV")), "production") {
			return nil, appErrors.Unauthorized(appErrors.ErrCodeTokenInvalid, "mock Google token ditolak di lingkungan produksi")
		}
		subName := strings.TrimPrefix(idToken, "mock-google-")
		email := subName + "@example.com"
		name := "Pengguna " + subName
		if strings.Contains(subName, "@") {
			email = subName
			name = strings.Split(subName, "@")[0]
		}
		if subName == "owner" || subName == "pemilik" {
			email = "owner@tomugo.id"
			name = "Pemilik Toko"
		} else if subName == "kasir" || subName == "cashier" {
			email = "kasir@tomugo.id"
			name = "Kasir Toko"
		} else if subName == "pembeli" || subName == "buyer" {
			email = "pembeli@tomugo.id"
			name = "Pelanggan Pembeli"
		}
		seed := strings.ReplaceAll(name, " ", "+")
		picture := fmt.Sprintf("https://api.dicebear.com/9.x/notionists/png?seed=%s&backgroundColor=b6e3f4,c0aede,d1d4f9,ffdfbf,ffd5dc", seed)
		return &entity.GoogleUserInfo{
			Sub:           "google-sub-" + idToken,
			Email:         email,
			EmailVerified: "true",
			Name:          name,
			Picture:       picture,
		}, nil
	}

	url := fmt.Sprintf("https://oauth2.googleapis.com/tokeninfo?id_token=%s", idToken)
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return nil, fmt.Errorf("gagal membuat request verifikasi Google: %w", err)
	}

	resp, err := s.httpClient.Do(req)
	if err != nil {
		return nil, fmt.Errorf("gagal menghubungi Google OAuth API: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		bodyBytes, _ := io.ReadAll(resp.Body)
		logger.Warn("verifikasi Google token gagal", "status", resp.StatusCode, "body", string(bodyBytes))
		return nil, appErrors.Unauthorized(appErrors.ErrCodeTokenInvalid, "Google ID token tidak sah atau telah kadaluarsa")
	}

	var googleInfo entity.GoogleUserInfo
	if err := json.NewDecoder(resp.Body).Decode(&googleInfo); err != nil {
		return nil, fmt.Errorf("gagal mem-parsing payload Google: %w", err)
	}

	if googleInfo.Sub == "" || googleInfo.Email == "" {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeTokenInvalid, "informasi pengguna dari Google tidak lengkap")
	}

	return &googleInfo, nil
}

func (s *authService) GoogleLogin(
	ctx context.Context,
	req request.GoogleLoginRequest,
	userAgent, ipAddress string,
) (*response.AuthResponse, error) {
	googleUser, err := s.verifyGoogleIDToken(ctx, req.IDToken)
	if err != nil {
		return nil, err
	}

	// Tentukan peran pengguna secara dinamis sesuai aturan RBAC TOMUGO (3 Peran Resmi: Pemilik, Kasir, Pembeli):
	// 1. Evaluasi Pemilik (Owner): email mengandung mfajarninforutm, prefix owner@ / pemilik@, atau env OWNER_EMAILS
	cleanEmail := strings.ToLower(strings.TrimSpace(googleUser.Email))
	isOwner := strings.HasPrefix(cleanEmail, "owner@") ||
		strings.HasPrefix(cleanEmail, "pemilik@") ||
		strings.Contains(cleanEmail, "mfajarninforutm")

	ownerEmails := os.Getenv("OWNER_EMAILS")
	if !isOwner && ownerEmails != "" {
		for _, e := range strings.Split(ownerEmails, ",") {
			cleaned := strings.ToLower(strings.TrimSpace(e))
			if cleaned != "" && cleaned == cleanEmail {
				isOwner = true
				break
			}
		}
	}

	var isCashier bool
	var cashierActive bool = true

	// 2. Evaluasi Kasir: email resmi kasir (michaell.deverell@gmail.com, CASHIER_EMAILS), zakaria, prefix kasir@, atau terdaftar kasir di DB
	if !isOwner && (strings.EqualFold(cleanEmail, "michaell.deverell@gmail.com") ||
		strings.Contains(cleanEmail, "zakaria") ||
		strings.HasPrefix(cleanEmail, "kasir@")) {
		isCashier = true
	}

	cashierEmails := os.Getenv("CASHIER_EMAILS")
	if !isOwner && !isCashier && cashierEmails != "" {
		for _, e := range strings.Split(cashierEmails, ",") {
			cleaned := strings.ToLower(strings.TrimSpace(e))
			if cleaned != "" && cleaned == cleanEmail {
				isCashier = true
				break
			}
		}
	}

	// Evaluasi akun terdaftar via database lookup (CRUD Manajemen Kasir / Pengguna)
	existingUser, _ := s.userRepo.FindByEmail(ctx, cleanEmail)
	if existingUser != nil {
		if existingUser.Role == entity.RolePemilik {
			isOwner = true
		} else if existingUser.Role == entity.RoleKasir {
			isCashier = true
			cashierActive = existingUser.IsActive
		}
	}

	role := entity.RolePembeli
	if isOwner {
		role = entity.RolePemilik
	} else if isCashier {
		if !cashierActive {
			return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "akun kasir Anda dinonaktifkan oleh pemilik toko")
		}
		role = entity.RoleKasir
	} else {
		// Otomatis menjadi pembeli jika belum terdaftar kasir dan bukan pemilik
		role = entity.RolePembeli
	}

	// Avatar default: Gunakan foto Google jika ada, atau fallback ke avatar karakter DiceBear Notionists
	avatarURL := strings.TrimSpace(googleUser.Picture)
	if avatarURL == "" || strings.Contains(avatarURL, "ui-avatars.com") {
		seed := strings.TrimSpace(googleUser.Name)
		if seed == "" {
			seed = cleanEmail
		}
		avatarURL = fmt.Sprintf("https://api.dicebear.com/9.x/notionists/png?seed=%s&backgroundColor=b6e3f4,c0aede,d1d4f9,ffdfbf,ffd5dc", url.QueryEscape(seed))
	}

	newUser := &entity.User{
		GoogleID:  googleUser.Sub,
		Email:     googleUser.Email,
		Name:      googleUser.Name,
		AvatarURL: avatarURL,
		Role:      role,
		IsActive:  true,
	}

	user, err := s.userRepo.UpsertFromGoogle(ctx, newUser)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan data pengguna", err)
	}

	if !user.IsActive {
		return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "akun Anda dinonaktifkan, hubungi pemilik toko")
	}

	accessToken, err := s.tokenService.GenerateAccessToken(user)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal menerbitkan access token", err)
	}

	refreshToken, err := s.tokenService.GenerateRefreshToken()
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal membuat refresh token", err)
	}

	session := &entity.Session{
		UserID:       user.ID,
		RefreshToken: refreshToken,
		UserAgent:    userAgent,
		IPAddress:    ipAddress,
		IsRevoked:    false,
		ExpiresAt:    s.tokenService.GetRefreshExpiryTime(),
	}

	if err := s.authRepo.CreateSession(ctx, session); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan sesi login", err)
	}

	logger.Info("pengguna berhasil login via Google OAuth", "user_id", user.ID, "role", user.Role, "email", user.Email)

	return &response.AuthResponse{
		AccessToken:  accessToken,
		RefreshToken: refreshToken,
		ExpiresIn:    s.tokenService.GetAccessExpirySeconds(),
		User:         response.FromUserEntity(user),
	}, nil
}

func (s *authService) RefreshToken(
	ctx context.Context,
	req request.RefreshTokenRequest,
	userAgent, ipAddress string,
) (*response.AuthResponse, error) {
	session, err := s.authRepo.FindSessionByRefreshToken(ctx, req.RefreshToken)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencari sesi", err)
	}
	if session == nil {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeSessionNotFound, "sesi tidak ditemukan atau sudah tidak berlaku")
	}

	if session.IsRevoked {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeSessionRevoked, "sesi telah dicabut")
	}

	if time.Now().After(session.ExpiresAt) {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeTokenExpired, "refresh token telah kadaluarsa, silakan login ulang")
	}

	user, err := s.userRepo.FindByID(ctx, session.UserID)
	if err != nil || user == nil {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeUserNotFound, "pengguna tidak ditemukan")
	}

	if !user.IsActive {
		return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "akun dinonaktifkan")
	}

	// Revoke refresh token lama (refresh token rotation)
	_ = s.authRepo.RevokeSession(ctx, req.RefreshToken)

	// Buat access token & refresh token baru
	newAccessToken, err := s.tokenService.GenerateAccessToken(user)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal membuat access token baru", err)
	}

	newRefreshToken, err := s.tokenService.GenerateRefreshToken()
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal membuat refresh token baru", err)
	}

	newSession := &entity.Session{
		UserID:       user.ID,
		RefreshToken: newRefreshToken,
		UserAgent:    userAgent,
		IPAddress:    ipAddress,
		IsRevoked:    false,
		ExpiresAt:    s.tokenService.GetRefreshExpiryTime(),
	}

	if err := s.authRepo.CreateSession(ctx, newSession); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal menyimpan sesi baru", err)
	}

	return &response.AuthResponse{
		AccessToken:  newAccessToken,
		RefreshToken: newRefreshToken,
		ExpiresIn:    s.tokenService.GetAccessExpirySeconds(),
		User:         response.FromUserEntity(user),
	}, nil
}

func (s *authService) Logout(ctx context.Context, req request.LogoutRequest) error {
	if err := s.authRepo.RevokeSession(ctx, req.RefreshToken); err != nil {
		return appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal mencabut sesi logout", err)
	}
	return nil
}

func (s *authService) ValidateAccessToken(tokenString string) (*entity.User, error) {
	claims, err := s.tokenService.ValidateAccessToken(tokenString)
	if err != nil {
		return nil, appErrors.Unauthorized(appErrors.ErrCodeTokenInvalid, "token akses tidak sah atau kadaluarsa")
	}

	// Validasi langsung terhadap status aktif & peran terkini di database bila repository tersedia (mencegah stale JWT bypass).
	if s.userRepo != nil {
		liveUser, dbErr := s.userRepo.FindByID(context.Background(), claims.UserID)
		if dbErr != nil {
			return nil, appErrors.Unauthorized(appErrors.ErrCodeUnauthorized, "gagal memverifikasi status sesi pengguna")
		}
		if liveUser == nil {
			return nil, appErrors.Unauthorized(appErrors.ErrCodeUserNotFound, "akun pengguna sudah tidak terdaftar")
		}
		if !liveUser.IsActive {
			return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "akun Anda dinonaktifkan, hubungi pemilik toko")
		}
		return &entity.User{
			ID:    liveUser.ID,
			Role:  entity.NormalizeRole(liveUser.Role),
			Email: liveUser.Email,
		}, nil
	}

	return &entity.User{
		ID:    claims.UserID,
		Role:  entity.NormalizeRole(claims.Role),
		Email: claims.Email,
	}, nil
}
