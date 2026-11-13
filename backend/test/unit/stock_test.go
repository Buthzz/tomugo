// Unit test komprehensif logika bisnis manajemen stok, pengurangan otomatis, dan mutasi stok (TMG-35 / PPL-06, PPL-07)
package unit

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/service"
)

// --- Mock Repositories untuk Unit Testing ---

type mockProductRepository struct {
	mu       sync.Mutex
	products map[uuid.UUID]*entity.Product
}

func newMockProductRepository() *mockProductRepository {
	return &mockProductRepository{
		products: make(map[uuid.UUID]*entity.Product),
	}
}

func (m *mockProductRepository) Create(ctx context.Context, p *entity.Product) error {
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

func (m *mockProductRepository) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, exists := m.products[id]
	if !exists {
		return nil, nil
	}
	clone := *p
	return &clone, nil
}

func (m *mockProductRepository) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.Product
	for _, p := range m.products {
		list = append(list, *p)
	}
	return list, int64(len(list)), nil
}

func (m *mockProductRepository) Update(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if _, exists := m.products[p.ID]; !exists {
		return errors.New("produk tidak ditemukan")
	}
	p.UpdatedAt = time.Now()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepository) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.products, id)
	return nil
}

type mockStockRepository struct {
	mu          sync.Mutex
	movements   []entity.StockMovement
	productRepo *mockProductRepository
}

func newMockStockRepository(productRepo *mockProductRepository) *mockStockRepository {
	return &mockStockRepository{
		movements:   make([]entity.StockMovement, 0),
		productRepo: productRepo,
	}
}

func (m *mockStockRepository) RecordMovement(ctx context.Context, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if movement.ID == uuid.Nil {
		movement.ID = uuid.New()
	}
	movement.CreatedAt = time.Now()
	m.movements = append(m.movements, *movement)
	return nil
}

func (m *mockStockRepository) GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var result []entity.StockMovement
	for _, mov := range m.movements {
		if mov.ProductID == productID {
			result = append(result, mov)
		}
	}
	total := int64(len(result))
	return result, total, nil
}

func (m *mockStockRepository) DeductStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	m.productRepo.mu.Lock()
	defer m.productRepo.mu.Unlock()

	p, exists := m.productRepo.products[productID]
	if !exists {
		return errors.New("produk tidak ditemukan")
	}

	if p.Stock < quantity {
		return entity.ErrInsufficientStock
	}

	p.Stock -= quantity
	p.UpdatedAt = time.Now()

	if movement.ID == uuid.Nil {
		movement.ID = uuid.New()
	}
	movement.CreatedAt = time.Now()
	m.movements = append(m.movements, *movement)
	return nil
}

func (m *mockStockRepository) AddStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	m.productRepo.mu.Lock()
	defer m.productRepo.mu.Unlock()

	p, exists := m.productRepo.products[productID]
	if !exists {
		return errors.New("produk tidak ditemukan")
	}

	p.Stock += quantity
	p.UpdatedAt = time.Now()

	if movement.ID == uuid.Nil {
		movement.ID = uuid.New()
	}
	movement.CreatedAt = time.Now()
	m.movements = append(m.movements, *movement)
	return nil
}

// --- 1. Pengujian Domain Entity Product: Logika Stok ---

func TestProductStockDomain_DeductStockSuccess(t *testing.T) {
	product := entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Premium 5kg",
		Stock:     20,
		MinStock:  5,
		IsActive:  true,
		SellPrice: 75000,
	}

	err := product.DeductStock(5)
	if err != nil {
		t.Fatalf("Pengurangan stok yang valid menghasilkan error tak terduga: %v", err)
	}

	if product.Stock != 15 {
		t.Errorf("Diharapkan sisa stok 15, namun didapatkan: %d", product.Stock)
	}
}

func TestProductStockDomain_DeductStockInsufficient(t *testing.T) {
	product := entity.Product{
		ID:       uuid.New(),
		Name:     "Minyak Goreng 2L",
		Stock:    3,
		MinStock: 2,
	}

	err := product.DeductStock(5)
	if err == nil {
		t.Fatal("Diharapkan error saat pengurangan stok melebihi stok yang ada")
	}

	if !errors.Is(err, entity.ErrInsufficientStock) {
		t.Errorf("Diharapkan error ErrInsufficientStock, didapatkan: %v", err)
	}

	if product.Stock != 3 {
		t.Errorf("Stok produk tidak boleh berubah jika gagal, namun didapatkan: %d", product.Stock)
	}
}

func TestProductStockDomain_DeductStockInvalidQuantity(t *testing.T) {
	product := entity.Product{
		ID:    uuid.New(),
		Stock: 10,
	}

	testCases := []struct {
		name     string
		quantity int
	}{
		{"Kuantitas nol", 0},
		{"Kuantitas negatif", -5},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			err := product.DeductStock(tc.quantity)
			if !errors.Is(err, entity.ErrInvalidQuantity) {
				t.Errorf("Diharapkan ErrInvalidQuantity untuk kuantitas %d, didapatkan: %v", tc.quantity, err)
			}
		})
	}
}

func TestProductStockDomain_AddStockSuccess(t *testing.T) {
	product := entity.Product{
		ID:    uuid.New(),
		Name:  "Gula Pasir 1kg",
		Stock: 10,
	}

	err := product.AddStock(15)
	if err != nil {
		t.Fatalf("Penambahan stok valid menghasilkan error: %v", err)
	}

	if product.Stock != 25 {
		t.Errorf("Diharapkan stok bertambah menjadi 25, didapatkan: %d", product.Stock)
	}
}

func TestProductStockDomain_AddStockInvalidQuantity(t *testing.T) {
	product := entity.Product{Stock: 10}
	err := product.AddStock(0)
	if !errors.Is(err, entity.ErrInvalidQuantity) {
		t.Errorf("Diharapkan ErrInvalidQuantity saat menambah stok <= 0, didapatkan: %v", err)
	}
}

func TestProductStockDomain_HasSufficientStock(t *testing.T) {
	product := entity.Product{Stock: 10}

	if !product.HasSufficientStock(5) {
		t.Error("Diharapkan true untuk kuantitas 5 pada stok 10")
	}
	if !product.HasSufficientStock(10) {
		t.Error("Diharapkan true untuk kuantitas sama persis dengan stok")
	}
	if product.HasSufficientStock(11) {
		t.Error("Diharapkan false untuk kuantitas melebihi stok")
	}
	if product.HasSufficientStock(0) {
		t.Error("Diharapkan false untuk kuantitas 0")
	}
}

func TestProductStockDomain_IsLowStock(t *testing.T) {
	product := entity.Product{
		Stock:    5,
		MinStock: 5,
	}

	if !product.IsLowStock() {
		t.Error("Diharapkan true jika stock sama dengan min_stock (PPL-08)")
	}

	product.Stock = 3
	if !product.IsLowStock() {
		t.Error("Diharapkan true jika stock kurang dari min_stock")
	}

	product.Stock = 12
	if product.IsLowStock() {
		t.Error("Diharapkan false jika stock lebih besar dari min_stock")
	}
}

// --- 2. Pengujian Domain Entity Stock Movement: Validasi & Audit ---

func TestStockMovement_TypeValidation(t *testing.T) {
	validTypes := []entity.StockMovementType{
		entity.MovementTypeIn,
		entity.MovementTypeOut,
		entity.MovementTypeAdjustment,
	}

	for _, vt := range validTypes {
		if !vt.IsValid() {
			t.Errorf("Tipe mutasi stok sah %s dianggap tidak valid", vt)
		}
	}

	invalidTypes := []entity.StockMovementType{
		"unknown",
		"sale",
		"purchase",
		"",
	}

	for _, it := range invalidTypes {
		if it.IsValid() {
			t.Errorf("Tipe mutasi stok tidak sah %s dianggap valid", it)
		}
	}
}

func TestStockMovement_ValidationRules(t *testing.T) {
	prodID := uuid.New()
	userID := uuid.New()

	validMovement := entity.StockMovement{
		ProductID:     prodID,
		Type:          entity.MovementTypeOut,
		Quantity:      2,
		ReferenceType: "pos_transaction",
		CreatedBy:     userID,
	}

	if err := validMovement.Validate(); err != nil {
		t.Errorf("Mutasi stok valid ditolak: %v", err)
	}

	// Kasus tanpa product_id
	noProd := validMovement
	noProd.ProductID = uuid.Nil
	if err := noProd.Validate(); err == nil {
		t.Error("Diharapkan error saat product_id kosong")
	}

	// Kasus tanpa operator / created_by
	noUser := validMovement
	noUser.CreatedBy = uuid.Nil
	if err := noUser.Validate(); err == nil {
		t.Error("Diharapkan error saat created_by kosong")
	}

	// Kasus kuantitas <= 0
	zeroQty := validMovement
	zeroQty.Quantity = 0
	if err := zeroQty.Validate(); err == nil {
		t.Error("Diharapkan error saat kuantitas mutasi 0")
	}

	// Kasus tipe mutasi salah
	wrongType := validMovement
	wrongType.Type = "invalid_type"
	if err := wrongType.Validate(); err == nil {
		t.Error("Diharapkan error saat tipe mutasi salah")
	}
}

// --- 3. Pengujian Stock Service Usecase: Pengurangan, Restock, & Audit ---

func TestStockService_DeductStock_Success(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	ownerID := uuid.New()
	cashierID := uuid.New()

	prod := &entity.Product{
		Name:      "Kopi Bubuk 250g",
		SellPrice: 15000,
		BuyPrice:  12000,
		Stock:     50,
		MinStock:  5,
		IsActive:  true,
		CreatedBy: ownerID,
	}
	_ = prodRepo.Create(ctx, prod)

	refID := uuid.New()
	req := request.DeductStockRequest{
		ProductID:     prod.ID,
		Quantity:      10,
		ReferenceType: "pos_transaction",
		ReferenceID:   &refID,
		OperatorID:    cashierID,
		Notes:         "Penjualan Kasir POS",
	}

	movement, err := stockSvc.DeductStock(ctx, req)
	if err != nil {
		t.Fatalf("Pengurangan stok kasir gagal: %v", err)
	}

	if movement.Quantity != 10 {
		t.Errorf("Kuantitas mutasi diharapkan 10, didapatkan: %d", movement.Quantity)
	}
	if movement.Type != entity.MovementTypeOut {
		t.Errorf("Tipe mutasi diharapkan 'out', didapatkan: %s", movement.Type)
	}

	// Verifikasi stok berkurang di repository
	updatedProd, _ := prodRepo.FindByID(ctx, prod.ID)
	if updatedProd.Stock != 40 {
		t.Errorf("Diharapkan sisa stok 40, didapatkan: %d", updatedProd.Stock)
	}
}

func TestStockService_DeductStock_InsufficientStock(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	prod := &entity.Product{
		Name:      "Susu Kotak 1L",
		Stock:     2,
		MinStock:  5,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	req := request.DeductStockRequest{
		ProductID:     prod.ID,
		Quantity:      5,
		ReferenceType: "pos_transaction",
		OperatorID:    uuid.New(),
	}

	movement, err := stockSvc.DeductStock(ctx, req)
	if err == nil {
		t.Fatal("Diharapkan error saat permintaan melebihi stok yang ada")
	}

	var appErr *appErrors.AppError
	if errors.As(err, &appErr) {
		if appErr.Code != appErrors.ErrCodeInsufficientStock {
			t.Errorf("Diharapkan error code %s, didapatkan %s", appErrors.ErrCodeInsufficientStock, appErr.Code)
		}
	} else {
		t.Errorf("Diharapkan error bertipe *appErrors.AppError, didapatkan: %v", err)
	}

	if movement != nil {
		t.Error("Movement harus nil saat operasi gagal")
	}

	// Pastikan stok tidak berubah sama sekali
	persisted, _ := prodRepo.FindByID(ctx, prod.ID)
	if persisted.Stock != 2 {
		t.Errorf("Stok harus tetap 2, didapatkan: %d", persisted.Stock)
	}
}

func TestStockService_DeductStock_ProductNotFound(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	req := request.DeductStockRequest{
		ProductID:     uuid.New(),
		Quantity:      1,
		ReferenceType: "pos_transaction",
		OperatorID:    uuid.New(),
	}

	_, err := stockSvc.DeductStock(ctx, req)
	if err == nil {
		t.Fatal("Diharapkan error saat produk tidak ditemukan")
	}

	var appErr *appErrors.AppError
	if errors.As(err, &appErr) {
		if appErr.Code != appErrors.ErrCodeProductNotFound {
			t.Errorf("Diharapkan error code %s, didapatkan: %s", appErrors.ErrCodeProductNotFound, appErr.Code)
		}
	}
}

func TestStockService_AddStock_Success(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	prod := &entity.Product{
		Name:      "Biskuit Gandum",
		Stock:     15,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	req := request.AddStockRequest{
		ProductID:  prod.ID,
		Quantity:   30,
		OperatorID: uuid.New(),
		Notes:      "Restock dari supplier",
	}

	movement, err := stockSvc.AddStock(ctx, req)
	if err != nil {
		t.Fatalf("Restock gagal: %v", err)
	}

	if movement.Quantity != 30 {
		t.Errorf("Kuantitas mutasi diharapkan 30, didapatkan: %d", movement.Quantity)
	}
	if movement.Type != entity.MovementTypeIn {
		t.Errorf("Tipe mutasi diharapkan 'in', didapatkan: %s", movement.Type)
	}

	updatedProd, _ := prodRepo.FindByID(ctx, prod.ID)
	if updatedProd.Stock != 45 {
		t.Errorf("Diharapkan stok bertambah menjadi 45, didapatkan: %d", updatedProd.Stock)
	}
}

func TestStockService_AdjustStock_Success(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	prod := &entity.Product{
		Name:      "Sabun Cuci Piring",
		Stock:     20,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	req := request.AdjustStockRequest{
		ProductID:  prod.ID,
		NewStock:   18,
		OperatorID: uuid.New(),
		Reason:     "Stok opname akhir pekan: 2 botol bocor",
	}

	movement, err := stockSvc.AdjustStock(ctx, req)
	if err != nil {
		t.Fatalf("AdjustStock gagal: %v", err)
	}

	if movement.Quantity != 2 {
		t.Errorf("Kuantitas penyesuaian diharapkan 2 (selisih), didapatkan: %d", movement.Quantity)
	}
	if movement.Type != entity.MovementTypeAdjustment {
		t.Errorf("Tipe mutasi diharapkan 'adjustment', didapatkan: %s", movement.Type)
	}

	updatedProd, _ := prodRepo.FindByID(ctx, prod.ID)
	if updatedProd.Stock != 18 {
		t.Errorf("Diharapkan stok diperbarui menjadi 18, didapatkan: %d", updatedProd.Stock)
	}
}

func TestStockService_AdjustStock_NegativeStockRejected(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	prod := &entity.Product{
		Name:      "Sikat Gigi",
		Stock:     10,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	req := request.AdjustStockRequest{
		ProductID:  prod.ID,
		NewStock:   -5,
		OperatorID: uuid.New(),
		Reason:     "Input stok negatif salah",
	}

	_, err := stockSvc.AdjustStock(ctx, req)
	if err == nil {
		t.Fatal("Diharapkan error saat penyesuaian stok baru bernilai negatif")
	}

	var appErr *appErrors.AppError
	if errors.As(err, &appErr) {
		if appErr.Code != appErrors.ErrCodeNegativeStockDisallowed {
			t.Errorf("Diharapkan error code %s, didapatkan: %s", appErrors.ErrCodeNegativeStockDisallowed, appErr.Code)
		}
	}
}

// --- 4. Pengujian Konkurensi & Reversal (Rollback Simulation) ---

func TestStockManagement_ConcurrentDeductionSimulation(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	initialStock := 10
	prod := &entity.Product{
		Name:      "Garam Dapur 500g",
		Stock:     initialStock,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	// Simulasi 15 transaksi kasir konkuren, masing-masing meminta 1 barang
	numGoroutines := 15
	var wg sync.WaitGroup
	successCount := 0
	failCount := 0
	var countMu sync.Mutex

	for i := 0; i < numGoroutines; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			req := request.DeductStockRequest{
				ProductID:     prod.ID,
				Quantity:      1,
				ReferenceType: "pos_transaction",
				OperatorID:    uuid.New(),
			}
			_, err := stockSvc.DeductStock(ctx, req)
			countMu.Lock()
			if err == nil {
				successCount++
			} else {
				failCount++
			}
			countMu.Unlock()
		}()
	}

	wg.Wait()

	if successCount != initialStock {
		t.Errorf("Jumlah transaksi sukses harus sama dengan initialStock (%d), didapatkan: %d", initialStock, successCount)
	}

	if failCount != (numGoroutines - initialStock) {
		t.Errorf("Jumlah transaksi gagal akibat stok habis harus %d, didapatkan: %d", numGoroutines-initialStock, failCount)
	}

	finalProd, _ := prodRepo.FindByID(ctx, prod.ID)
	if finalProd.Stock != 0 {
		t.Errorf("Stok akhir harus 0 (tidak boleh negatif), didapatkan: %d", finalProd.Stock)
	}
}

func TestStockManagement_RollbackReversal(t *testing.T) {
	prodRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(prodRepo)
	stockSvc := service.NewStockService(prodRepo, stockRepo)

	ctx := context.Background()
	prod := &entity.Product{
		Name:      "Teh Celup Kotak",
		Stock:     25,
		IsActive:  true,
		CreatedBy: uuid.New(),
	}
	_ = prodRepo.Create(ctx, prod)

	// 1. Kasir potong 5 stok untuk transaksi
	reqDeduct := request.DeductStockRequest{
		ProductID:     prod.ID,
		Quantity:      5,
		ReferenceType: "pos_transaction",
		OperatorID:    uuid.New(),
	}
	_, err := stockSvc.DeductStock(ctx, reqDeduct)
	if err != nil {
		t.Fatalf("Pemotongan stok awal gagal: %v", err)
	}

	afterDeduct, _ := prodRepo.FindByID(ctx, prod.ID)
	if afterDeduct.Stock != 20 {
		t.Errorf("Stok setelah dipotong harus 20, didapatkan: %d", afterDeduct.Stock)
	}

	// 2. Transaksi dibatalkan (customer batal beli / kartu ditolak) -> Kembalikan stok (reversal)
	reqReversal := request.AddStockRequest{
		ProductID:  prod.ID,
		Quantity:   5,
		OperatorID: uuid.New(),
		Notes:      "Kompensasi pembatalan transaksi kasir",
	}
	_, err = stockSvc.AddStock(ctx, reqReversal)
	if err != nil {
		t.Fatalf("Pengembalian stok gagal: %v", err)
	}

	afterReversal, _ := prodRepo.FindByID(ctx, prod.ID)
	if afterReversal.Stock != 25 {
		t.Errorf("Stok harus kembali utuh 25 setelah pembatalan, didapatkan: %d", afterReversal.Stock)
	}
}
