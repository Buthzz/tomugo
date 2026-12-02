// Kontrak use case pengiriman, ongkos kirim Biteship, dan booking resi (TMG-74)
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
)

// ShippingUsecase mendefinisikan operasi tarif ongkir, validasi kuotasi checkout, booking resi, dan webhook kurir.
type ShippingUsecase interface {
	CalculateRates(ctx context.Context, req request.CalculateShippingRatesRequest) (*response.CalculateShippingRatesResponse, error)
	ResolveCheckoutShipping(ctx context.Context, req request.CreateOrderRequest, totalWeightGram int) (*entity.RateQuote, int64, error)
	BookCourierShipment(ctx context.Context, orderID uuid.UUID, req request.BookCourierRequest) (*entity.Order, error)
	UpdateOrderWaybill(ctx context.Context, orderID uuid.UUID, req request.UpdateOrderWaybillRequest) (*entity.Order, error)
	HandleWebhook(ctx context.Context, rawBody []byte, signature string, payload request.BiteshipWebhookPayload) error
}
