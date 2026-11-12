// Unit test komprehensif katalog produk online publik (TMG-45 / PPL-12 / TMG-44)
package unit

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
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

// --- Mock Product Repository untuk Pengujian Katalog ---

type mockProductRepoForCatalog struct {
	mu       sync.Mutex
	products map[uuid.UUID]*entity.Product
}

func newMockProductRepoForCatalog() *mockProductRepoForCatalog {
	return &mockProductRepoForCatalog{
		products: make(map[uuid.UUID]*entity.Product),
	}
}

func (m *mockProductRepoForCatalog) Create(ctx context.Context, p *entity.Product) error {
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

func (m *mockProductRepoForCatalog) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, exists := m.products[id]
	if !exists {
		return nil, nil
	}
	clone := *p
	return &clone, nil
}

func (m *mockProductRepoForCatalog) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	var filtered []entity.Product
	for _, p := range m.products {
		// Filter IsActive
		if filter.IsActive != nil && p.IsActive != *filter.IsActive {
			continue
		}
		// Filter Search (nama atau deskripsi)
		if filter.Search != "" {
			query := strings.ToLower(filter.Search)
			nameMatch := strings.Contains(strings.ToLower(p.Name), query)
			descMatch := strings.Contains(strings.ToLower(p.Description), query)
			if !nameMatch && !descMatch {
				continue
			}
		}
		// Filter Category
		if filter.Category != "" {
			cat := p.Category
			if cat == "" {
				cat = "Sembako"
			}
			if !strings.EqualFold(cat, filter.Category) {
				continue
			}
		}
		// Filter InStockOnly
		if filter.InStockOnly != nil && *filter.InStockOnly && p.Stock <= 0 {
			continue
		}

		filtered = append(filtered, *p)
	}

	totalItems := int64(len(filtered))

	// Pagination
	page := filter.Page
	if page <= 0 {
		page = 1
	}
	limit := filter.Limit
	if limit <= 0 {
		limit = 10
	}
	offset := (page - 1) * limit

	if offset >= len(filtered) {
		return []entity.Product{}, totalItems, nil
	}

	end := offset + limit
	if end > len(filtered) {
		end = len(filtered)
	}

	return filtered[offset:end], totalItems, nil
}

func (m *mockProductRepoForCatalog) Update(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepoForCatalog) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.products, id)
	return nil
}

// -----------------------------------------------------------------------------
// 1. Uji Keamanan Data & Privasi Harga Beli (Data Privacy Tests)
// -----------------------------------------------------------------------------

func TestCatalog_DTO_DataPrivacy_NoWholesaleLeakage(t *testing.T) {
	creatorID := uuid.New()
	sampleProduct := &entity.Product{
		ID:          uuid.New(),
		Name:        "Beras Pandan Wangi 5kg",
		Description: "Beras pulen harum kemasan 5 kilogram",
		ImageURL:    "https://r2.tomugo.id/products/beras-pandan.webp",
		Category:    "Sembako",
		SellPrice:   78000,
		BuyPrice:    69000, // Harga modal rahasia toko kelontong
		Stock:       25,
		MinStock:    5, // Batas minimum restock internal
		Unit:        "karung",
		IsActive:    true,
		CreatedBy:   creatorID,
		CreatedAt:   time.Now(),
		UpdatedAt:   time.Now(),
	}

	catalogDTO := response.FromProductEntityToCatalog(sampleProduct)

	// Serialisasi ke JSON
	jsonBytes, err := json.Marshal(catalogDTO)
	if err != nil {
		t.Fatalf("Gagal serialize CatalogProductResponse ke JSON: %v", err)
	}

	var jsonMap map[string]any
	if err := json.Unmarshal(jsonBytes, &jsonMap); err != nil {
		t.Fatalf("Gagal unmarshal JSON bytes: %v", err)
	}

	// 1. Verifikasi ketat: field rahasia TIDAK BOLEH bocor ke publik
	if _, exists := jsonMap["buy_price"]; exists {
		t.Errorf("PELANGGARAN PRIVASI: 'buy_price' bocor pada payload respons katalog publik: %v", jsonMap["buy_price"])
	}
	if _, exists := jsonMap["min_stock"]; exists {
		t.Errorf("PELANGGARAN PRIVASI: 'min_stock' bocor pada payload respons katalog publik: %v", jsonMap["min_stock"])
	}
	if _, exists := jsonMap["created_by"]; exists {
		t.Errorf("PELANGGARAN PRIVASI: 'created_by' bocor pada payload respons katalog publik: %v", jsonMap["created_by"])
	}

	// 2. Verifikasi field wajib katalog pembeli tersedia
	requiredFields := []string{"id", "name", "description", "image_url", "category", "sell_price", "stock", "unit", "is_in_stock", "stock_status", "is_active"}
	for _, field := range requiredFields {
		if _, exists := jsonMap[field]; !exists {
			t.Errorf("Field wajib '%s' hilang dari payload respons katalog", field)
		}
	}
}

// -----------------------------------------------------------------------------
// 2. Uji Status Stok & Kategori Default (TMG-44 Acceptance Criteria)
// -----------------------------------------------------------------------------

func TestCatalog_DTO_StockStatusMapping(t *testing.T) {
	t.Run("Barang tersedia dengan stok positif", func(t *testing.T) {
		prod := &entity.Product{
			ID:        uuid.New(),
			Name:      "Minyak Goreng SunCo 2L",
			Stock:     12,
			SellPrice: 38000,
			Category:  "Minyak & Bumbu",
			IsActive:  true,
		}

		dto := response.FromProductEntityToCatalog(prod)
		if !dto.IsInStock {
			t.Errorf("Expected IsInStock = true untuk stok > 0, didapat: %v", dto.IsInStock)
		}
		if dto.StockStatus != "Tersedia" {
			t.Errorf("Expected StockStatus = 'Tersedia', didapat: %s", dto.StockStatus)
		}
		if dto.Category != "Minyak & Bumbu" {
			t.Errorf("Expected Category = 'Minyak & Bumbu', didapat: %s", dto.Category)
		}
	})

	t.Run("Barang habis dengan stok nol ditandai Habis (AC3 TMG-44)", func(t *testing.T) {
		prod := &entity.Product{
			ID:        uuid.New(),
			Name:      "Telur Ayam 1kg",
			Stock:     0,
			SellPrice: 28000,
			Category:  "",
			IsActive:  true,
		}

		dto := response.FromProductEntityToCatalog(prod)
		if dto.IsInStock {
			t.Errorf("Expected IsInStock = false untuk stok == 0, didapat: %v", dto.IsInStock)
		}
		if dto.StockStatus != "Habis" {
			t.Errorf("Expected StockStatus = 'Habis' sesuai kriteria penerimaan TMG-44, didapat: %s", dto.StockStatus)
		}
		// Default kategori fallback ke Sembako jika kosong
		if dto.Category != "Sembako" {
			t.Errorf("Expected fallback Category = 'Sembako', didapat: %s", dto.Category)
		}
	})
}

// -----------------------------------------------------------------------------
// 3. Uji Service Layer: ListCatalog & GetCatalogProductByID
// -----------------------------------------------------------------------------

func TestCatalog_Service_ListAndFilter(t *testing.T) {
	ctx := context.Background()
	repo := newMockProductRepoForCatalog()
	catalogService := service.NewProductService(repo)

	// Isi produk awal ke repo
	prod1 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Rojolele 5kg",
		Category:  "Sembako",
		SellPrice: 72000,
		BuyPrice:  65000,
		Stock:     15,
		IsActive:  true,
	}
	prod2 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Minyak Goreng Bimoli 2L",
		Category:  "Sembako",
		SellPrice: 36000,
		BuyPrice:  31000,
		Stock:     0, // Stok habis
		IsActive:  true,
	}
	prod3 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Kopi Kapal Api Special Mix",
		Category:  "Minuman",
		SellPrice: 15000,
		BuyPrice:  12000,
		Stock:     30,
		IsActive:  true,
	}
	prod4 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Produk Tersembunyi Nonaktif",
		Category:  "Sembako",
		SellPrice: 10000,
		BuyPrice:  8000,
		Stock:     50,
		IsActive:  false, // Non-aktif (tidak boleh muncul di katalog publik)
	}

	_ = repo.Create(ctx, prod1)
	_ = repo.Create(ctx, prod2)
	_ = repo.Create(ctx, prod3)
	_ = repo.Create(ctx, prod4)

	t.Run("Katalog publik hanya menampilkan produk aktif", func(t *testing.T) {
		res, err := catalogService.ListCatalog(ctx, repository.ProductFilter{Page: 1, Limit: 10})
		if err != nil {
			t.Fatalf("ListCatalog gagal: %v", err)
		}
		if res.Pagination.TotalItems != 3 {
			t.Errorf("Expected 3 produk aktif pada katalog, didapat: %d", res.Pagination.TotalItems)
		}
		items := res.Items.([]response.CatalogProductResponse)
		for _, item := range items {
			if !item.IsActive {
				t.Errorf("Produk non-aktif tidak boleh muncul di katalog: %s", item.Name)
			}
		}
	})

	t.Run("Pencarian kata kunci (Search)", func(t *testing.T) {
		res, err := catalogService.ListCatalog(ctx, repository.ProductFilter{
			Search: "Bimoli",
			Page:   1,
			Limit:  10,
		})
		if err != nil {
			t.Fatalf("ListCatalog search gagal: %v", err)
		}
		if res.Pagination.TotalItems != 1 {
			t.Fatalf("Expected 1 produk cocok dengan 'Bimoli', didapat: %d", res.Pagination.TotalItems)
		}
		items := res.Items.([]response.CatalogProductResponse)
		if items[0].Name != "Minyak Goreng Bimoli 2L" {
			t.Errorf("Nama produk tidak sesuai: %s", items[0].Name)
		}
	})

	t.Run("Filter berdasarkan kategori (Category Filter)", func(t *testing.T) {
		res, err := catalogService.ListCatalog(ctx, repository.ProductFilter{
			Category: "Minuman",
			Page:     1,
			Limit:    10,
		})
		if err != nil {
			t.Fatalf("ListCatalog filter category gagal: %v", err)
		}
		if res.Pagination.TotalItems != 1 {
			t.Fatalf("Expected 1 produk dalam kategori 'Minuman', didapat: %d", res.Pagination.TotalItems)
		}
		items := res.Items.([]response.CatalogProductResponse)
		if items[0].Name != "Kopi Kapal Api Special Mix" {
			t.Errorf("Nama produk tidak cocok: %s", items[0].Name)
		}
	})

	t.Run("Filter hanya barang berstok (InStockOnly)", func(t *testing.T) {
		inStock := true
		res, err := catalogService.ListCatalog(ctx, repository.ProductFilter{
			InStockOnly: &inStock,
			Page:        1,
			Limit:       10,
		})
		if err != nil {
			t.Fatalf("ListCatalog inStockOnly gagal: %v", err)
		}
		// Dari 3 produk aktif (Beras=15, Minyak=0, Kopi=30), yang berstok hanya 2
		if res.Pagination.TotalItems != 2 {
			t.Errorf("Expected 2 produk berstok > 0, didapat: %d", res.Pagination.TotalItems)
		}
		items := res.Items.([]response.CatalogProductResponse)
		for _, item := range items {
			if !item.IsInStock || item.Stock <= 0 {
				t.Errorf("Produk tanpa stok tidak boleh ada saat in_stock_only=true: %s", item.Name)
			}
		}
	})

	t.Run("Paginasi halaman (Pagination)", func(t *testing.T) {
		resPage1, err := catalogService.ListCatalog(ctx, repository.ProductFilter{Page: 1, Limit: 2})
		if err != nil {
			t.Fatalf("Page 1 gagal: %v", err)
		}
		if len(resPage1.Items.([]response.CatalogProductResponse)) != 2 {
			t.Errorf("Expected 2 items di page 1, didapat: %d", len(resPage1.Items.([]response.CatalogProductResponse)))
		}
		if resPage1.Pagination.TotalPages != 2 || resPage1.Pagination.Page != 1 {
			t.Errorf("Expected Page=1 & TotalPages=2, didapat: Page=%d TotalPages=%d", resPage1.Pagination.Page, resPage1.Pagination.TotalPages)
		}

		resPage2, err := catalogService.ListCatalog(ctx, repository.ProductFilter{Page: 2, Limit: 2})
		if err != nil {
			t.Fatalf("Page 2 gagal: %v", err)
		}
		if len(resPage2.Items.([]response.CatalogProductResponse)) != 1 {
			t.Errorf("Expected 1 item di page 2, didapat: %d", len(resPage2.Items.([]response.CatalogProductResponse)))
		}
		if resPage2.Pagination.TotalPages != 2 || resPage2.Pagination.Page != 2 {
			t.Errorf("Expected Page=2 & TotalPages=2, didapat: Page=%d TotalPages=%d", resPage2.Pagination.Page, resPage2.Pagination.TotalPages)
		}
	})
}

func TestCatalog_Service_GetCatalogProductByID(t *testing.T) {
	ctx := context.Background()
	repo := newMockProductRepoForCatalog()
	catalogService := service.NewProductService(repo)

	activeID := uuid.New()
	inactiveID := uuid.New()

	_ = repo.Create(ctx, &entity.Product{
		ID:        activeID,
		Name:      "Beras Pulen Cianjur 5kg",
		SellPrice: 75000,
		BuyPrice:  66000,
		Stock:     20,
		IsActive:  true,
	})

	_ = repo.Create(ctx, &entity.Product{
		ID:        inactiveID,
		Name:      "Barang Ditarik dari Peredaran",
		SellPrice: 50000,
		Stock:     10,
		IsActive:  false,
	})

	t.Run("Berhasil mengambil produk aktif", func(t *testing.T) {
		prod, err := catalogService.GetCatalogProductByID(ctx, activeID)
		if err != nil {
			t.Fatalf("GetCatalogProductByID gagal: %v", err)
		}
		if prod.ID != activeID {
			t.Errorf("ID produk tidak sesuai: expected %s, got %s", activeID, prod.ID)
		}
		if prod.Name != "Beras Pulen Cianjur 5kg" {
			t.Errorf("Nama produk tidak sesuai: %s", prod.Name)
		}
	})

	t.Run("Produk nonaktif mengembalikan not found", func(t *testing.T) {
		_, err := catalogService.GetCatalogProductByID(ctx, inactiveID)
		if err == nil {
			t.Fatalf("Expected error untuk produk nonaktif, namun tidak ada error")
		}
	})

	t.Run("ID tidak ditemukan mengembalikan not found", func(t *testing.T) {
		randomID := uuid.New()
		_, err := catalogService.GetCatalogProductByID(ctx, randomID)
		if err == nil {
			t.Fatalf("Expected error untuk random UUID, namun tidak ada error")
		}
	})
}

// -----------------------------------------------------------------------------
// 4. Uji HTTP Handler Endpoints (/api/v1/catalog & /api/v1/catalog/:id)
// -----------------------------------------------------------------------------

func setupCatalogTestRouter(productUsecase usecase.ProductUsecase) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	handler := v1.NewProductHandler(productUsecase)

	v1Group := r.Group("/api/v1")
	{
		catalogGroup := v1Group.Group("/catalog")
		{
			catalogGroup.GET("", handler.ListCatalog)
			catalogGroup.GET("/:id", handler.GetCatalogProduct)
		}
	}

	return r
}

func TestCatalog_HTTPHandler_ListAndDetail(t *testing.T) {
	ctx := context.Background()
	repo := newMockProductRepoForCatalog()
	productService := service.NewProductService(repo)
	router := setupCatalogTestRouter(productService)

	targetID := uuid.New()
	sampleProduct := &entity.Product{
		ID:          targetID,
		Name:        "Gula Pasir Gulaku 1kg",
		Description: "Gula tebu murni premium kemasan 1kg",
		ImageURL:    "https://r2.tomugo.id/products/gulaku.webp",
		Category:    "Sembako",
		SellPrice:   17500,
		BuyPrice:    15000,
		Stock:       40,
		Unit:        "kg",
		IsActive:    true,
	}
	_ = repo.Create(ctx, sampleProduct)

	t.Run("GET /api/v1/catalog berhasil mengembalikan daftar tanpa harga beli", func(t *testing.T) {
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/catalog?page=1&limit=10&category=Sembako", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("Expected status 200, got: %d, body: %s", w.Code, w.Body.String())
		}

		bodyStr := w.Body.String()
		if strings.Contains(bodyStr, "buy_price") {
			t.Errorf("Kebocoran rahasia harga beli pada GET /api/v1/catalog: %s", bodyStr)
		}
		if !strings.Contains(bodyStr, "Gula Pasir Gulaku 1kg") {
			t.Errorf("Nama produk tidak ditemukan pada respons: %s", bodyStr)
		}
		if !strings.Contains(bodyStr, "\"stock_status\":\"Tersedia\"") {
			t.Errorf("Stock status 'Tersedia' tidak ditemukan pada respons: %s", bodyStr)
		}
	})

	t.Run("GET /api/v1/catalog/:id berhasil mengembalikan detail produk", func(t *testing.T) {
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/catalog/"+targetID.String(), nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("Expected status 200, got: %d, body: %s", w.Code, w.Body.String())
		}

		bodyStr := w.Body.String()
		if strings.Contains(bodyStr, "buy_price") {
			t.Errorf("Kebocoran rahasia harga beli pada GET /api/v1/catalog/:id: %s", bodyStr)
		}
		if !strings.Contains(bodyStr, "Gula Pasir Gulaku 1kg") {
			t.Errorf("Detail produk tidak sesuai: %s", bodyStr)
		}
	})

	t.Run("GET /api/v1/catalog/:id format UUID tidak valid mengembalikan 400 Bad Request", func(t *testing.T) {
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/catalog/bukan-uuid-valid", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusBadRequest {
			t.Errorf("Expected status 400 untuk format UUID tidak valid, got: %d", w.Code)
		}
	})

	t.Run("GET /api/v1/catalog/:id UUID tidak ditemukan mengembalikan 404 Not Found", func(t *testing.T) {
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/catalog/"+uuid.New().String(), nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusNotFound {
			t.Errorf("Expected status 404 untuk UUID tidak terdaftar, got: %d", w.Code)
		}
	})
}
