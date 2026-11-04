// Struktur request autentikasi
package request

// GoogleLoginRequest adalah payload untuk autentikasi menggunakan Google Sign-In.
type GoogleLoginRequest struct {
	IDToken string `json:"id_token" binding:"required"`
}

// RefreshTokenRequest adalah payload untuk memperbarui access token.
type RefreshTokenRequest struct {
	RefreshToken string `json:"refresh_token" binding:"required"`
}

// LogoutRequest adalah payload untuk mencabut sesi pengguna.
type LogoutRequest struct {
	RefreshToken string `json:"refresh_token" binding:"required"`
}
