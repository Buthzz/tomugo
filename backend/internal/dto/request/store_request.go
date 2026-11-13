// DTO Request pengaturan toko
package request

// UpdateStoreRequest adalah payload pembaruan informasi toko oleh pemilik.
type UpdateStoreRequest struct {
	Name           string `json:"name" binding:"omitempty,min=2,max=100"`
	Address        string `json:"address" binding:"omitempty,max=255"`
	Phone          string `json:"phone" binding:"omitempty,max=25"`
	OperatingHours string `json:"operating_hours" binding:"omitempty,max=100"`
	Description    string `json:"description" binding:"omitempty,max=500"`
	LogoURL        string `json:"logo_url" binding:"omitempty"`
}
