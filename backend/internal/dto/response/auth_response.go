// Struktur response autentikasi
package response

// AuthResponse adalah payload respons berhasil login atau refresh token.
type AuthResponse struct {
	AccessToken  string       `json:"access_token"`
	RefreshToken string       `json:"refresh_token"`
	ExpiresIn    int          `json:"expires_in"` // detik
	User         UserResponse `json:"user"`
}
