// Request DTO untuk transaksi kasir (POS) (TMG-38, TMG-39)
package request

import (
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// TransactionItemInput adalah input item produk dalam transaksi kasir.
type TransactionItemInput struct {
	ProductID uuid.UUID `json:"product_id" binding:"required"`
	Quantity  int       `json:"quantity" binding:"required,gt=0"`
}

// CreateTransactionRequest adalah payload input untuk checkout transaksi kasir POS.
type CreateTransactionRequest struct {
	Items         []TransactionItemInput `json:"items" binding:"required,min=1,dive"`
	PaidAmount    int64                  `json:"paid_amount" binding:"required,gte=0"`
	PaymentMethod entity.PaymentMethod   `json:"payment_method,omitempty"`
}

// TransactionFilter adalah parameter filter dan paginasi riwayat transaksi kasir.
type TransactionFilter struct {
	CashierID *uuid.UUID
	Status    *entity.TransactionStatus
	StartDate *time.Time
	EndDate   *time.Time
	Page      int
	Limit     int
}
