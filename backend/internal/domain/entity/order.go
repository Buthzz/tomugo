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

// DeliveryType mendefinisikan metode pengambilan atau pengantaran belanja.
type DeliveryType string

const (
	DeliveryTypePickup        DeliveryType = "pickup"
	DeliveryTypeStoreDelivery DeliveryType = "store_delivery"
	DeliveryTypeCourier       DeliveryType = "courier"
)

// Order merepresentasikan data header pesanan belanja online konsumen.
type Order struct {
	ID              uuid.UUID    `json:"id"`
	OrderNumber     string       `json:"order_number"`
	BuyerID         uuid.UUID    `json:"buyer_id"`
	BuyerName       string       `json:"buyer_name,omitempty"`
	Status          OrderStatus  `json:"status"`
	DeliveryType    DeliveryType `json:"delivery_type"`
	ShippingAddress string       `json:"shipping_address"`
	Subtotal        int64        `json:"subtotal"`
	ShippingCost    int64        `json:"shipping_cost"`
	TotalAmount     int64        `json:"total_amount"`
	PaymentMethod   string       `json:"payment_method"`
	PaymentRef      string       `json:"payment_ref"`
	Notes           string       `json:"notes"`
	Items           []OrderItem  `json:"items,omitempty"`
	CreatedAt       time.Time    `json:"created_at"`
	UpdatedAt       time.Time    `json:"updated_at"`
}

// OrderItem merepresentasikan satu baris barang dalam pesanan online.
type OrderItem struct {
	ID          uuid.UUID `json:"id"`
	OrderID     uuid.UUID `json:"order_id"`
	ProductID   uuid.UUID `json:"product_id"`
	ProductName string    `json:"product_name,omitempty"`
	ProductUnit string    `json:"product_unit,omitempty"`
	Quantity    int       `json:"quantity"`
	UnitPrice   int64     `json:"unit_price"`
	Subtotal    int64     `json:"subtotal"`
}
