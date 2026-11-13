// Entitas pengguna
package entity

import (
	"strings"
	"time"

	"github.com/google/uuid"
)

// UserRole adalah peran resmi pengguna dalam sistem Tomugo (Pemilik, Kasir, Pembeli).
type UserRole string

const (
	RolePemilik UserRole = "pemilik"
	RoleKasir   UserRole = "kasir"
	RolePembeli UserRole = "pembeli"

	// Alias kompatibilitas
	RoleOwner   UserRole = "pemilik"
	RoleCashier UserRole = "kasir"
	RoleBuyer   UserRole = "pembeli"
)

// NormalizeRole menormalkan representasi string atau alias peran ke peran resmi sistem.
func NormalizeRole(r UserRole) UserRole {
	switch strings.ToLower(string(r)) {
	case "pemilik", "owner":
		return RolePemilik
	case "kasir", "cashier":
		return RoleKasir
	case "pembeli", "buyer":
		return RolePembeli
	default:
		return r
	}
}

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
