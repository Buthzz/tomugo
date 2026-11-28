// Entitas produk barang toko
package entity

import (
	"errors"
	"math"
	"strings"
	"time"

	"github.com/google/uuid"
)

var (
	// ErrInsufficientStock dikembalikan saat stok kurang dari kuantitas yang diminta
	ErrInsufficientStock = errors.New("stok barang tidak mencukupi")
	// ErrInvalidQuantity dikembalikan saat kuantitas bernilai non-positif
	ErrInvalidQuantity = errors.New("kuantitas harus lebih besar dari 0")
	// ErrNegativeStock dikembalikan saat operasi menghasilkan stok negatif
	ErrNegativeStock = errors.New("stok tidak boleh bernilai negatif")
)

// Product merepresentasikan data barang toko kelontong.
type Product struct {
	ID          uuid.UUID `json:"id"`
	Name        string    `json:"name"`
	Description string    `json:"description,omitempty"`
	ImageURL    string    `json:"image_url,omitempty"`
	ImagePath   string    `json:"image_path,omitempty"`
	Category    string    `json:"category"`
	SellPrice   float64   `json:"sell_price"`
	BuyPrice    float64   `json:"buy_price"`
	Stock       int       `json:"stock"`
	MinStock    int       `json:"min_stock"`
	Unit        string    `json:"unit"`
	WeightGram  int       `json:"weight_gram"`
	LengthCM    int       `json:"length_cm"`
	WidthCM     int       `json:"width_cm"`
	HeightCM    int       `json:"height_cm"`
	IsActive    bool      `json:"is_active"`
	CreatedBy   uuid.UUID `json:"created_by"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// DeductStock mengurangi kuantitas stok produk jika mencukupi (TMG-33).
func (p *Product) DeductStock(quantity int) error {
	if quantity <= 0 {
		return ErrInvalidQuantity
	}
	if p.Stock < quantity {
		return ErrInsufficientStock
	}
	p.Stock -= quantity
	return nil
}

// AddStock menambah kuantitas stok produk (restock).
func (p *Product) AddStock(quantity int) error {
	if quantity <= 0 {
		return ErrInvalidQuantity
	}
	p.Stock += quantity
	return nil
}

// HasSufficientStock memeriksa apakah stok mencukupi untuk kuantitas yang diminta.
func (p *Product) HasSufficientStock(quantity int) bool {
	return quantity > 0 && p.Stock >= quantity
}

// IsLowStock memeriksa apakah stok berada pada atau di bawah batas minimum (TMG-37).
func (p *Product) IsLowStock() bool {
	return p.Stock <= p.MinStock
}

// RestockAlertStatus mengevaluasi status peringatan restock berdasarkan aturan komputasional rule-based (TMG-37 / TMG-36, TMG-37).
// JIKA stok <= 0 MAKA "Habis"
// JIKA stok <= min_stock MAKA "Segera restock"
// LAINNYA "Aman"
func (p *Product) RestockAlertStatus() string {
	if p.Stock <= 0 {
		return "Habis"
	}
	if p.Stock <= p.MinStock {
		return "Segera restock"
	}
	return "Aman"
}

// DeficitStock menghitung defisit stok yang harus dibeli agar mencapai batas minimum aman (max(0, min_stock - stock)).
func (p *Product) DeficitStock() int {
	deficit := p.MinStock - p.Stock
	if deficit < 0 {
		return 0
	}
	return deficit
}

// CalculateSMA3 menghitung perkiraan kebutuhan penjualan minggu depan dengan Simple Moving Average 3 periode (TMG-121).
// Contoh: penjualan 3 minggu terakhir = 20, 25, 30 unit -> SMA3 = round((20+25+30)/3) = 25 unit.
func CalculateSMA3(week1, week2, week3 int) int {
	if week1 < 0 {
		week1 = 0
	}
	if week2 < 0 {
		week2 = 0
	}
	if week3 < 0 {
		week3 = 0
	}
	return int(math.Round(float64(week1+week2+week3) / 3.0))
}

// RecommendedRestockQty menghitung rekomendasi jumlah restock berdasarkan kebutuhan maksimum antara
// perkiraan penjualan SMA-3 dan batas minimum stok dikurangi stok fisik saat ini (TMG-121).
func (p *Product) RecommendedRestockQty(week1, week2, week3 int) int {
	forecast := CalculateSMA3(week1, week2, week3)
	target := p.MinStock
	if forecast > target {
		target = forecast
	}
	recommended := target - p.Stock
	if recommended < 0 {
		return 0
	}
	return recommended
}

// DefaultMinStockByCategory menentukan batas minimum stok default berdasarkan kategori barang (SRS Bab 2.7 & Bab 3.4 / Appendix C #4).
func DefaultMinStockByCategory(category string) int {
	clean := strings.ToLower(strings.TrimSpace(category))
	switch {
	case strings.Contains(clean, "beras") || strings.Contains(clean, "minyak"):
		return 10 // Bahan Sembako Utama
	case strings.Contains(clean, "mi instan") || strings.Contains(clean, "mie instan") || strings.Contains(clean, "snack") || strings.Contains(clean, "makanan"):
		return 20 // Makanan Instan & Camilan
	case strings.Contains(clean, "minuman") || strings.Contains(clean, "bumbu"):
		return 10 // Minuman Kemasan & Bumbu Dapur
	case strings.Contains(clean, "gula") || strings.Contains(clean, "tepung") || strings.Contains(clean, "telur"):
		return 5 // Bahan Pokok Harian
	default:
		return 5 // Nilai ambang batas umum toko
	}
}

// EffectiveDimensions mengembalikan berat (gram) dan dimensi paket (cm) produk dengan fallback standar toko sembako.
func (p *Product) EffectiveDimensions() (weightGram, lengthCM, widthCM, heightCM int) {
	weightGram, lengthCM, widthCM, heightCM = p.WeightGram, p.LengthCM, p.WidthCM, p.HeightCM
	if weightGram <= 0 {
		weightGram = 500
	}
	if lengthCM <= 0 {
		lengthCM = 15
	}
	if widthCM <= 0 {
		widthCM = 12
	}
	if heightCM <= 0 {
		heightCM = 8
	}
	return weightGram, lengthCM, widthCM, heightCM
}
