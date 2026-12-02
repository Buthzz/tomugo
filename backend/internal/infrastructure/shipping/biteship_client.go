// Klien HTTP integrasi Biteship Sandbox/Production untuk tarif kurir, booking resi, dan verifikasi webhook (TMG-74)
package shipping

import (
	"bytes"
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"math"
	"net/http"
	"os"
	"strings"
	"time"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/logger"
)

const defaultBiteshipBaseURL = "https://api.biteship.com/v1"

// BiteshipItem mendefinisikan dimensi dan berat riil per barang sesuai aturan anti-spoofing volumetrik Biteship.
type BiteshipItem struct {
	Name        string `json:"name"`
	Description string `json:"description,omitempty"`
	Value       int64  `json:"value"`
	Quantity    int    `json:"quantity"`
	Weight      int    `json:"weight"` // gram
	Length      int    `json:"length"` // cm
	Width       int    `json:"width"`  // cm
	Height      int    `json:"height"` // cm
}

// CourierRateQuery mendefinisikan parameter permintaan tarif ke Biteship /v1/rates/couriers.
type CourierRateQuery struct {
	OriginPostalCode      int            `json:"origin_postal_code"`
	DestinationPostalCode int            `json:"destination_postal_code,omitempty"`
	OriginLatitude        float64        `json:"origin_latitude,omitempty"`
	OriginLongitude       float64        `json:"origin_longitude,omitempty"`
	DestinationLatitude   float64        `json:"destination_latitude,omitempty"`
	DestinationLongitude  float64        `json:"destination_longitude,omitempty"`
	Couriers              string         `json:"couriers"`
	Items                 []BiteshipItem `json:"items"`
}

// BiteshipRateOption merepresentasikan satu opsi tarif kurir yang dikembalikan Biteship.
type BiteshipRateOption struct {
	CourierName        string `json:"courier_name"`
	CourierCode        string `json:"courier_code"`
	CourierServiceName string `json:"courier_service_name"`
	CourierServiceCode string `json:"courier_service_code"`
	Duration           string `json:"duration"`
	Description        string `json:"description"`
	Price              int64  `json:"price"`
	IsFallback         bool   `json:"is_fallback,omitempty"`
}

// BiteshipCoordinate merepresentasikan objek koordinat sesuai skema POST /v1/orders Biteship.
type BiteshipCoordinate struct {
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}

// CreateShipmentRequest mendefinisikan payload booking pengiriman Biteship POST /v1/orders.
type CreateShipmentRequest struct {
	ReferenceID           string              `json:"reference_id"`
	ShipperContactName    string              `json:"shipper_contact_name,omitempty"`
	ShipperContactPhone   string              `json:"shipper_contact_phone,omitempty"`
	ShipperOrganization   string              `json:"shipper_organization,omitempty"`
	OriginContactName     string              `json:"origin_contact_name"`
	OriginContactPhone    string              `json:"origin_contact_phone"`
	OriginContactEmail    string              `json:"origin_contact_email,omitempty"`
	OriginAddress         string              `json:"origin_address"`
	OriginPostalCode      int                 `json:"origin_postal_code"`
	OriginCoordinate      *BiteshipCoordinate `json:"origin_coordinate,omitempty"`
	DestinationName       string              `json:"destination_contact_name"`
	DestinationPhone      string              `json:"destination_contact_phone"`
	DestinationEmail      string              `json:"destination_contact_email,omitempty"`
	DestinationAddress    string              `json:"destination_address"`
	DestinationPostal     int                 `json:"destination_postal_code,omitempty"`
	DestinationCoordinate *BiteshipCoordinate `json:"destination_coordinate,omitempty"`
	CourierCompany        string              `json:"courier_company"`
	CourierType           string              `json:"courier_type"`
	DeliveryType          string              `json:"delivery_type"`
	OrderNote             string              `json:"order_note,omitempty"`
	Items                 []BiteshipItem      `json:"items"`
}

// BiteshipOrderResponse merepresentasikan respons booking resi Biteship.
type BiteshipOrderResponse struct {
	BiteshipOrderID string `json:"id"`
	WaybillNumber   string `json:"waybill_id"`
	Status          string `json:"status"`
	CourierCode     string `json:"courier_company"`
	CourierType     string `json:"courier_type"`
	Price           int64  `json:"price"`
	IsFallback      bool   `json:"is_fallback,omitempty"`
}

// BiteshipClient mendefinisikan kontrak integrasi agregator kurir Biteship.
type BiteshipClient interface {
	GetCourierRates(ctx context.Context, query CourierRateQuery) ([]BiteshipRateOption, bool, error)
	CreateShipmentOrder(ctx context.Context, req CreateShipmentRequest) (*BiteshipOrderResponse, error)
	ValidateWebhookSignature(body []byte, signature string) error
	OriginPostalCode() string
}

type biteshipClient struct {
	cfg        *config.BiteshipConfig
	baseURL    string
	httpClient *http.Client
}

// NewBiteshipClient membuat klien Biteship dengan timeout HTTP eksplisit 10 detik.
func NewBiteshipClient(cfg *config.BiteshipConfig) BiteshipClient {
	return NewBiteshipClientWithBaseURL(cfg, defaultBiteshipBaseURL)
}

// NewBiteshipClientWithBaseURL membuat klien Biteship dengan baseURL kustom (dipakai unit test httptest).
func NewBiteshipClientWithBaseURL(cfg *config.BiteshipConfig, baseURL string) BiteshipClient {
	if cfg == nil {
		cfg = &config.BiteshipConfig{
			Env:              "sandbox",
			OriginPostalCode: entity.DefaultOriginPostalCode,
		}
	}
	trimmedURL := strings.TrimRight(strings.TrimSpace(baseURL), "/")
	if trimmedURL == "" {
		trimmedURL = defaultBiteshipBaseURL
	}
	return &biteshipClient{
		cfg:     cfg,
		baseURL: trimmedURL,
		httpClient: &http.Client{
			Timeout: 10 * time.Second,
		},
	}
}

func (c *biteshipClient) OriginPostalCode() string {
	if c.cfg != nil && strings.TrimSpace(c.cfg.OriginPostalCode) != "" {
		return strings.TrimSpace(c.cfg.OriginPostalCode)
	}
	return entity.DefaultOriginPostalCode
}

func (c *biteshipClient) isPlaceholderKey() bool {
	if c.cfg == nil {
		return true
	}
	key := strings.TrimSpace(c.cfg.APIKey)
	return key == "" || strings.Contains(key, "your-biteship") || strings.Contains(key, "changeme")
}

// GetCourierRates mengambil tarif kurir dari Biteship /v1/rates/couriers dengan fallback aman bila sandbox tidak dikonfigurasi/unreachable.
func (c *biteshipClient) GetCourierRates(ctx context.Context, query CourierRateQuery) ([]BiteshipRateOption, bool, error) {
	if len(query.Items) == 0 {
		return nil, false, appErrors.BadRequest(appErrors.ErrCodeValidationFailed, "daftar item pengiriman wajib diisi")
	}
	if strings.TrimSpace(query.Couriers) == "" {
		query.Couriers = "jne,jnt,sicepat"
	}

	// Pada lingkungan produksi wajib memiliki API key Biteship aktif (tolak fallback placeholder).
	isProd := strings.EqualFold(strings.TrimSpace(os.Getenv("APP_ENV")), "production")
	if isProd && c.isPlaceholderKey() {
		return nil, false, appErrors.New(http.StatusServiceUnavailable, appErrors.ErrCodeServiceUnavail, "kredensial API Biteship belum dikonfigurasi pada server produksi")
	}

	// Untuk pengembangan lokal tanpa API key riil, gunakan kalkulasi fallback sandbox lokal agar checkout lokal tidak macet.
	if c.baseURL == defaultBiteshipBaseURL && c.isPlaceholderKey() {
		return c.buildSandboxFallbackRates(query.Items), true, nil
	}

	payloadBytes, err := json.Marshal(query)
	if err != nil {
		return nil, false, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal menyusun permintaan tarif pengiriman", err)
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.baseURL+"/rates/couriers", bytes.NewReader(payloadBytes))
	if err != nil {
		return nil, false, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal membuat request Biteship", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("User-Agent", "TOMUGO-Backend/1.0")
	if c.cfg != nil && strings.TrimSpace(c.cfg.APIKey) != "" {
		req.Header.Set("Authorization", strings.TrimSpace(c.cfg.APIKey))
	}

	resp, err := c.httpClient.Do(req)
	if err != nil {
		if isProd {
			return nil, false, appErrors.New(http.StatusBadGateway, appErrors.ErrCodeServiceUnavail, "gagal menghubungi layanan tarif pengiriman Biteship")
		}
		return c.buildSandboxFallbackRates(query.Items), true, nil
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil || resp.StatusCode < 200 || resp.StatusCode >= 300 {
		if isProd {
			return nil, false, appErrors.New(http.StatusBadGateway, appErrors.ErrCodeServiceUnavail, "permintaan tarif ongkos kirim ditolak oleh Biteship")
		}
		return c.buildSandboxFallbackRates(query.Items), true, nil
	}

	var parsed struct {
		Success bool `json:"success"`
		Pricing []struct {
			CourierName        string  `json:"courier_name"`
			CourierCode        string  `json:"courier_code"`
			CourierServiceName string  `json:"courier_service_name"`
			CourierServiceCode string  `json:"courier_service_code"`
			Duration           string  `json:"duration"`
			Description        string  `json:"description"`
			Price              float64 `json:"price"`
		} `json:"pricing"`
	}
	if err := json.Unmarshal(respBody, &parsed); err != nil || len(parsed.Pricing) == 0 {
		return c.buildSandboxFallbackRates(query.Items), true, nil
	}

	options := make([]BiteshipRateOption, 0, len(parsed.Pricing))
	for _, p := range parsed.Pricing {
		options = append(options, BiteshipRateOption{
			CourierName:        p.CourierName,
			CourierCode:        strings.ToLower(strings.TrimSpace(p.CourierCode)),
			CourierServiceName: p.CourierServiceName,
			CourierServiceCode: strings.ToLower(strings.TrimSpace(p.CourierServiceCode)),
			Duration:           p.Duration,
			Description:        p.Description,
			Price:              int64(math.Round(p.Price)),
		})
	}
	return options, false, nil
}

// CreateShipmentOrder melakukan booking resi/waybill pada Biteship /v1/orders setelah pembayaran lunas/diproses.
func (c *biteshipClient) CreateShipmentOrder(ctx context.Context, reqBody CreateShipmentRequest) (*BiteshipOrderResponse, error) {
	if c.isPlaceholderKey() {
		return nil, appErrors.New(http.StatusServiceUnavailable, appErrors.ErrCodeServiceUnavail, "kredensial API Biteship belum dikonfigurasi untuk booking resi")
	}

	payloadBytes, err := json.Marshal(reqBody)
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal menyusun payload booking kurir", err)
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.baseURL+"/orders", bytes.NewReader(payloadBytes))
	if err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "gagal membuat request booking kurir", err)
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("User-Agent", "TOMUGO-Backend/1.0")
	if c.cfg != nil && strings.TrimSpace(c.cfg.APIKey) != "" {
		req.Header.Set("Authorization", strings.TrimSpace(c.cfg.APIKey))
	}

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return nil, appErrors.New(http.StatusBadGateway, appErrors.ErrCodeServiceUnavail, "layanan booking kurir Biteship sedang tidak dapat dihubungi, silakan coba lagi")
	}
	defer resp.Body.Close()

	respBody, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil {
		return nil, appErrors.New(http.StatusBadGateway, appErrors.ErrCodeServiceUnavail, "gagal membaca respons layanan kurir")
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		detail := extractBiteshipError(respBody)
		logger.Warn("Biteship CreateShipmentOrder ditolak",
			"status", resp.StatusCode,
			"referenceId", reqBody.ReferenceID,
			"courier", reqBody.CourierCompany+"/"+reqBody.CourierType,
			"detail", detail,
		)
		msg := "permintaan booking resi ditolak oleh agregator kurir"
		if detail != "" {
			msg = fmt.Sprintf("permintaan booking resi ditolak oleh Biteship (%d): %s", resp.StatusCode, detail)
		}
		return nil, appErrors.New(http.StatusBadGateway, appErrors.ErrCodeServiceUnavail, msg)
	}

	var parsed struct {
		ID      string `json:"id"`
		Status  string `json:"status"`
		Price   int64  `json:"price"`
		Courier struct {
			Company   string `json:"company"`
			Type      string `json:"type"`
			WaybillID string `json:"waybill_id"`
		} `json:"courier"`
	}
	if err := json.Unmarshal(respBody, &parsed); err != nil {
		return nil, appErrors.Internal(appErrors.ErrCodeInternalServer, "format respons booking resi Biteship tidak valid", err)
	}

	return &BiteshipOrderResponse{
		BiteshipOrderID: parsed.ID,
		WaybillNumber:   parsed.Courier.WaybillID,
		Status:          strings.ToLower(strings.TrimSpace(parsed.Status)),
		CourierCode:     strings.ToLower(strings.TrimSpace(parsed.Courier.Company)),
		CourierType:     strings.ToLower(strings.TrimSpace(parsed.Courier.Type)),
		Price:           parsed.Price,
	}, nil
}

func extractBiteshipError(respBody []byte) string {
	trimmed := strings.TrimSpace(string(respBody))
	if trimmed == "" {
		return ""
	}
	var errPayload struct {
		Error   string `json:"error"`
		Message string `json:"message"`
		Code    any    `json:"code"`
	}
	if err := json.Unmarshal(respBody, &errPayload); err == nil {
		detail := strings.TrimSpace(errPayload.Error)
		if detail == "" {
			detail = strings.TrimSpace(errPayload.Message)
		}
		if detail != "" {
			if errPayload.Code != nil && fmt.Sprintf("%v", errPayload.Code) != "" && fmt.Sprintf("%v", errPayload.Code) != "0" {
				return fmt.Sprintf("%s [code %v]", detail, errPayload.Code)
			}
			return detail
		}
	}
	if len(trimmed) > 200 {
		trimmed = trimmed[:200] + "..."
	}
	return trimmed
}

// ValidateWebhookSignature memverifikasi header tanda tangan webhook Biteship memakai HMAC-SHA256 bila secret dikonfigurasi.
func (c *biteshipClient) ValidateWebhookSignature(body []byte, signature string) error {
	if c.isPlaceholderKey() {
		return nil
	}
	secret := strings.TrimSpace(c.cfg.APIKey)
	if strings.TrimSpace(signature) == "" {
		return appErrors.Unauthorized(appErrors.ErrCodeInvalidSignature, "tanda tangan webhook Biteship wajib disertakan")
	}
	mac := hmac.New(sha256.New, []byte(secret))
	mac.Write(body)
	expected := hex.EncodeToString(mac.Sum(nil))
	if !hmac.Equal([]byte(strings.ToLower(strings.TrimSpace(signature))), []byte(expected)) {
		return appErrors.Unauthorized(appErrors.ErrCodeInvalidSignature, "tanda tangan webhook Biteship tidak valid")
	}
	return nil
}

func (c *biteshipClient) buildSandboxFallbackRates(items []BiteshipItem) []BiteshipRateOption {
	totalWeightGram := 0
	for _, item := range items {
		w := item.Weight
		if w <= 0 {
			w = 500
		}
		volWeight := (item.Length * item.Width * item.Height) / 6
		if volWeight > w {
			w = volWeight
		}
		qty := item.Quantity
		if qty <= 0 {
			qty = 1
		}
		totalWeightGram += w * qty
	}
	kg := int64((totalWeightGram + 999) / 1000)
	if kg < 1 {
		kg = 1
	}

	return []BiteshipRateOption{
		{
			CourierName:        "JNE Express",
			CourierCode:        "jne",
			CourierServiceName: "REG (Estimasi Sandbox)",
			CourierServiceCode: "reg",
			Duration:           "2 - 3 hari",
			Description:        "Estimasi tarif kurir reguler Biteship sandbox",
			Price:              12000 * kg,
			IsFallback:         true,
		},
		{
			CourierName:        "J&T Express",
			CourierCode:        "jnt",
			CourierServiceName: "EZ (Estimasi Sandbox)",
			CourierServiceCode: "ez",
			Duration:           "1 - 2 hari",
			Description:        "Estimasi tarif kurir reguler J&T Biteship sandbox",
			Price:              14000 * kg,
			IsFallback:         true,
		},
		{
			CourierName:        "SiCepat Ekspres",
			CourierCode:        "sicepat",
			CourierServiceName: "BEST (Estimasi Sandbox)",
			CourierServiceCode: "best",
			Duration:           "1 hari",
			Description:        "Estimasi tarif kurir cepat SiCepat Biteship sandbox",
			Price:              18000 * kg,
			IsFallback:         true,
		},
	}
}

func (c *biteshipClient) buildSandboxFallbackOrder(req CreateShipmentRequest) *BiteshipOrderResponse {
	suffix := req.ReferenceID
	if len(suffix) > 8 {
		suffix = suffix[len(suffix)-8:]
	}
	return &BiteshipOrderResponse{
		BiteshipOrderID: "BSHIP-SBX-" + strings.ToUpper(suffix),
		WaybillNumber:   "TMG-AWB-" + strings.ToUpper(suffix),
		Status:          "confirmed",
		CourierCode:     strings.ToLower(strings.TrimSpace(req.CourierCompany)),
		CourierType:     strings.ToLower(strings.TrimSpace(req.CourierType)),
		IsFallback:      true,
	}
}
