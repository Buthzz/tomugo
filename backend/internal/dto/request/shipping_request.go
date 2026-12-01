// Request DTO endpoint pengiriman & kalkulasi ongkos kirim Biteship (TMG-74)
package request

import "github.com/google/uuid"

// ShippingRateItemRequest merepresentasikan barang yang akan dihitung tarif/dimensinya.
type ShippingRateItemRequest struct {
	ProductID uuid.UUID `json:"product_id" binding:"required"`
	Quantity  int       `json:"quantity" binding:"required,min=1"`
}

// CalculateShippingRatesRequest mendefinisikan payload POST /api/v1/shipping/rates.
type CalculateShippingRatesRequest struct {
	DeliveryType          string                    `json:"delivery_type"`
	DestinationAddress    string                    `json:"destination_address"`
	DestinationDistrict   string                    `json:"destination_district"`
	DestinationPostalCode string                    `json:"destination_postal_code"`
	DestinationLatitude   float64                   `json:"destination_latitude"`
	DestinationLongitude  float64                   `json:"destination_longitude"`
	Couriers              string                    `json:"couriers"`
	Items                 []ShippingRateItemRequest `json:"items" binding:"required,min=1,dive"`
}

// BookCourierRequest mendefinisikan payload opsional kasir saat membooking resi pengiriman kurir luar desa.
type BookCourierRequest struct {
	CourierCode        string `json:"courier_code"`
	CourierServiceCode string `json:"courier_service_code"`
	OrderNote          string `json:"order_note"`
}

// UpdateOrderWaybillRequest adalah payload Kasir/Owner untuk mencatat atau mengubah nomor resi manual (TMG-78 / PPL-24).
type UpdateOrderWaybillRequest struct {
	WaybillNumber string `json:"waybill_number" binding:"required"`
	CourierName   string `json:"courier_name"`
	CourierCode   string `json:"courier_code"`
	Notes         string `json:"notes"`
}

// BiteshipWebhookPayload mendefinisikan notifikasi webhook status/penyesuaian harga dari Biteship.
type BiteshipWebhookPayload struct {
	Event             string  `json:"event"`
	BiteshipOrderID   string  `json:"order_id"`
	OrderReferenceID  string  `json:"order_reference_id"`
	Status            string  `json:"status"`
	CourierWaybillID  string  `json:"courier_waybill_id"`
	CourierCompany    string  `json:"courier_company"`
	CourierType       string  `json:"courier_type"`
	Price             int64   `json:"price"`
	UpdatedPrice      int64   `json:"updated_price"`
	CashOnDeliveryFee float64 `json:"cash_on_delivery_fee"`
}
