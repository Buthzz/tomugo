// DTO Response untuk transaksi pembayaran Duitku Payment Gateway
package response

// CreateInvoiceResponse adalah hasil pembuatan transaksi invoice pembayaran Duitku.
type CreateInvoiceResponse struct {
	MerchantCode  string `json:"merchantCode"`
	Reference     string `json:"reference"`
	PaymentURL    string `json:"paymentUrl,omitempty"`
	VANumber      string `json:"vaNumber,omitempty"`
	QRString      string `json:"qrString,omitempty"`
	Amount        int    `json:"amount"`
	StatusCode    string `json:"statusCode"`
	StatusMessage string `json:"statusMessage"`
}

// CheckStatusResponse merepresentasikan status transaksi terkini dari Duitku.
type CheckStatusResponse struct {
	MerchantOrderId string `json:"merchantOrderId"`
	Reference       string `json:"reference"`
	Amount          string `json:"amount"`
	StatusCode      string `json:"statusCode"` // "00" = Berhasil, "01" = Pending, "02" = Batal/Expired
	StatusMessage   string `json:"statusMessage"`
	IsPaid          bool   `json:"isPaid"`
}

// PaymentMethodItem adalah saluran metode pembayaran yang didukung Duitku.
type PaymentMethodItem struct {
	PaymentMethod string `json:"paymentMethod"`
	PaymentName   string `json:"paymentName"`
	PaymentImage  string `json:"paymentImage"`
	TotalFee      string `json:"totalFee"`
}
