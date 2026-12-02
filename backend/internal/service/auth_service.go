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

// containsEmailInEnv memeriksa apakah email (huruf kecil) ada di daftar CSV pada variabel env.
func containsEmailInEnv(envKey, cleanEmail string) bool {
	raw := os.Getenv(envKey)
	if raw == "" {
		return false
	}
	for _, entry := range strings.Split(raw, ",") {
		if cleaned := strings.ToLower(strings.TrimSpace(entry)); cleaned != "" && cleaned == cleanEmail {
			return true
		}
	}
	return false
}

// isPrimaryOwnerEmail memastikan akun pemilik utama selalu dipertahankan sebagai pemilik toko.
func isPrimaryOwnerEmail(cleanEmail string) bool {
	return strings.EqualFold(cleanEmail, "mfajarninforutm@gmail.com")
}

// resolveInitialGoogleRole menentukan peran default saat akun Google pertama kali mendaftar ke DB.
// Semua email sembarangan yang belum memiliki peran di konfigurasi otomatis mendapat peran pembeli.
func resolveInitialGoogleRole(cleanEmail string) entity.UserRole {
	if isPrimaryOwnerEmail(cleanEmail) ||
		strings.HasPrefix(cleanEmail, "owner@") ||
		strings.HasPrefix(cleanEmail, "pemilik@") ||
		strings.Contains(cleanEmail, "mfajarninforutm") ||
		containsEmailInEnv("OWNER_EMAILS", cleanEmail) {
		return entity.RolePemilik
	}
	if strings.EqualFold(cleanEmail, "michaell.deverell@gmail.com") ||
		strings.HasPrefix(cleanEmail, "kasir@") ||
		containsEmailInEnv("CASHIER_EMAILS", cleanEmail) {
		return entity.RoleKasir
	}
	return entity.RolePembeli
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

	// Prioritaskan peran dan status yang sudah tersimpan di database agar assignment dari Pemilik Toko selalu persisten.
	// Jika email belum terdaftar di database, peran ditentukan dari env bootstrap atau otomatis 'pembeli'.
	cleanEmail := strings.ToLower(strings.TrimSpace(googleUser.Email))
	existingUser, err := s.userRepo.FindByEmail(ctx, cleanEmail)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeDatabaseError, "gagal memeriksa akun pengguna", err)
	}

	var role entity.UserRole
	isActive := true
	if existingUser != nil {
		if !existingUser.IsActive {
			return nil, appErrors.Forbidden(appErrors.ErrCodeForbidden, "akun Anda dinonaktifkan oleh pemilik toko")
		}
		role = entity.NormalizeRole(existingUser.Role)
		if role == "" {
			role = entity.RolePembeli
		}
		if isPrimaryOwnerEmail(cleanEmail) {
			role = entity.RolePemilik
		}
	} else {
		role = resolveInitialGoogleRole(cleanEmail)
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
		Email:     cleanEmail,
		Name:      googleUser.Name,
		AvatarURL: avatarURL,
		Role:      role,
		IsActive:  isActive,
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
