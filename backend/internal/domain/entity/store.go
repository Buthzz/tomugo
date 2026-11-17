// Entitas informasi dan pengaturan toko TOMUGO
package entity

import "time"

// StoreSettings merepresentasikan data profil dan operasional toko.
type StoreSettings struct {
	ID             string    `json:"id"`
	Name           string    `json:"name"`
	Address        string    `json:"address"`
	Phone          string    `json:"phone"`
	OperatingHours string    `json:"operating_hours"`
	Description    string    `json:"description"`
	LogoURL        string    `json:"logo_url"`
	UpdatedAt      time.Time `json:"updated_at"`
}
