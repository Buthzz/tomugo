// Klien HTTP untuk integrasi API Duitku Payment Gateway (Sandbox & Production)
package payment

import (
	"bytes"
	"context"
	"crypto/md5"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strconv"
	"strings"
	"time"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

// DuitkuClient mendefinisikan kontrak operasi integrasi gateway pembayaran Duitku.
type DuitkuClient interface {
	CreateInvoice(ctx context.Context, req request.CreateInvoiceRequest) (*response.CreateInvoiceResponse, error)
	ValidateCallback(payload request.DuitkuCallbackPayload) error
	CheckTransactionStatus(ctx context.Context, merchantOrderId string) (*response.CheckStatusResponse, error)
	GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error)
	CalculateInquirySignature(merchantOrderId string, amount int) string
	CalculateCallbackSignature(amountStr, merchantOrderId string) string
	CalculateStatusSignature(merchantOrderId string) string
	Env() string
}

type duitkuClientImpl struct {
	merchantCode string
	apiKey       string
	env          string
	callbackURL  string
	baseURL      string
	httpClient   *http.Client
}

// NewDuitkuClient membuat instance klien API Duitku berdasarkan konfigurasi.
func NewDuitkuClient(cfg *config.DuitkuConfig) DuitkuClient {
	baseURL := "https://sandbox.duitku.com"
	if strings.ToLower(cfg.Env) == "production" {
		baseURL = "https://passport.duitku.com"
	} else if strings.HasPrefix(cfg.Env, "http://") || strings.HasPrefix(cfg.Env, "https://") {
		baseURL = cfg.Env
	}

	return &duitkuClientImpl{
		merchantCode: cfg.MerchantCode,
		apiKey:       cfg.APIKey,
		env:          cfg.Env,
		callbackURL:  cfg.CallbackURL,
		baseURL:      baseURL,
		httpClient: &http.Client{
			Timeout: 15 * time.Second,
		},
	}
}

// Env mengembalikan mode lingkungan klien Duitku aktif (`sandbox` / `production`).
func (c *duitkuClientImpl) Env() string {
	return strings.ToLower(strings.TrimSpace(c.env))
}

// CalculateInquirySignature menghitung MD5 hash untuk pendaftaran tagihan baru (Inquiry v2).
// Rumus: MD5(merchantCode + merchantOrderId + paymentAmount + apiKey)
func (c *duitkuClientImpl) CalculateInquirySignature(merchantOrderId string, amount int) string {
	raw := fmt.Sprintf("%s%s%d%s", c.merchantCode, merchantOrderId, amount, c.apiKey)
	hash := md5.Sum([]byte(raw))
	return hex.EncodeToString(hash[:])
}

// CalculateCallbackSignature menghitung MD5 hash verifikasi notifikasi webhook Duitku.
// Rumus: MD5(merchantCode + amount + merchantOrderId + apiKey)
func (c *duitkuClientImpl) CalculateCallbackSignature(amountStr, merchantOrderId string) string {
	raw := fmt.Sprintf("%s%s%s%s", c.merchantCode, amountStr, merchantOrderId, c.apiKey)
	hash := md5.Sum([]byte(raw))
	return hex.EncodeToString(hash[:])
}

// CalculateStatusSignature menghitung MD5 hash untuk cek status transaksi.
// Rumus: MD5(merchantCode + merchantOrderId + apiKey)
func (c *duitkuClientImpl) CalculateStatusSignature(merchantOrderId string) string {
	raw := fmt.Sprintf("%s%s%s", c.merchantCode, merchantOrderId, c.apiKey)
	hash := md5.Sum([]byte(raw))
	return hex.EncodeToString(hash[:])
}

// CalculatePaymentMethodSignature menghitung SHA256 hash untuk mengambil daftar metode pembayaran.
// Rumus: SHA256(merchantCode + amount + datetime + apiKey)
func (c *duitkuClientImpl) calculatePaymentMethodSignature(amount int, datetime string) string {
	raw := fmt.Sprintf("%s%d%s%s", c.merchantCode, amount, datetime, c.apiKey)
	hash := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(hash[:])
}

// CreateInvoice mengirimkan HTTP request Inquiry v2 ke Duitku untuk membuat invoice tagihan.
func (c *duitkuClientImpl) CreateInvoice(ctx context.Context, req request.CreateInvoiceRequest) (*response.CreateInvoiceResponse, error) {
	if c.merchantCode == "" || c.apiKey == "" {
		return nil, errors.Internal(errors.ErrCodeServiceUnavail, "kredensial merchant Duitku belum dikonfigurasi pada server", nil)
	}

	cbURL := req.CallbackURL
	if cbURL == "" {
		cbURL = c.callbackURL
	}
	returnURL := req.ReturnURL
	if returnURL == "" {
		returnURL = "https://tomugo.zenx.my.id"
	}
	expiry := req.ExpiryPeriod
	if expiry <= 0 {
		expiry = 60 // 60 menit default
	}

	signature := c.CalculateInquirySignature(req.MerchantOrderId, req.PaymentAmount)

	payload := map[string]interface{}{
		"merchantCode":     c.merchantCode,
		"paymentAmount":    req.PaymentAmount,
		"paymentMethod":    req.PaymentMethod,
		"merchantOrderId":  req.MerchantOrderId,
		"productDetails":   req.ProductDetails,
		"additionalParam":  req.AdditionalParam,
		"merchantUserInfo": req.Email,
		"customerVaName":   req.CustomerVaName,
		"email":            req.Email,
		"phoneNumber":      req.PhoneNumber,
		"itemDetails":      req.ItemDetails,
		"callbackUrl":      cbURL,
		"returnUrl":        returnURL,
		"signature":        signature,
		"expiryPeriod":     expiry,
	}

	bodyBytes, err := json.Marshal(payload)
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "gagal serialisasi payload Duitku", err)
	}

	endpoint := fmt.Sprintf("%s/webapi/api/merchant/v2/inquiry", c.baseURL)
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewBuffer(bodyBytes))
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "gagal membuat request Duitku", err)
	}
	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("User-Agent", "TOMUGO-Backend/1.0")

	resp, err := c.httpClient.Do(httpReq)
	if err != nil {
		logger.Error("koneksi ke server Duitku gagal", "error", err)
		return nil, errors.Internal(errors.ErrCodeServiceUnavail, "gagal menghubungi server Duitku", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "gagal membaca respons Duitku", err)
	}

	var duitkuResp struct {
		MerchantCode  string `json:"merchantCode"`
		Reference     string `json:"reference"`
		PaymentURL    string `json:"paymentUrl"`
		VANumber      string `json:"vaNumber"`
		QRString      string `json:"qrString"`
		Amount        string `json:"amount"`
		StatusCode    string `json:"statusCode"`
		StatusMessage string `json:"statusMessage"`
		Message       string `json:"Message"`
	}

	if err := json.Unmarshal(respBody, &duitkuResp); err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "format respons Duitku tidak valid", err)
	}

	if resp.StatusCode >= 400 || (duitkuResp.StatusCode != "00" && duitkuResp.StatusCode != "") {
		msg := duitkuResp.StatusMessage
		if msg == "" {
			msg = duitkuResp.Message
		}
		if msg == "" {
			msg = fmt.Sprintf("HTTP %d", resp.StatusCode)
		}
		return nil, errors.BadRequest(errors.ErrCodePaymentFailed, fmt.Sprintf("Duitku error (%s): %s", duitkuResp.StatusCode, msg))
	}

	amountParsed, _ := strconv.Atoi(duitkuResp.Amount)
	if amountParsed == 0 {
		amountParsed = req.PaymentAmount
	}

	return &response.CreateInvoiceResponse{
		MerchantCode:  duitkuResp.MerchantCode,
		Reference:     duitkuResp.Reference,
		PaymentURL:    duitkuResp.PaymentURL,
		VANumber:      duitkuResp.VANumber,
		QRString:      duitkuResp.QRString,
		Amount:        amountParsed,
		StatusCode:    duitkuResp.StatusCode,
		StatusMessage: duitkuResp.StatusMessage,
	}, nil
}

// ValidateCallback memverifikasi keaslian webhook notifikasi yang dikirim Duitku.
func (c *duitkuClientImpl) ValidateCallback(payload request.DuitkuCallbackPayload) error {
	// 1. Verifikasi Merchant Code
	if c.merchantCode != "" && payload.MerchantCode != c.merchantCode {
		logger.Warn("Duitku webhook ditolak: merchant code tidak cocok", "received", payload.MerchantCode, "expected", c.merchantCode)
		return errors.BadRequest(errors.ErrCodeInvalidCredentials, "merchant code tidak valid")
	}

	// 2. Verifikasi MD5 Signature: MD5(merchantCode + amount + merchantOrderId + apiKey)
	expectedSignature := c.CalculateCallbackSignature(payload.Amount, payload.MerchantOrderId)
	if !strings.EqualFold(payload.Signature, expectedSignature) {
		logger.Warn("Duitku webhook ditolak: signature tidak valid", "received", payload.Signature, "expected", expectedSignature)
		return errors.BadRequest(errors.ErrCodeInvalidSignature, "signature keamanan tidak valid")
	}

	return nil
}

// CheckTransactionStatus memeriksa status pembayaran aktual pesanan ke server Duitku.
func (c *duitkuClientImpl) CheckTransactionStatus(ctx context.Context, merchantOrderId string) (*response.CheckStatusResponse, error) {
	if c.merchantCode == "" || c.apiKey == "" {
		return nil, errors.Internal(errors.ErrCodeServiceUnavail, "kredensial merchant Duitku belum dikonfigurasi pada server", nil)
	}

	signature := c.CalculateStatusSignature(merchantOrderId)
	payload := map[string]string{
		"merchantCode":    c.merchantCode,
		"merchantOrderId": merchantOrderId,
		"signature":       signature,
	}

	bodyBytes, _ := json.Marshal(payload)
	endpoint := fmt.Sprintf("%s/webapi/api/merchant/transactionStatus", c.baseURL)

	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewBuffer(bodyBytes))
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "gagal membuat request check status Duitku", err)
	}
	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("User-Agent", "TOMUGO-Backend/1.0")

	resp, err := c.httpClient.Do(httpReq)
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeServiceUnavail, "gagal menghubungi server Duitku", err)
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(resp.Body)
	if err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "gagal membaca respons status Duitku", err)
	}
	var statusResp struct {
		MerchantOrderId string `json:"merchantOrderId"`
		Reference       string `json:"reference"`
		Amount          string `json:"amount"`
		StatusCode      string `json:"statusCode"`
		StatusMessage   string `json:"statusMessage"`
		Message         string `json:"Message"`
	}

	if err := json.Unmarshal(respBody, &statusResp); err != nil {
		return nil, errors.Internal(errors.ErrCodeInternalServer, "respons check status Duitku tidak valid", err)
	}
	if resp.StatusCode >= 400 {
		msg := statusResp.StatusMessage
		if msg == "" {
			msg = statusResp.Message
		}
		if msg == "" {
			msg = fmt.Sprintf("HTTP %d", resp.StatusCode)
		}
		return nil, errors.BadRequest(errors.ErrCodePaymentFailed, fmt.Sprintf("Duitku status error (%s): %s", statusResp.StatusCode, msg))
	}

	isPaid := statusResp.StatusCode == "00"

	return &response.CheckStatusResponse{
		MerchantOrderId: statusResp.MerchantOrderId,
		Reference:       statusResp.Reference,
		Amount:          statusResp.Amount,
		StatusCode:      statusResp.StatusCode,
		StatusMessage:   statusResp.StatusMessage,
		IsPaid:          isPaid,
	}, nil
}

// GetPaymentMethods mengembalikan daftar metode pembayaran yang didukung (QRIS, VA, E-Wallet).
func (c *duitkuClientImpl) GetPaymentMethods(ctx context.Context, amount int) ([]response.PaymentMethodItem, error) {
	// Fallback saluran pembayaran standar Duitku jika panggilan eksternal belum dikonfigurasi
	fallbackMethods := []response.PaymentMethodItem{
		{
			PaymentMethod: "SP",
			PaymentName:   "QRIS Dinamis (ShopeePay / All e-Wallet)",
			PaymentImage:  "https://images.duitku.com/icon/sp.png",
			TotalFee:      "0.7%",
		},
		{
			PaymentMethod: "BC",
			PaymentName:   "BCA Virtual Account",
			PaymentImage:  "https://images.duitku.com/hotlink-ok/BCA.SVG",
			TotalFee:      "Rp 3.000",
		},
		{
			PaymentMethod: "M2",
			PaymentName:   "Mandiri Virtual Account",
			PaymentImage:  "https://images.duitku.com/hotlink-ok/MV.PNG",
			TotalFee:      "Rp 3.000",
		},
		{
			PaymentMethod: "BR",
			PaymentName:   "BRI Virtual Account",
			PaymentImage:  "https://images.duitku.com/hotlink-ok/BR.PNG",
			TotalFee:      "Rp 3.000",
		},
		{
			PaymentMethod: "I1",
			PaymentName:   "BNI Virtual Account",
			PaymentImage:  "https://images.duitku.com/hotlink-ok/I1.PNG",
			TotalFee:      "Rp 3.000",
		},
		{
			PaymentMethod: "OV",
			PaymentName:   "OVO",
			PaymentImage:  "https://images.duitku.com/icon/ov.png",
			TotalFee:      "1.5%",
		},
		{
			PaymentMethod: "DA",
			PaymentName:   "DANA",
			PaymentImage:  "https://images.duitku.com/icon/da.png",
			TotalFee:      "1.5%",
		},
	}

	if c.merchantCode == "" || c.apiKey == "" {
		return fallbackMethods, nil
	}

	datetime := time.Now().Format("2006-01-02 15:04:05")
	signature := c.calculatePaymentMethodSignature(amount, datetime)

	payload := map[string]interface{}{
		"merchantcode": c.merchantCode,
		"amount":       amount,
		"datetime":     datetime,
		"signature":    signature,
	}

	bodyBytes, _ := json.Marshal(payload)
	endpoint := fmt.Sprintf("%s/webapi/api/merchant/paymentmethod/getpaymentmethod", c.baseURL)

	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewBuffer(bodyBytes))
	if err != nil {
		return fallbackMethods, nil
	}
	httpReq.Header.Set("Content-Type", "application/json")

	resp, err := c.httpClient.Do(httpReq)
	if err != nil {
		logger.Warn("gagal mengambil payment methods dari Duitku, menggunakan fallback", "error", err)
		return fallbackMethods, nil
	}
	defer resp.Body.Close()

	respBody, _ := io.ReadAll(resp.Body)
	var duitkuMethodsResp struct {
		PaymentFee []struct {
			PaymentMethod string `json:"paymentMethod"`
			PaymentName   string `json:"paymentName"`
			PaymentImage  string `json:"paymentImage"`
			TotalFee      string `json:"totalFee"`
		} `json:"paymentFee"`
		ResponseCode string `json:"responseCode"`
	}

	if err := json.Unmarshal(respBody, &duitkuMethodsResp); err != nil || len(duitkuMethodsResp.PaymentFee) == 0 {
		return fallbackMethods, nil
	}

	var results []response.PaymentMethodItem
	for _, item := range duitkuMethodsResp.PaymentFee {
		results = append(results, response.PaymentMethodItem{
			PaymentMethod: item.PaymentMethod,
			PaymentName:   item.PaymentName,
			PaymentImage:  item.PaymentImage,
			TotalFee:      item.TotalFee,
		})
	}

	return results, nil
}
