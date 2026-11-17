// DTO Response pengaturan toko
package response

import (
	"time"
	"tomugo/backend/internal/domain/entity"
)

// StoreResponse adalah respons data informasi toko untuk konsumsi klien.
type StoreResponse struct {
	ID             string `json:"id"`
	Name           string `json:"name"`
	Address        string `json:"address"`
	Phone          string `json:"phone"`
	OperatingHours string `json:"operating_hours"`
	Description    string `json:"description"`
	LogoURL        string `json:"logo_url"`
	UpdatedAt      string `json:"updated_at"`
}

// FromStoreEntity mengonversi entity.StoreSettings menjadi StoreResponse.
func FromStoreEntity(s *entity.StoreSettings) StoreResponse {
	if s == nil {
		return StoreResponse{}
	}
	return StoreResponse{
		ID:             s.ID,
		Name:           s.Name,
		Address:        s.Address,
		Phone:          s.Phone,
		OperatingHours: s.OperatingHours,
		Description:    s.Description,
		LogoURL:        s.LogoURL,
		UpdatedAt:      s.UpdatedAt.Format(time.RFC3339),
	}
}
