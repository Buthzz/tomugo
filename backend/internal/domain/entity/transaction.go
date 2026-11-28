// Entitas transaksi kasir (POS) dan item transaksi (TMG-38, TMG-39)
package entity

import (
	"errors"
	"time"

	"github.com/google/uuid"
)

var (
	// ErrEmptyCart terjadi saat request transaksi kasir tidak memiliki item belanja
	ErrEmptyCart = errors.New("keranjang belanja transaksi kasir tidak boleh kosong")
	// ErrInsufficientPayment terjadi saat uang yang dibayarkan kasir kurang dari total belanja
	ErrInsufficientPayment = errors.New("uang yang diterima kurang dari total belanja")
	// ErrTransactionNotFound terjadi saat data transaksi kasir tidak ditemukan
	ErrTransactionNotFound = errors.New("data transaksi kasir tidak ditemukan")
)

// PaymentMethod mendefinisikan metode pembayaran transaksi kasir/online.
type PaymentMethod string

const (
	PaymentMethodCash     PaymentMethod = "cash"
	PaymentMethodOnline   PaymentMethod = "online"
	PaymentMethodQRIS     PaymentMethod = "qris"
	PaymentMethodTransfer PaymentMethod = "transfer"
)

// IsValid memvalidasi nilai metode pembayaran sesuai ENUM PostgreSQL.
func (p PaymentMethod) IsValid() bool {
	switch p {
	case PaymentMethodCash, PaymentMethodOnline, PaymentMethodQRIS, PaymentMethodTransfer:
		return true
	default:
		return false
	}
}

// TransactionStatus mendefinisikan status siklus transaksi kasir.
type TransactionStatus string

const (
	TransactionStatusPending   TransactionStatus = "pending"
	TransactionStatusCompleted TransactionStatus = "completed"
	TransactionStatusCancelled TransactionStatus = "cancelled"
)

// IsValid memvalidasi status transaksi sesuai ENUM PostgreSQL.
func (s TransactionStatus) IsValid() bool {
	switch s {
	case TransactionStatusPending, TransactionStatusCompleted, TransactionStatusCancelled:
		return true
	default:
		return false
	}
}

// TransactionItem merepresentasikan satu baris item produk dalam transaksi kasir.
type TransactionItem struct {
	ID                uuid.UUID `json:"id"`
	TransactionID     uuid.UUID `json:"transaction_id"`
	ProductID         uuid.UUID `json:"product_id"`
	ProductName       string    `json:"product_name,omitempty"`
	ProductUnit       string    `json:"product_unit,omitempty"`
	Quantity          int       `json:"quantity"`
	UnitPrice         int64     `json:"unit_price"` // Nilai Rupiah bilangan bulat (tanpa float)
	CostPriceSnapshot int64     `json:"-"`          // HPP historis saat transaksi dibuat (rahasia Owner)
	Subtotal          int64     `json:"subtotal"`   // Quantity * UnitPrice
}

// Transaction merepresentasikan entitas transaksi kasir lengkap dengan total dan kembalian otomatis.
type Transaction struct {
	ID            uuid.UUID         `json:"id"`
	Code          string            `json:"code"`
	CashierID     uuid.UUID         `json:"cashier_id"`
	CashierName   string            `json:"cashier_name,omitempty"`
	TotalAmount   int64             `json:"total_amount"`  // Total belanja dalam Rupiah bulat
	PaidAmount    int64             `json:"paid_amount"`   // Uang diterima dalam Rupiah bulat
	ChangeAmount  int64             `json:"change_amount"` // Kembalian = PaidAmount - TotalAmount
	PaymentMethod PaymentMethod     `json:"payment_method"`
	Status        TransactionStatus `json:"status"`
	Items         []TransactionItem `json:"items,omitempty"`
	CreatedAt     time.Time         `json:"created_at"`
	UpdatedAt     time.Time         `json:"updated_at"`
}

// CalculateTotals menghitung total seluruh item transaksi, memvalidasi uang bayar, dan menghitung kembalian.
func (t *Transaction) CalculateTotals() error {
	if len(t.Items) == 0 {
		return ErrEmptyCart
	}

	var sum int64 = 0
	for i := range t.Items {
		item := &t.Items[i]
		if item.Quantity <= 0 {
			return ErrInvalidQuantity
		}
		item.Subtotal = int64(item.Quantity) * item.UnitPrice
		sum += item.Subtotal
	}

	t.TotalAmount = sum
	if t.PaidAmount < t.TotalAmount {
		return ErrInsufficientPayment
	}

	t.ChangeAmount = t.PaidAmount - t.TotalAmount
	return nil
}
