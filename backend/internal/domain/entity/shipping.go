// Entitas domain pengiriman, tarif Biteship, dan aturan anti-out-of-order webhook (TMG-74)
package entity

import (
	"strings"
	"time"
)

// DefaultOriginPostalCode adalah kode pos bawaan toko TOMUGO di Desa Telang, Bangkalan.
const DefaultOriginPostalCode = "69112"

// shippingStatusWeights memetakan status Biteship ke bobot numerik monoton untuk mencegah webhook basi menimpa status baru.
var shippingStatusWeights = map[string]int{
	"confirmed":         1,
	"allocated":         2,
	"picking_up":        3,
	"picked":            4,
	"dropping_off":      5,
	"delivered":         6,
	"returned":          7,
	"cancelled":         7,
	"rejected":          7,
	"courier_not_found": 2,
}

// ShippingStatusWeight mengembalikan bobot numerik status pengiriman (0 jika belum dikenal).
func ShippingStatusWeight(status string) int {
	normalized := strings.ToLower(strings.TrimSpace(status))
	if w, ok := shippingStatusWeights[normalized]; ok {
		return w
	}
	return 0
}

// CanAdvanceShippingStatus memastikan webhook pengiriman tidak mundur (out-of-order protection).
func CanAdvanceShippingStatus(currentWeight int, incomingStatus string) (int, bool) {
	nextWeight := ShippingStatusWeight(incomingStatus)
	if nextWeight == 0 {
		return currentWeight, false
	}
	if nextWeight < currentWeight {
		return currentWeight, false
	}
	return nextWeight, true
}

// RequiresCoordinatesService memeriksa apakah layanan kurir membutuhkan koordinat GPS non-zero.
func RequiresCoordinatesService(serviceCode string) bool {
	s := strings.ToLower(strings.TrimSpace(serviceCode))
	return strings.Contains(s, "instant") || strings.Contains(s, "same_day") || strings.Contains(s, "sameday")
}

// IsInStoreVillage memeriksa apakah tujuan masih berada dalam satu desa dengan toko (kode pos sama atau wilayah Telang/Kamal).
func IsInStoreVillage(originPostal, destPostal, destDistrict, destAddress string) bool {
	orig := strings.TrimSpace(originPostal)
	if orig == "" {
		orig = DefaultOriginPostalCode
	}
	postal := strings.TrimSpace(destPostal)
	if postal != "" {
		return postal == orig
	}

	combined := strings.ToLower(strings.TrimSpace(destDistrict + " " + destAddress))
	return strings.Contains(combined, "telang") || strings.Contains(combined, "desa toko")
}

// RateQuote menyimpan kuotasi tarif terverifikasi di sisi server untuk mencegah price spoofing saat checkout.
type RateQuote struct {
	QuoteID               string    `json:"quote_id"`
	DeliveryType          string    `json:"delivery_type"`
	CourierCode           string    `json:"courier_code"`
	CourierServiceCode    string    `json:"courier_service_code"`
	CourierName           string    `json:"courier_name"`
	ServiceName           string    `json:"service_name"`
	Duration              string    `json:"duration"`
	Description           string    `json:"description"`
	Price                 int64     `json:"price"`
	OriginPostalCode      string    `json:"origin_postal_code"`
	DestinationPostalCode string    `json:"destination_postal_code"`
	TotalWeightGram       int       `json:"total_weight_gram"`
	RequiresCoordinates   bool      `json:"requires_coordinates"`
	ExpiresAt             time.Time `json:"expires_at"`
}
