// Struktur payload request manajemen kasir
package request

// CreateCashierRequest adalah payload untuk membuat akun kasir baru oleh Pemilik.
type CreateCashierRequest struct {
	Name  string `json:"name" binding:"required,min=2,max=100"`
	Email string `json:"email" binding:"required,email"`
	Phone string `json:"phone" binding:"omitempty,min=8,max=20"`
}

// UpdateCashierRequest adalah payload untuk memperbarui data akun kasir oleh Pemilik.
type UpdateCashierRequest struct {
	Name  string `json:"name" binding:"required,min=2,max=100"`
	Email string `json:"email" binding:"required,email"`
	Phone string `json:"phone" binding:"omitempty,min=8,max=20"`
}

// SetCashierStatusRequest adalah payload untuk mengubah status aktif akun kasir.
type SetCashierStatusRequest struct {
	IsActive *bool `json:"is_active" binding:"required"`
}
