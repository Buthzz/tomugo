// Response DTO endpoint opsi pengiriman dan tarif ongkos kirim Biteship (TMG-74)
package response

// ShippingOptionResponse merepresentasikan satu opsi pengiriman yang dikirim ke aplikasi Flutter.
type ShippingOptionResponse struct {
	ID                 string `json:"id"`
	DeliveryType       string `json:"delivery_type"`
	Title              string `json:"title"`
	CourierName        string `json:"courier_name"`
	CourierServiceName string `json:"courier_service_name"`
	CourierCode        string `json:"courier_code"`
	CourierServiceCode string `json:"courier_service_code"`
	RateQuoteID        string `json:"rate_quote_id"`
	Duration           string `json:"duration"`
	Description        string `json:"description"`
	Price              int64  `json:"price"`
	Cost               int64  `json:"cost"`
	FormattedPrice     string `json:"formatted_price"`
	IsReachable        bool   `json:"is_reachable"`
	RequiresGPS        bool   `json:"requires_coordinates"`
}

// CalculateShippingRatesResponse membungkus seluruh opsi pengiriman beserta peringatan sandbox fallback bila ada.
type CalculateShippingRatesResponse struct {
	IsReachable      bool                     `json:"is_reachable"`
	IsInVillage      bool                     `json:"is_in_village"`
	OriginPostalCode string                   `json:"origin_postal_code"`
	TotalWeightGram  int                      `json:"total_weight_gram"`
	ShippingCost     int64                    `json:"shipping_cost"`
	Discount         int64                    `json:"discount"`
	OtherFee         int64                    `json:"other_fee"`
	IsFallback       bool                     `json:"is_fallback"`
	Notice           string                   `json:"notice,omitempty"`
	Options          []ShippingOptionResponse `json:"options"`
}
