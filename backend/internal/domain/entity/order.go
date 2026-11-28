// Entitas pesanan online (Ecommerce) dan item pesanan TOMUGO (Toko Muttoyah Go)
package entity

import (
	"time"

	"github.com/google/uuid"
)

// OrderStatus mendefinisikan status siklus pesanan belanja online.
type OrderStatus string

const (
	OrderStatusPendingPayment OrderStatus = "pending_payment"
	OrderStatusPaid           OrderStatus = "paid"
	OrderStatusProcessing     OrderStatus = "processing"
	OrderStatusShipped        OrderStatus = "shipped"
	OrderStatusDelivered      OrderStatus = "delivered"
	OrderStatusCancelled      OrderStatus = "cancelled"
)

// StatusLabel mengembalikan label status pesanan dalam Bahasa Indonesia untuk antarmuka pengguna.
func (s OrderStatus) StatusLabel() string {
	switch s {
	case OrderStatusPendingPayment:
		return "Menunggu Pembayaran"
	case OrderStatusPaid:
		return "Pembayaran Diterima"
	case OrderStatusProcessing:
		return "Sedang Diproses"
	case OrderStatusShipped:
		return "Sedang Diantar"
	case OrderStatusDelivered:
		return "Pesanan Selesai"
	case OrderStatusCancelled:
		return "Dibatalkan"
	default:
		return string(s)
	}
}

// CanTransitionTo memvalidasi apakah perpindahan status diizinkan berdasarkan state machine TMG-63 dan peran pengguna.
func (s OrderStatus) CanTransitionTo(next OrderStatus, role UserRole) bool {
	// Status yang sama tidak perlu diubah ulang
	if s == next {
		return false
	}

	switch s {
	case OrderStatusPendingPayment:
		// Pembeli atau sistem dapat membatalkan sebelum pembayaran
		if next == OrderStatusCancelled {
			return true
		}
		// Sistem webhook atau Kasir/Owner dapat menandai pembayaran diterima
		if next == OrderStatusPaid {
			return true
		}
	case OrderStatusPaid:
		// Kasir atau Owner dapat memproses pesanan
		if next == OrderStatusProcessing && (role == RoleCashier || role == RoleOwner) {
			return true
		}
		// Kasir atau Owner dapat membatalkan pesanan (force majeure / stok rusak)
		if next == OrderStatusCancelled && (role == RoleCashier || role == RoleOwner) {
			return true
		}
	case OrderStatusProcessing:
		// Kasir atau Owner dapat menandai pesanan telah dikirim / siap diantar
		if next == OrderStatusShipped && (role == RoleCashier || role == RoleOwner) {
			return true
		}
		// Kasir atau Owner dapat membatalkan jika terjadi kendala pengantaran tak terduga
		if next == OrderStatusCancelled && (role == RoleCashier || role == RoleOwner) {
			return true
		}
	case OrderStatusShipped:
		// Kasir, Owner, atau Pembeli (konfirmasi penerimaan barang) dapat menyelesaikan pesanan
		if next == OrderStatusDelivered {
			return true
		}
	case OrderStatusDelivered, OrderStatusCancelled:
		// Status terminal tidak dapat bertransisi ke status lain manapun
		return false
	}

	return false
}

// IsTerminal menentukan apakah status pesanan berada pada fase akhir (tidak dapat diubah lagi).
func (s OrderStatus) IsTerminal() bool {
	return s == OrderStatusDelivered || s == OrderStatusCancelled
}

// DeliveryType mendefinisikan metode pengambilan atau pengantaran belanja.
type DeliveryType string

const (
	DeliveryTypePickup        DeliveryType = "pickup"
	DeliveryTypeStoreDelivery DeliveryType = "store_delivery"
	DeliveryTypeCourier       DeliveryType = "courier"
)

// DeliveryTypeLabel mengembalikan label teks metode pengantaran.
func (d DeliveryType) DeliveryTypeLabel() string {
	switch d {
	case DeliveryTypePickup:
		return "Ambil di Toko"
	case DeliveryTypeStoreDelivery:
		return "Antar Kurir Toko (Satu Desa)"
	case DeliveryTypeCourier:
		return "Kurir Ekspedisi"
	default:
		return string(d)
	}
}

// Order merepresentasikan data header pesanan belanja online konsumen.
type Order struct {
	ID                    uuid.UUID    `json:"id"`
	OrderNumber           string       `json:"order_number"`
	BuyerID               uuid.UUID    `json:"buyer_id"`
	BuyerName             string       `json:"buyer_name,omitempty"`
	BuyerPhone            string       `json:"buyer_phone,omitempty"`
	BuyerEmail            string       `json:"buyer_email,omitempty"`
	Status                OrderStatus  `json:"status"`
	DeliveryType          DeliveryType `json:"delivery_type"`
	ShippingAddress       string       `json:"shipping_address"`
	DestinationPostalCode string       `json:"destination_postal_code,omitempty"`
	DestinationDistrict   string       `json:"destination_district,omitempty"`
	DestinationLatitude   float64      `json:"destination_latitude,omitempty"`
	DestinationLongitude  float64      `json:"destination_longitude,omitempty"`
	CourierCode           string       `json:"courier_code,omitempty"`
	CourierServiceCode    string       `json:"courier_service_code,omitempty"`
	CourierName           string       `json:"courier_name,omitempty"`
	RateQuoteID           string       `json:"rate_quote_id,omitempty"`
	WaybillNumber         string       `json:"waybill_number,omitempty"`
	BiteshipOrderID       string       `json:"biteship_order_id,omitempty"`
	ShippingStatus        string       `json:"shipping_status,omitempty"`
	ShippingStatusWeight  int          `json:"shipping_status_weight,omitempty"`
	ActualShippingCost    int64        `json:"actual_shipping_cost,omitempty"`
	ShippingCostDiff      int64        `json:"shipping_cost_diff,omitempty"`
	Subtotal              int64        `json:"subtotal"`
	ShippingCost          int64        `json:"shipping_cost"`
	TotalAmount           int64        `json:"total_amount"`
	PaymentMethod         string       `json:"payment_method"`
	PaymentRef            string       `json:"payment_ref"`
	Notes                 string       `json:"notes"`
	Items                 []OrderItem  `json:"items,omitempty"`
	CreatedAt             time.Time    `json:"created_at"`
	UpdatedAt             time.Time    `json:"updated_at"`
}

// OrderItem merepresentasikan satu baris barang dalam pesanan online.
type OrderItem struct {
	ID                uuid.UUID `json:"id"`
	OrderID           uuid.UUID `json:"order_id"`
	ProductID         uuid.UUID `json:"product_id"`
	ProductName       string    `json:"product_name,omitempty"`
	ProductUnit       string    `json:"product_unit,omitempty"`
	Quantity          int       `json:"quantity"`
	UnitPrice         int64     `json:"unit_price"`
	CostPriceSnapshot int64     `json:"-"` // HPP historis saat pesanan dibuat (khusus Owner)
	Subtotal          int64     `json:"subtotal"`
}
