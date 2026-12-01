// DTO Request untuk transaksi pembayaran Duitku Payment Gateway
package request

// ItemDetailRequest merepresentasikan rincian produk dalam tagihan pembayaran.
type ItemDetailRequest struct {
	Name     string `json:"name" binding:"required"`
	Price    int    `json:"price" binding:"required,min=0"`
	Quantity int    `json:"quantity" binding:"required,min=1"`
}

// CreateInvoiceRequest adalah payload pembuatan tagihan / invoice Duitku (Inquiry v2).
type CreateInvoiceRequest struct {
	PaymentMethod   string              `json:"paymentMethod" binding:"required"`
	PaymentAmount   int                 `json:"paymentAmount" binding:"required,min=1000"`
	MerchantOrderId string              `json:"merchantOrderId" binding:"required"`
	ProductDetails  string              `json:"productDetails" binding:"required"`
	Email           string              `json:"email" binding:"omitempty,email"`
	PhoneNumber     string              `json:"phoneNumber"`
	CustomerVaName  string              `json:"customerVaName"`
	AdditionalParam string              `json:"additionalParam"`
	CallbackURL     string              `json:"callbackUrl"`
	ReturnURL       string              `json:"returnUrl"`
	ExpiryPeriod    int                 `json:"expiryPeriod"` // dalam menit, default 60
	ItemDetails     []ItemDetailRequest `json:"itemDetails"`
}

// DuitkuCallbackPayload adalah data notifikasi yang dikirim server Duitku ke webhook kita.
// Mendukung form urlencoded maupun format JSON.
type DuitkuCallbackPayload struct {
	MerchantCode    string `form:"merchantCode" json:"merchantCode"`
	Amount          string `form:"amount" json:"amount"`
	MerchantOrderId string `form:"merchantOrderId" json:"merchantOrderId"`
	ProductDetail   string `form:"productDetail" json:"productDetail"`
	AdditionalParam string `form:"additionalParam" json:"additionalParam"`
	PaymentCode     string `form:"paymentCode" json:"paymentCode"`
	ResultCode      string `form:"resultCode" json:"resultCode"` // "00" = Sukses
	MerchantUserId  string `form:"merchantUserId" json:"merchantUserId"`
	Reference       string `form:"reference" json:"reference"`
	Signature       string `form:"signature" json:"signature"`
	Publisher       string `form:"publisher" json:"publisher"`
}

// CheckStatusRequest adalah parameter pengecekan status transaksi ke Duitku.
type CheckStatusRequest struct {
	MerchantOrderId string `json:"merchantOrderId" binding:"required"`
}

// VerifyOrderPaymentRequest adalah payload opsional verifikasi/konfirmasi pembayaran pesanan.
type VerifyOrderPaymentRequest struct {
	ConfirmSandbox bool `json:"confirm_sandbox"`
}
