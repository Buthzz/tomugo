// Unit test komprehensif logika komputasional rule-based dan peringatan stok menipis (TMG-36, TMG-37 / PPL-08 / Panduan Dosen 3.4)
package unit

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/response"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

// --- Mock Repository Khusus Pengujian Low Stock Alert ---

type mockProductRepoForLowStock struct {
	mu       sync.Mutex
	products map[uuid.UUID]*entity.Product
}

func newMockProductRepoForLowStock() *mockProductRepoForLowStock {
	return &mockProductRepoForLowStock{
		products: make(map[uuid.UUID]*entity.Product),
	}
}

func (m *mockProductRepoForLowStock) Create(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if p.ID == uuid.Nil {
		p.ID = uuid.New()
	}
	p.CreatedAt = time.Now()
	p.UpdatedAt = time.Now()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepoForLowStock) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, exists := m.products[id]
	if !exists {
		return nil, nil
	}
	clone := *p
	return &clone, nil
}

func (m *mockProductRepoForLowStock) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	var result []entity.Product
	for _, p := range m.products {
		// Filter IsActive
		if filter.IsActive != nil && p.IsActive != *filter.IsActive {
			continue
		}
		// Filter LowStockOnly
		if filter.LowStockOnly != nil && *filter.LowStockOnly && !p.IsLowStock() {
			continue
		}
		result = append(result, *p)
	}

	return result, int64(len(result)), nil
}

func (m *mockProductRepoForLowStock) Update(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepoForLowStock) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.products, id)
	return nil
}

// -----------------------------------------------------------------------------
// 1. Uji Logika Rule-Based Evaluasi Status Peringatan Stok (PPL-08 / TMG-36)
// -----------------------------------------------------------------------------

func TestRuleBased_StockStatusEvaluation(t *testing.T) {
	tests := []struct {
		name                 string
		stock                int
		minStock             int
		expectedIsLowStock   bool
		expectedRestockAlert string
	}{
		{
			name:                 "1.1 Stok di bawah batas minimum (Stok = 3, Min = 5)",
			stock:                3,
			minStock:             5,
			expectedIsLowStock:   true,
			expectedRestockAlert: "Segera restock",
		},
		{
			name:                 "1.2 Stok tepat pada batas minimum (Stok = 5, Min = 5)",
			stock:                5,
			minStock:             5,
			expectedIsLowStock:   true,
			expectedRestockAlert: "Segera restock",
		},
		{
			name:                 "1.3 Stok aman di atas batas minimum (Stok = 6, Min = 5)",
			stock:                6,
			minStock:             5,
			expectedIsLowStock:   false,
			expectedRestockAlert: "Aman",
		},
		{
			name:                 "1.4 Stok kosong / nol (Stok = 0, Min = 5)",
			stock:                0,
			minStock:             5,
			expectedIsLowStock:   true,
			expectedRestockAlert: "Habis",
		},
		{
			name:                 "1.5 Anomali stok negatif (Stok = -2, Min = 5)",
			stock:                -2,
			minStock:             5,
			expectedIsLowStock:   true,
			expectedRestockAlert: "Habis",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			p := &entity.Product{
				ID:       uuid.New(),
				Name:     "Uji Barang Kelontong",
				Stock:    tt.stock,
				MinStock: tt.minStock,
				IsActive: true,
			}

			if got := p.IsLowStock(); got != tt.expectedIsLowStock {
				t.Errorf("IsLowStock() = %v, expected %v", got, tt.expectedIsLowStock)
			}

			if got := p.RestockAlertStatus(); got != tt.expectedRestockAlert {
				t.Errorf("RestockAlertStatus() = %v, expected %v", got, tt.expectedRestockAlert)
			}
		})
	}
}

// -----------------------------------------------------------------------------
// 2. Uji Ambang Batas Default Berbasis Kategori (SRS 2.7 & Appendix C #4)
// -----------------------------------------------------------------------------

func TestRuleBased_DefaultMinStockByCategory(t *testing.T) {
	categoryTests := []struct {
		category string
		expected int
	}{
		{"Beras", 10},
		{"Beras Rojolele", 10},
		{"Minyak Goreng", 10},
		{"Minyak Sawit 2L", 10},
		{"Mi Instan", 20},
		{"Mie Instan Sedap", 20},
		{"Snack & Biskuit", 20},
		{"Minuman Kemasan", 10},
		{"Bumbu Dapur", 10},
		{"Gula Pasir", 5},
		{"Tepung Terigu", 5},
		{"Telur Ayam", 5},
		{"Lain-lain / Umum", 5},
	}

	for _, ct := range categoryTests {
		t.Run("Kategori "+ct.category, func(t *testing.T) {
			got := entity.DefaultMinStockByCategory(ct.category)
			if got != ct.expected {
				t.Errorf("DefaultMinStockByCategory(%q) = %d, expected %d", ct.category, got, ct.expected)
			}
		})
	}
}

// -----------------------------------------------------------------------------
// 3. Uji Perhitungan Defisit Stok (Rekomendasi Restock Minimum)
// -----------------------------------------------------------------------------

func TestRuleBased_DeficitStockCalculation(t *testing.T) {
	deficitTests := []struct {
		name     string
		stock    int
		minStock int
		expected int
	}{
		{"Defisit saat stok kurang dari min_stock (4 < 10)", 4, 10, 6},
		{"Defisit saat stok habis total (0 < 10)", 0, 10, 10},
		{"Defisit saat stok tepat di min_stock (10 == 10)", 10, 10, 0},
		{"Defisit nol saat stok aman di atas min_stock (15 > 10)", 15, 10, 0},
	}

	for _, dt := range deficitTests {
		t.Run(dt.name, func(t *testing.T) {
			p := &entity.Product{
				Stock:    dt.stock,
				MinStock: dt.minStock,
			}
			got := p.DeficitStock()
			if got != dt.expected {
				t.Errorf("DeficitStock() = %d, expected %d", got, dt.expected)
			}
		})
	}
}

// -----------------------------------------------------------------------------
// 4. Uji Service Layer: GetLowStockAlerts
// -----------------------------------------------------------------------------

func TestLowStockAlert_Service_GetAlerts(t *testing.T) {
	ctx := context.Background()
	repo := newMockProductRepoForLowStock()
	prodService := service.NewProductService(repo)

	// Masukkan 5 produk uji
	prod1 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Rojolele 5kg",
		Stock:     4,
		MinStock:  10, // Kurang 6
		IsActive:  true,
		SellPrice: 75000,
		BuyPrice:  68000,
	}
	prod2 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Minyak Goreng Bimoli 2L",
		Stock:     0,
		MinStock:  10, // Habis, kurang 10
		IsActive:  true,
		SellPrice: 36000,
		BuyPrice:  31000,
	}
	prod3 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Gula Pasir Gulaku 1kg",
		Stock:     5,
		MinStock:  5, // Tepat di batas, kurang 0
		IsActive:  true,
		SellPrice: 17500,
		BuyPrice:  15000,
	}
	prod4 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Mi Instan Indomie Goreng",
		Stock:     40,
		MinStock:  20, // Aman di atas batas
		IsActive:  true,
		SellPrice: 3500,
		BuyPrice:  2900,
	}
	prod5 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Kopi Kapal Api Nonaktif",
		Stock:     2,
		MinStock:  10, // Menipis tapi nonaktif
		IsActive:  false,
		SellPrice: 15000,
		BuyPrice:  12000,
	}

	_ = repo.Create(ctx, prod1)
	_ = repo.Create(ctx, prod2)
	_ = repo.Create(ctx, prod3)
	_ = repo.Create(ctx, prod4)
	_ = repo.Create(ctx, prod5)

	summary, err := prodService.GetLowStockAlerts(ctx)
	if err != nil {
		t.Fatalf("GetLowStockAlerts gagal: %v", err)
	}

	// Verifikasi total ringkasan
	// Prod 1 (menipis), Prod 2 (habis), Prod 3 (menipis) => TotalAlerts: 3 (Prod 4 aman, Prod 5 nonaktif)
	if summary.TotalAlerts != 3 {
		t.Errorf("Expected TotalAlerts = 3, got: %d", summary.TotalAlerts)
	}
	if summary.TotalLowStock != 2 {
		t.Errorf("Expected TotalLowStock = 2, got: %d", summary.TotalLowStock)
	}
	if summary.TotalOutOfStock != 1 {
		t.Errorf("Expected TotalOutOfStock = 1, got: %d", summary.TotalOutOfStock)
	}

	// Verifikasi rincian item
	for _, item := range summary.Items {
		if !item.IsLowStock {
			t.Errorf("Produk dalam low stock alerts wajib IsLowStock=true: %s", item.Name)
		}
		if item.Name == "Beras Rojolele 5kg" && item.DeficitStock != 6 {
			t.Errorf("Deficit Beras expected 6, got: %d", item.DeficitStock)
		}
		if item.Name == "Minyak Goreng Bimoli 2L" && item.RestockAlert != "Habis" {
			t.Errorf("RestockAlert Minyak expected 'Habis', got: %s", item.RestockAlert)
		}
	}
}

// -----------------------------------------------------------------------------
// 5. Uji HTTP Handler: GET /api/v1/products/low-stock & RBAC
// -----------------------------------------------------------------------------

func setupLowStockTestRouter(productUsecase usecase.ProductUsecase, mockRole entity.UserRole) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	handler := v1.NewProductHandler(productUsecase)

	// Middleware mock autentikasi sederhana
	authMock := func(c *gin.Context) {
		if mockRole == "" {
			c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"success": false, "message": "unauthorized"})
			return
		}
		if mockRole != entity.RoleOwner {
			c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
			return
		}
		c.Next()
	}

	v1Group := r.Group("/api/v1")
	{
		productGroup := v1Group.Group("/products")
		{
			productGroup.GET("/low-stock", authMock, handler.GetLowStockAlerts)
			productGroup.GET("/:id", handler.GetProduct)
		}
	}

	return r
}

func TestLowStockAlert_HTTPHandler_RBAC(t *testing.T) {
	ctx := context.Background()
	repo := newMockProductRepoForLowStock()
	prodService := service.NewProductService(repo)

	_ = repo.Create(ctx, &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Pulen 5kg",
		Stock:     3,
		MinStock:  10,
		IsActive:  true,
		SellPrice: 70000,
		BuyPrice:  62000,
	})

	t.Run("Akses diizinkan untuk peran Owner (200 OK)", func(t *testing.T) {
		router := setupLowStockTestRouter(prodService, entity.RoleOwner)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products/low-stock", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("Expected status 200, got: %d, body: %s", w.Code, w.Body.String())
		}

		var resp struct {
			Success bool                             `json:"success"`
			Message string                           `json:"message"`
			Data    response.LowStockSummaryResponse `json:"data"`
		}
		if err := json.Unmarshal(w.Body.Bytes(), &resp); err != nil {
			t.Fatalf("Gagal unmarshal response JSON: %v", err)
		}

		if !resp.Success {
			t.Errorf("Expected success = true")
		}
		if resp.Data.TotalAlerts != 1 {
			t.Errorf("Expected TotalAlerts = 1, got: %d", resp.Data.TotalAlerts)
		}
		if resp.Data.Items[0].RestockAlert != "Segera restock" {
			t.Errorf("Expected RestockAlert = 'Segera restock', got: %s", resp.Data.Items[0].RestockAlert)
		}
	})

	t.Run("Akses ditolak tanpa autentikasi (401 Unauthorized)", func(t *testing.T) {
		router := setupLowStockTestRouter(prodService, "")
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products/low-stock", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusUnauthorized {
			t.Errorf("Expected status 401, got: %d", w.Code)
		}
	})

	t.Run("Akses ditolak untuk peran Kasir (403 Forbidden)", func(t *testing.T) {
		router := setupLowStockTestRouter(prodService, entity.RoleKasir)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products/low-stock", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Errorf("Expected status 403, got: %d", w.Code)
		}
	})

	t.Run("Akses ditolak untuk peran Pembeli (403 Forbidden)", func(t *testing.T) {
		router := setupLowStockTestRouter(prodService, entity.RolePembeli)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products/low-stock", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Errorf("Expected status 403, got: %d", w.Code)
		}
	})
}
