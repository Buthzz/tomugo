// Struktur request pengguna
package request

// UpdateProfileRequest adalah payload untuk memperbarui data diri pengguna.
type UpdateProfileRequest struct {
	Name      string `json:"name" binding:"omitempty,min=2,max=100"`
	Phone     string `json:"phone" binding:"omitempty,min=8,max=20"`
	AvatarURL string `json:"avatar_url" binding:"omitempty"`
}
