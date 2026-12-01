// Request DTO untuk pemesanan online dan manajemen status pesanan (TMG-58, TMG-59)
package request

import (
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// OrderItemInput merepresentasikan satu baris barang saat konsumen checkout pesanan.
type OrderItemInput struct {
	ProductID uuid.UUID `json:"product_id" binding:"required"`
	Quantity  int       `json:"quantity" binding:"required,gt=0"`
}

// CreateOrderRequest adalah payload pembuatan pesanan daring baru oleh konsumen.
type CreateOrderRequest struct {
	Items                 []OrderItemInput    `json:"items" binding:"required,min=1,dive"`
	DeliveryType          entity.DeliveryType `json:"delivery_type" binding:"required,oneof=pickup store_delivery courier"`
	BuyerName             string              `json:"buyer_name"`
	BuyerPhone            string              `json:"buyer_phone"`
	PaymentMethod         string              `json:"payment_method"`
	ShippingAddress       string              `json:"shipping_address"`
	DestinationPostalCode string              `json:"destination_postal_code"`
	DestinationDistrict   string              `json:"destination_district"`
	DestinationLatitude   float64             `json:"destination_latitude"`
	DestinationLongitude  float64             `json:"destination_longitude"`
	CourierCode           string              `json:"courier_code"`
	CourierServiceCode    string              `json:"courier_service_code"`
	RateQuoteID           string              `json:"rate_quote_id"`
	ClientShippingCost    *int64              `json:"shipping_cost"`
	Notes                 string              `json:"notes"`
}

// OrderFilter adalah parameter filter untuk riwayat pesanan milik pembeli (PPL-14, PPL-15).
type OrderFilter struct {
	Status *entity.OrderStatus `form:"status"`
	Page   int                 `form:"page,default=1"`
	Limit  int                 `form:"limit,default=10"`
}

// StoreOrderFilter adalah parameter filter untuk daftar pesanan toko bagi Kasir & Owner (PPL-16, PPL-17).
type StoreOrderFilter struct {
	Status       *entity.OrderStatus  `form:"status"`
	DeliveryType *entity.DeliveryType `form:"delivery_type"`
	DeliveryOnly *bool                `form:"delivery_only"` // Filter khusus pesanan perlu diantar (store_delivery aktif)
	Search       string               `form:"search"`        // Pencarian berdasarkan nomor pesanan atau nama pembeli
	Page         int                  `form:"page,default=1"`
	Limit        int                  `form:"limit,default=10"`
}

// UpdateOrderStatusRequest adalah payload pembaruan status pesanan oleh Kasir atau Owner (PPL-16, PPL-17).
type UpdateOrderStatusRequest struct {
	Status entity.OrderStatus `json:"status" binding:"required,oneof=paid processing shipped delivered cancelled"`
	Notes  string             `json:"notes"`
}
