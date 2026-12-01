// Response DTO untuk pemesanan online dan riwayat pesanan (TMG-58, TMG-59)
package response

import (
	"fmt"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// OrderItemResponse merepresentasikan format JSON untuk item barang dalam pesanan.
type OrderItemResponse struct {
	ID                 uuid.UUID `json:"id"`
	ProductID          uuid.UUID `json:"product_id"`
	ProductName        string    `json:"product_name"`
	ProductUnit        string    `json:"product_unit,omitempty"`
	Quantity           int       `json:"quantity"`
	UnitPrice          int64     `json:"unit_price"`
	Subtotal           int64     `json:"subtotal"`
	FormattedUnitPrice string    `json:"formatted_unit_price"`
	FormattedSubtotal  string    `json:"formatted_subtotal"`
}

// OrderResponse merepresentasikan format JSON detail lengkap pesanan online.
type OrderResponse struct {
	ID                    uuid.UUID           `json:"id"`
	OrderNumber           string              `json:"order_number"`
	BuyerID               uuid.UUID           `json:"buyer_id"`
	BuyerName             string              `json:"buyer_name,omitempty"`
	BuyerPhone            string              `json:"buyer_phone,omitempty"`
	BuyerEmail            string              `json:"buyer_email,omitempty"`
	Status                string              `json:"status"`
	StatusLabel           string              `json:"status_label"`
	DeliveryType          string              `json:"delivery_type"`
	DeliveryTypeLabel     string              `json:"delivery_type_label"`
	ShippingAddress       string              `json:"shipping_address"`
	DestinationPostalCode string              `json:"destination_postal_code,omitempty"`
	CourierCode           string              `json:"courier_code,omitempty"`
	CourierServiceCode    string              `json:"courier_service_code,omitempty"`
	CourierName           string              `json:"courier_name,omitempty"`
	RateQuoteID           string              `json:"rate_quote_id,omitempty"`
	WaybillNumber         string              `json:"waybill_number,omitempty"`
	WaybillStatusLabel    string              `json:"waybill_status_label"`
	ShippingStatus        string              `json:"shipping_status,omitempty"`
	Subtotal              int64               `json:"subtotal"`
	ShippingCost          int64               `json:"shipping_cost"`
	TotalAmount           int64               `json:"total_amount"`
	FormattedSubtotal     string              `json:"formatted_subtotal"`
	FormattedShipping     string              `json:"formatted_shipping"`
	FormattedTotal        string              `json:"formatted_total"`
	PaymentMethod         string              `json:"payment_method,omitempty"`
	PaymentRef            string              `json:"payment_ref,omitempty"`
	Notes                 string              `json:"notes,omitempty"`
	Items                 []OrderItemResponse `json:"items"`
	TotalItems            int                 `json:"total_items"`
	CreatedAt             time.Time           `json:"created_at"`
	UpdatedAt             time.Time           `json:"updated_at"`
}

// OrderSummaryResponse merepresentasikan format ringkas untuk riwayat belanja pembeli (PPL-14, PPL-15).
type OrderSummaryResponse struct {
	ID                 uuid.UUID `json:"id"`
	OrderNumber        string    `json:"order_number"`
	Status             string    `json:"status"`
	StatusLabel        string    `json:"status_label"`
	DeliveryType       string    `json:"delivery_type"`
	DeliveryTypeLabel  string    `json:"delivery_type_label"`
	CourierCode        string    `json:"courier_code,omitempty"`
	CourierName        string    `json:"courier_name,omitempty"`
	WaybillNumber      string    `json:"waybill_number,omitempty"`
	WaybillStatusLabel string    `json:"waybill_status_label"`
	TotalAmount        int64     `json:"total_amount"`
	FormattedTotal     string    `json:"formatted_total"`
	TotalItems         int       `json:"total_items"`
	FirstItemName      string    `json:"first_item_name,omitempty"`
	ItemPreviews       []string  `json:"item_previews,omitempty"`
	CreatedAt          time.Time `json:"created_at"`
}

// StoreOrderSummaryResponse merepresentasikan pesanan toko untuk Kasir dan pengantar desa (PPL-16, PPL-17).
type StoreOrderSummaryResponse struct {
	ID                 uuid.UUID `json:"id"`
	OrderNumber        string    `json:"order_number"`
	BuyerID            uuid.UUID `json:"buyer_id"`
	BuyerName          string    `json:"buyer_name"`
	BuyerPhone         string    `json:"buyer_phone,omitempty"`
	Status             string    `json:"status"`
	StatusLabel        string    `json:"status_label"`
	DeliveryType       string    `json:"delivery_type"`
	DeliveryTypeLabel  string    `json:"delivery_type_label"`
	ShippingAddress    string    `json:"shipping_address,omitempty"`
	CourierCode        string    `json:"courier_code,omitempty"`
	CourierName        string    `json:"courier_name,omitempty"`
	WaybillNumber      string    `json:"waybill_number,omitempty"`
	WaybillStatusLabel string    `json:"waybill_status_label"`
	TotalAmount        int64     `json:"total_amount"`
	FormattedTotal     string    `json:"formatted_total"`
	TotalItems         int       `json:"total_items"`
	ItemSummary        string    `json:"item_summary,omitempty"`
	Notes              string    `json:"notes,omitempty"`
	CreatedAt          time.Time `json:"created_at"`
	UpdatedAt          time.Time `json:"updated_at"`
}

// FromOrderEntityToResponse mengonversi domain entity Order ke DTO OrderResponse.
func FromOrderEntityToResponse(order *entity.Order) OrderResponse {
	items := make([]OrderItemResponse, len(order.Items))
	totalQuantity := 0
	for i, item := range order.Items {
		items[i] = OrderItemResponse{
			ID:                 item.ID,
			ProductID:          item.ProductID,
			ProductName:        item.ProductName,
			ProductUnit:        item.ProductUnit,
			Quantity:           item.Quantity,
			UnitPrice:          item.UnitPrice,
			Subtotal:           item.Subtotal,
			FormattedUnitPrice: FormatRupiah(item.UnitPrice),
			FormattedSubtotal:  FormatRupiah(item.Subtotal),
		}
		totalQuantity += item.Quantity
	}

	return OrderResponse{
		ID:                    order.ID,
		OrderNumber:           order.OrderNumber,
		BuyerID:               order.BuyerID,
		BuyerName:             order.BuyerName,
		BuyerPhone:            order.BuyerPhone,
		BuyerEmail:            order.BuyerEmail,
		Status:                string(order.Status),
		StatusLabel:           order.Status.StatusLabel(),
		DeliveryType:          string(order.DeliveryType),
		DeliveryTypeLabel:     order.DeliveryType.DeliveryTypeLabel(),
		ShippingAddress:       order.ShippingAddress,
		DestinationPostalCode: order.DestinationPostalCode,
		CourierCode:           order.CourierCode,
		CourierServiceCode:    order.CourierServiceCode,
		CourierName:           order.CourierName,
		RateQuoteID:           order.RateQuoteID,
		WaybillNumber:         order.WaybillNumber,
		WaybillStatusLabel:    resolveWaybillStatusLabel(order),
		ShippingStatus:        order.ShippingStatus,
		Subtotal:              order.Subtotal,
		ShippingCost:          order.ShippingCost,
		TotalAmount:           order.TotalAmount,
		FormattedSubtotal:     FormatRupiah(order.Subtotal),
		FormattedShipping:     FormatRupiah(order.ShippingCost),
		FormattedTotal:        FormatRupiah(order.TotalAmount),
		PaymentMethod:         order.PaymentMethod,
		PaymentRef:            order.PaymentRef,
		Notes:                 order.Notes,
		Items:                 items,
		TotalItems:            totalQuantity,
		CreatedAt:             order.CreatedAt,
		UpdatedAt:             order.UpdatedAt,
	}
}

func resolveWaybillStatusLabel(order *entity.Order) string {
	if order == nil || order.WaybillNumber == "" {
		return "Belum dikirim"
	}
	if order.Status == entity.OrderStatusDelivered {
		return "Sudah diterima"
	}
	return "Dikirim"
}

// FromOrderEntityToSummary mengonversi domain entity Order ke DTO OrderSummaryResponse untuk riwayat belanja pembeli.
func FromOrderEntityToSummary(order *entity.Order) OrderSummaryResponse {
	var previews []string
	firstName := ""
	totalQty := 0

	for i, it := range order.Items {
		totalQty += it.Quantity
		if i == 0 {
			firstName = it.ProductName
		}
		previews = append(previews, fmt.Sprintf("%s (%dx)", it.ProductName, it.Quantity))
	}

	return OrderSummaryResponse{
		ID:                 order.ID,
		OrderNumber:        order.OrderNumber,
		Status:             string(order.Status),
		StatusLabel:        order.Status.StatusLabel(),
		DeliveryType:       string(order.DeliveryType),
		DeliveryTypeLabel:  order.DeliveryType.DeliveryTypeLabel(),
		CourierCode:        order.CourierCode,
		CourierName:        order.CourierName,
		WaybillNumber:      order.WaybillNumber,
		WaybillStatusLabel: resolveWaybillStatusLabel(order),
		TotalAmount:        order.TotalAmount,
		FormattedTotal:     FormatRupiah(order.TotalAmount),
		TotalItems:         totalQty,
		FirstItemName:      firstName,
		ItemPreviews:       previews,
		CreatedAt:          order.CreatedAt,
	}
}

// FromOrderEntityToStoreSummary mengonversi domain entity Order ke DTO StoreOrderSummaryResponse untuk Kasir & Kurir Toko.
func FromOrderEntityToStoreSummary(order *entity.Order) StoreOrderSummaryResponse {
	totalQty := 0
	var itemParts []string
	for _, it := range order.Items {
		totalQty += it.Quantity
		itemParts = append(itemParts, fmt.Sprintf("%s x%d", it.ProductName, it.Quantity))
	}

	summaryStr := ""
	if len(itemParts) > 0 {
		if len(itemParts) <= 2 {
			summaryStr = fmt.Sprintf("%s", itemParts)
		} else {
			summaryStr = fmt.Sprintf("%s, %s (+%d barang lain)", itemParts[0], itemParts[1], len(itemParts)-2)
		}
	}

	return StoreOrderSummaryResponse{
		ID:                 order.ID,
		OrderNumber:        order.OrderNumber,
		BuyerID:            order.BuyerID,
		BuyerName:          order.BuyerName,
		BuyerPhone:         order.BuyerPhone,
		Status:             string(order.Status),
		StatusLabel:        order.Status.StatusLabel(),
		DeliveryType:       string(order.DeliveryType),
		DeliveryTypeLabel:  order.DeliveryType.DeliveryTypeLabel(),
		ShippingAddress:    order.ShippingAddress,
		CourierCode:        order.CourierCode,
		CourierName:        order.CourierName,
		WaybillNumber:      order.WaybillNumber,
		WaybillStatusLabel: resolveWaybillStatusLabel(order),
		TotalAmount:        order.TotalAmount,
		FormattedTotal:     FormatRupiah(order.TotalAmount),
		TotalItems:         totalQty,
		ItemSummary:        summaryStr,
		Notes:              order.Notes,
		CreatedAt:          order.CreatedAt,
		UpdatedAt:          order.UpdatedAt,
	}
}
