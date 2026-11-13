// Response DTO untuk transaksi kasir (POS) dan nota pembayaran (PPL-09, PPL-10, PPL-11)
package response

import (
	"fmt"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// TransactionItemResponse merepresentasikan format JSON untuk item produk pada transaksi.
type TransactionItemResponse struct {
	ID          uuid.UUID `json:"id"`
	ProductID   uuid.UUID `json:"product_id"`
	ProductName string    `json:"product_name"`
	ProductUnit string    `json:"product_unit,omitempty"`
	Quantity    int       `json:"quantity"`
	UnitPrice   int64     `json:"unit_price"`
	Subtotal    int64     `json:"subtotal"`
}

// TransactionResponse merepresentasikan format JSON hasil transaksi kasir lengkap.
type TransactionResponse struct {
	ID            uuid.UUID                 `json:"id"`
	Code          string                    `json:"code"`
	CashierID     uuid.UUID                 `json:"cashier_id"`
	CashierName   string                    `json:"cashier_name"`
	TotalAmount   int64                     `json:"total_amount"`
	PaidAmount    int64                     `json:"paid_amount"`
	ChangeAmount  int64                     `json:"change_amount"`
	PaymentMethod string                    `json:"payment_method"`
	Status        string                    `json:"status"`
	Items         []TransactionItemResponse `json:"items"`
	CreatedAt     time.Time                 `json:"created_at"`
}

// ReceiptResponse merepresentasikan format data nota transaksi kasir siap cetak/tampil (PPL-11 / TMG-43).
type ReceiptResponse struct {
	StoreName       string              `json:"store_name"`
	StoreAddress    string              `json:"store_address"`
	Transaction     TransactionResponse `json:"transaction"`
	FormattedTotal  string              `json:"formatted_total"`
	FormattedPaid   string              `json:"formatted_paid"`
	FormattedChange string              `json:"formatted_change"`
}

// FormatRupiah memformat nilai integer Rupiah ke string tampilan (contoh: "Rp 35.000").
func FormatRupiah(amount int64) string {
	sign := ""
	if amount < 0 {
		sign = "-"
		amount = -amount
	}
	s := fmt.Sprintf("%d", amount)
	n := len(s)
	if n <= 3 {
		return fmt.Sprintf("Rp %s%s", sign, s)
	}

	var formatted []byte
	rem := n % 3
	if rem > 0 {
		formatted = append(formatted, s[:rem]...)
	}
	for i := rem; i < n; i += 3 {
		if len(formatted) > 0 {
			formatted = append(formatted, '.')
		}
		formatted = append(formatted, s[i:i+3]...)
	}
	return fmt.Sprintf("Rp %s%s", sign, string(formatted))
}

// ToTransactionResponse mengonversi domain entity Transaction ke DTO TransactionResponse.
func ToTransactionResponse(t *entity.Transaction) *TransactionResponse {
	if t == nil {
		return nil
	}

	items := make([]TransactionItemResponse, len(t.Items))
	for i, it := range t.Items {
		items[i] = TransactionItemResponse{
			ID:          it.ID,
			ProductID:   it.ProductID,
			ProductName: it.ProductName,
			ProductUnit: it.ProductUnit,
			Quantity:    it.Quantity,
			UnitPrice:   it.UnitPrice,
			Subtotal:    it.Subtotal,
		}
	}

	cashierName := t.CashierName
	if cashierName == "" {
		cashierName = "Kasir Toko"
	}

	return &TransactionResponse{
		ID:            t.ID,
		Code:          t.Code,
		CashierID:     t.CashierID,
		CashierName:   cashierName,
		TotalAmount:   t.TotalAmount,
		PaidAmount:    t.PaidAmount,
		ChangeAmount:  t.ChangeAmount,
		PaymentMethod: string(t.PaymentMethod),
		Status:        string(t.Status),
		Items:         items,
		CreatedAt:     t.CreatedAt,
	}
}

// ToReceiptResponse mengonversi Transaction ke struk nota lengkap.
func ToReceiptResponse(t *entity.Transaction) *ReceiptResponse {
	txRes := ToTransactionResponse(t)
	if txRes == nil {
		return nil
	}

	return &ReceiptResponse{
		StoreName:       "TOMUGO",
		StoreAddress:    "Jl. Raya Telang, Kamal, Bangkalan, Madura",
		Transaction:     *txRes,
		FormattedTotal:  FormatRupiah(t.TotalAmount),
		FormattedPaid:   FormatRupiah(t.PaidAmount),
		FormattedChange: FormatRupiah(t.ChangeAmount),
	}
}

// ToTransactionResponseList mengonversi slice Transaction ke slice DTO TransactionResponse.
func ToTransactionResponseList(list []entity.Transaction) []TransactionResponse {
	result := make([]TransactionResponse, len(list))
	for i, t := range list {
		res := ToTransactionResponse(&t)
		if res != nil {
			result[i] = *res
		}
	}
	return result
}
