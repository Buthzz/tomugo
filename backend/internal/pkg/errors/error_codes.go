// Kode error standar aplikasi
package errors

// Kode error autentikasi
const (
	ErrCodeInvalidCredentials = "AUTH_INVALID_CREDENTIALS"
	ErrCodeTokenExpired       = "AUTH_TOKEN_EXPIRED"
	ErrCodeTokenInvalid       = "AUTH_TOKEN_INVALID"
	ErrCodeTokenMissing       = "AUTH_TOKEN_MISSING"
	ErrCodeSessionNotFound    = "AUTH_SESSION_NOT_FOUND"
	ErrCodeSessionRevoked     = "AUTH_SESSION_REVOKED"
	ErrCodeUnauthorized       = "AUTH_UNAUTHORIZED"
	ErrCodeForbidden          = "AUTH_FORBIDDEN"
)

// Kode error pengguna
const (
	ErrCodeUserNotFound      = "USER_NOT_FOUND"
	ErrCodeUserAlreadyExists = "USER_ALREADY_EXISTS"
	ErrCodeUserInvalidInput  = "USER_INVALID_INPUT"
)

// Kode error validasi
const (
	ErrCodeValidationFailed = "VALIDATION_FAILED"
	ErrCodeInvalidRequest   = "INVALID_REQUEST"
)

// Kode error database
const (
	ErrCodeDatabaseError  = "DATABASE_ERROR"
	ErrCodeRecordNotFound = "RECORD_NOT_FOUND"
	ErrCodeDuplicateEntry = "DUPLICATE_ENTRY"
)

// Kode error server
const (
	ErrCodeInternalServer  = "INTERNAL_SERVER_ERROR"
	ErrCodeServiceUnavail  = "SERVICE_UNAVAILABLE"
	ErrCodeRateLimitExceed = "RATE_LIMIT_EXCEEDED"
)

// Kode error produk
const (
	ErrCodeProductNotFound      = "PRODUCT_NOT_FOUND"
	ErrCodeProductAlreadyExists = "PRODUCT_ALREADY_EXISTS"
	ErrCodeProductInvalidInput  = "PRODUCT_INVALID_INPUT"
)

// Kode error manajemen stok & inventaris (TMG-35 / TMG-33, TMG-33)
const (
	ErrCodeInsufficientStock       = "INSUFFICIENT_STOCK"
	ErrCodeInvalidStockMovement    = "INVALID_STOCK_MOVEMENT"
	ErrCodeNegativeStockDisallowed = "NEGATIVE_STOCK_DISALLOWED"
)

// Kode error transaksi kasir (POS) (TMG-38, TMG-39 / TMG-38, TMG-39)
const (
	ErrCodeInsufficientPayment = "INSUFFICIENT_PAYMENT"
	ErrCodeTransactionNotFound = "TRANSACTION_NOT_FOUND"
	ErrCodeEmptyCart           = "EMPTY_CART"
)

// Kode error pembayaran Duitku (TMG-64, TMG-64, TMG-120 / TMG-64, TMG-120)
const (
	ErrCodePaymentFailed    = "PAYMENT_FAILED"
	ErrCodeInvalidSignature = "INVALID_SIGNATURE"
	ErrCodePaymentNotFound  = "PAYMENT_NOT_FOUND"
)

// Kode error pesanan daring dan status (TMG-58, TMG-59)
const (
	ErrCodeOrderNotFound          = "ORDER_NOT_FOUND"
	ErrCodeInvalidOrderStatus     = "INVALID_ORDER_STATUS"
	ErrCodeOrderAccessForbidden   = "ORDER_ACCESS_FORBIDDEN"
	ErrCodeInvalidOrderTransition = "INVALID_ORDER_TRANSITION"
)
