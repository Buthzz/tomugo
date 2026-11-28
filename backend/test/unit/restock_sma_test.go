// Unit test rekomendasi jumlah restock berbasis Simple Moving Average 3 periode (TMG-121)
package unit

import (
	"context"
	"testing"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/service"
)

type mockWeeklySalesRepo struct {
	sales map[uuid.UUID][3]int
}

func (m *mockWeeklySalesRepo) GetWeeklySalesLast3Weeks(ctx context.Context, productIDs []uuid.UUID, refTime time.Time) (map[uuid.UUID][3]int, error) {
	out := make(map[uuid.UUID][3]int, len(productIDs))
	for _, id := range productIDs {
		if s, ok := m.sales[id]; ok {
			out[id] = s
		}
	}
	return out, nil
}

func TestCalculateSMA3(t *testing.T) {
	// Contoh resmi pada TMG-121: penjualan 20, 25, 30 -> perkiraan minggu depan = 25 unit
	if got := entity.CalculateSMA3(20, 25, 30); got != 25 {
		t.Errorf("expected SMA3(20, 25, 30) = 25, got %d", got)
	}
	// Pembulatan: (10 + 11 + 11) / 3 = 10.66 -> 11
	if got := entity.CalculateSMA3(10, 11, 11); got != 11 {
		t.Errorf("expected SMA3(10, 11, 11) = 11, got %d", got)
	}
	// Nilai negatif diabaikan menjadi 0
	if got := entity.CalculateSMA3(-5, 6, 9); got != 5 {
		t.Errorf("expected SMA3(-5, 6, 9) = 5, got %d", got)
	}
}

func TestProduct_RecommendedRestockQty(t *testing.T) {
	p := &entity.Product{
		ID:       uuid.New(),
		Name:     "Minyak Goreng 1L",
		Stock:    5,
		MinStock: 10,
	}

	// SMA3(20, 25, 30) = 25 > MinStock(10), stok saat ini 5 -> rekomendasi = 25 - 5 = 20
	if got := p.RecommendedRestockQty(20, 25, 30); got != 20 {
		t.Errorf("expected recommended restock 20, got %d", got)
	}

	// Jika penjualan 0 (SMA3=0) < MinStock(10), target = MinStock(10) -> rekomendasi = 10 - 5 = 5
	if got := p.RecommendedRestockQty(0, 0, 0); got != 5 {
		t.Errorf("expected fallback to deficit stock 5, got %d", got)
	}
}

func TestGetLowStockAlerts_WithSMA3Recommendation(t *testing.T) {
	productRepo := newMockProductRepoForLowStock()
	p := &entity.Product{
		ID:       uuid.New(),
		Name:     "Beras Ramos 5kg",
		Category: "Beras",
		Stock:    4,
		MinStock: 10,
		Unit:     "sak",
		IsActive: true,
	}
	if err := productRepo.Create(context.Background(), p); err != nil {
		t.Fatalf("gagal membuat produk uji: %v", err)
	}

	salesRepo := &mockWeeklySalesRepo{
		sales: map[uuid.UUID][3]int{
			p.ID: {20, 25, 30},
		},
	}

	svc := service.NewProductServiceWithSales(productRepo, salesRepo)
	summary, err := svc.GetLowStockAlerts(context.Background())
	if err != nil {
		t.Fatalf("tidak diharapkan error, didapat: %v", err)
	}

	if summary.TotalAlerts != 1 || len(summary.Items) != 1 {
		t.Fatalf("expected 1 alert item, got %d", len(summary.Items))
	}

	item := summary.Items[0]
	if item.SMA3Forecast != 25 {
		t.Errorf("expected sma3_forecast = 25, got %d", item.SMA3Forecast)
	}
	// Target = max(10, 25) = 25, stok = 4 -> rekomendasi = 21
	if item.RecommendedRestock != 21 {
		t.Errorf("expected recommended_restock = 21, got %d", item.RecommendedRestock)
	}
}
