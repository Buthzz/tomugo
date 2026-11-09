// Entitas pengguna
package entity

import (
	"time"

	"github.com/google/uuid"
)

// UserRole adalah peran pengguna dalam sistem Tomugo (Owner, Kasir, Buyer).
type UserRole string

const (
	RoleOwner   UserRole = "owner"
	RoleKasir   UserRole = "kasir"
	RoleBuyer   UserRole = "buyer"
	RolePembeli UserRole = "buyer" // Alias kompatibilitas
)

// User merepresentasikan entitas pengguna yang terdaftar melalui Google OAuth.
type User struct {
	ID        uuid.UUID `json:"id"`
	GoogleID  string    `json:"google_id"`
	Email     string    `json:"email"`
	Name      string    `json:"name"`
	AvatarURL string    `json:"avatar_url"`
	Phone     string    `json:"phone,omitempty"`
	Role      UserRole  `json:"role"`
	IsActive  bool      `json:"is_active"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}
