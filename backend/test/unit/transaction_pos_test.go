// Unit test komprehensif logika transaksi kasir (POS), perhitungan total, kembalian otomatis, dan struk nota (TMG-38, TMG-39, TMG-41, TMG-43)
package unit

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/service"
)

// --- Mock Transaction Repository ---

type mockTransactionRepository struct {
	mu           sync.Mutex
	transactions map[uuid.UUID]*entity.Transaction
	byCode       map[string]*entity.Transaction
}

func newMockTransactionRepository() *mockTransactionRepository {
	return &mockTransactionRepository{
		transactions: make(map[uuid.UUID]*entity.Transaction),
		byCode:       make(map[string]*entity.Transaction),
	}
}

func (m *mockTransactionRepository) Create(ctx context.Context, tx *entity.Transaction) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	if tx.ID == uuid.Nil {
		tx.ID = uuid.New()
	}
	if tx.CreatedAt.IsZero() {
		tx.CreatedAt = time.Now()
	}
	tx.UpdatedAt = tx.CreatedAt

	clone := *tx
	// clone items
	itemsClone := make([]entity.TransactionItem, len(tx.Items))
	copy(itemsClone, tx.Items)
	clone.Items = itemsClone

	m.transactions[tx.ID] = &clone
	m.byCode[tx.Code] = &clone
	return nil
}

func (m *mockTransactionRepository) FindByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	tx, exists := m.transactions[id]
	if !exists {
		return nil, nil
	}
	clone := *tx
	return &clone, nil
}

func (m *mockTransactionRepository) FindByCode(ctx context.Context, code string) (*entity.Transaction, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	tx, exists := m.byCode[code]
	if !exists {
		return nil, nil
	}
	clone := *tx
	return &clone, nil
}

func (m *mockTransactionRepository) FindAll(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	var list []entity.Transaction
	for _, tx := range m.transactions {
		if filter.CashierID != nil && tx.CashierID != *filter.CashierID {
			continue
		}
		list = append(list, *tx)
	}
	return list, int64(len(list)), nil
}

// --- Mock User Repository ---

type mockUserRepoForTx struct {
	users map[uuid.UUID]*entity.User
}

func (m *mockUserRepoForTx) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	u, exists := m.users[id]
	if !exists {
		return nil, nil
	}
	return u, nil
}

func (m *mockUserRepoForTx) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	return nil, nil
}

func (m *mockUserRepoForTx) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	return nil, nil
}

func (m *mockUserRepoForTx) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	if m.users == nil {
		m.users = make(map[uuid.UUID]*entity.User)
	}
	m.users[user.ID] = user
	return user, nil
}

func (m *mockUserRepoForTx) Update(ctx context.Context, user *entity.User) error {
	return nil
}

func (m *mockUserRepoForTx) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		if u.Role == entity.RoleKasir {
			list = append(list, u)
		}
	}
	return list, nil
}

func (m *mockUserRepoForTx) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	if m.users == nil {
		m.users = make(map[uuid.UUID]*entity.User)
	}
	cashier.Role = entity.RoleKasir
	cashier.IsActive = true
	m.users[cashier.ID] = cashier
	return cashier, nil
}

func (m *mockUserRepoForTx) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	if u, exists := m.users[cashier.ID]; exists {
		u.Name = cashier.Name
		u.Email = cashier.Email
		u.Phone = cashier.Phone
	}
	return nil
}

func (m *mockUserRepoForTx) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	if u, exists := m.users[id]; exists {
		u.IsActive = isActive
	}
	return nil
}

func (m *mockUserRepoForTx) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	delete(m.users, id)
	return nil
}

func (m *mockUserRepoForTx) FindAll(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		list = append(list, u)
	}
	return list, nil
}

func (m *mockUserRepoForTx) UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error) {
	if u, exists := m.users[id]; exists {
		u.Role = role
		u.IsActive = isActive
		return u, nil
	}
	return nil, nil
}

// --- Test 1: Entitas Domain & Perhitungan Uang Bilangan Bulat (TMG-38, TMG-39) ---

func TestTransactionDomain_CalculateTotals_Success(t *testing.T) {
	tx := &entity.Transaction{
		PaidAmount: 110000,
		Items: []entity.TransactionItem{
			{
				ProductID: uuid.New(),
				Quantity:  2,
				UnitPrice: 18000, // Minyak Goreng 2 x 18000 = 36000
			},
			{
				ProductID: uuid.New(),
				Quantity:  1,
				UnitPrice: 72000, // Beras 1 x 72000 = 72000
			},
		},
	}

	err := tx.CalculateTotals()
	if err != nil {
		t.Fatalf("seharusnya berhasil menghitung total, tapi error: %v", err)
	}

	expectedTotal := int64(108000)
	if tx.TotalAmount != expectedTotal {
		t.Errorf("total salah: ekspektasi %d, didapat %d", expectedTotal, tx.TotalAmount)
	}

	expectedChange := int64(2000)
	if tx.ChangeAmount != expectedChange {
		t.Errorf("kembalian salah: ekspektasi %d, didapat %d", expectedChange, tx.ChangeAmount)
	}

	// Cek subtotal tiap item
	if tx.Items[0].Subtotal != 36000 {
		t.Errorf("subtotal item 0 salah: ekspektasi 36000, didapat %d", tx.Items[0].Subtotal)
	}
	if tx.Items[1].Subtotal != 72000 {
		t.Errorf("subtotal item 1 salah: ekspektasi 72000, didapat %d", tx.Items[1].Subtotal)
	}
}

func TestTransactionDomain_CalculateTotals_Underpaid_Rejected(t *testing.T) {
	tx := &entity.Transaction{
		PaidAmount: 100000, // Total 108.000, uang kurang 8.000
		Items: []entity.TransactionItem{
			{
				ProductID: uuid.New(),
				Quantity:  2,
				UnitPrice: 18000,
			},
			{
				ProductID: uuid.New(),
				Quantity:  1,
				UnitPrice: 72000,
			},
		},
	}

	err := tx.CalculateTotals()
	if err == nil {
		t.Fatal("seharusnya gagal saat uang diterima kurang dari total")
	}

	if err != entity.ErrInsufficientPayment {
		t.Errorf("ekspektasi error ErrInsufficientPayment, didapat %v", err)
	}
}

func TestTransactionDomain_CalculateTotals_ExactPayment_ZeroChange(t *testing.T) {
	tx := &entity.Transaction{
		PaidAmount: 50000,
		Items: []entity.TransactionItem{
			{
				ProductID: uuid.New(),
				Quantity:  1,
				UnitPrice: 50000,
			},
		},
	}

	err := tx.CalculateTotals()
	if err != nil {
		t.Fatalf("error tidak terduga: %v", err)
	}

	if tx.TotalAmount != 50000 {
		t.Errorf("total salah: ekspektasi 50000, didapat %d", tx.TotalAmount)
	}
	if tx.ChangeAmount != 0 {
		t.Errorf("kembalian uang pas seharusnya 0, didapat %d", tx.ChangeAmount)
	}
}

func TestTransactionDomain_CalculateTotals_EmptyCart(t *testing.T) {
	tx := &entity.Transaction{
		PaidAmount: 50000,
		Items:      []entity.TransactionItem{},
	}

	err := tx.CalculateTotals()
	if err != entity.ErrEmptyCart {
		t.Errorf("ekspektasi error ErrEmptyCart, didapat %v", err)
	}
}

func TestTransactionDomain_CalculateTotals_InvalidQuantity(t *testing.T) {
	tx := &entity.Transaction{
		PaidAmount: 50000,
		Items: []entity.TransactionItem{
			{
				ProductID: uuid.New(),
				Quantity:  0,
				UnitPrice: 20000,
			},
		},
	}

	err := tx.CalculateTotals()
	if err != entity.ErrInvalidQuantity {
		t.Errorf("ekspektasi error ErrInvalidQuantity, didapat %v", err)
	}
}

// --- Test 2: Format Rupiah Struk Nota ---

func TestTransactionResponse_FormatRupiah(t *testing.T) {
	testCases := []struct {
		amount   int64
		expected string
	}{
		{0, "Rp 0"},
		{500, "Rp 500"},
		{2000, "Rp 2.000"},
		{18000, "Rp 18.000"},
		{108000, "Rp 108.000"},
		{1500000, "Rp 1.500.000"},
		{12500000, "Rp 12.500.000"},
	}

	for _, tc := range testCases {
		res := response.FormatRupiah(tc.amount)
		if res != tc.expected {
			t.Errorf("FormatRupiah(%d) = %s; ekspektasi %s", tc.amount, res, tc.expected)
		}
	}
}

// --- Test 3: Transaction Service Logic (TMG-38, TMG-39, TMG-35) ---

func TestTransactionService_CreateTransaction_Success(t *testing.T) {
	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{
		users: make(map[uuid.UUID]*entity.User),
	}

	cashierID := uuid.New()
	userRepo.users[cashierID] = &entity.User{
		ID:   cashierID,
		Name: "Ibu Ratna",
		Role: entity.RoleKasir,
	}

	prod1 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Minyak Goreng 1L",
		SellPrice: 18000,
		Stock:     20,
		Unit:      "botol",
		IsActive:  true,
	}
	prod2 := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Pulen 5kg",
		SellPrice: 72000,
		Stock:     10,
		Unit:      "karung",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod1)
	_ = productRepo.Create(ctx, prod2)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)

	req := request.CreateTransactionRequest{
		Items: []request.TransactionItemInput{
			{ProductID: prod1.ID, Quantity: 2}, // 36000
			{ProductID: prod2.ID, Quantity: 1}, // 72000
		},
		PaidAmount:    110000,
		PaymentMethod: entity.PaymentMethodCash,
	}

	result, err := txService.CreateTransaction(ctx, cashierID, req)
	if err != nil {
		t.Fatalf("gagal membuat transaksi kasir: %v", err)
	}

	if result.TotalAmount != 108000 {
		t.Errorf("total amount salah: ekspektasi 108000, didapat %d", result.TotalAmount)
	}
	if result.PaidAmount != 110000 {
		t.Errorf("paid amount salah: ekspektasi 110000, didapat %d", result.PaidAmount)
	}
	if result.ChangeAmount != 2000 {
		t.Errorf("kembalian salah: ekspektasi 2000, didapat %d", result.ChangeAmount)
	}
	if result.CashierName != "Ibu Ratna" {
		t.Errorf("nama kasir salah: ekspektasi Ibu Ratna, didapat %s", result.CashierName)
	}
	if len(result.Code) == 0 {
		t.Error("kode transaksi unik tidak boleh kosong")
	}

	// Verifikasi tersimpan di repository
	savedTx, err := txRepo.FindByID(ctx, result.ID)
	if err != nil || savedTx == nil {
		t.Fatalf("transaksi tidak ditemukan di repository: %v", err)
	}
	if savedTx.Code != result.Code {
		t.Errorf("kode transaksi di repo tidak cocok: ekspektasi %s, didapat %s", result.Code, savedTx.Code)
	}
}

func TestTransactionService_CreateTransaction_InsufficientPayment(t *testing.T) {
	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Gula Pasir 1kg",
		SellPrice: 17000,
		Stock:     15,
		Unit:      "kg",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)

	req := request.CreateTransactionRequest{
		Items: []request.TransactionItemInput{
			{ProductID: prod.ID, Quantity: 2}, // 34000
		},
		PaidAmount:    30000, // Uang kurang 4000
		PaymentMethod: entity.PaymentMethodCash,
	}

	_, err := txService.CreateTransaction(ctx, uuid.New(), req)
	if err == nil {
		t.Fatal("seharusnya gagal saat uang diterima kurang")
	}

	var appErr *appErrors.AppError
	if !errors.As(err, &appErr) {
		t.Fatalf("ekspektasi AppError, didapat: %v", err)
	}
	if appErr.Code != appErrors.ErrCodeInsufficientPayment {
		t.Errorf("ekspektasi error code INSUFFICIENT_PAYMENT, didapat %s", appErr.Code)
	}
}

func TestTransactionService_CreateTransaction_InsufficientStock(t *testing.T) {
	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Telur Ayam 1kg",
		SellPrice: 28000,
		Stock:     2, // Hanya tersisa 2
		Unit:      "kg",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)

	req := request.CreateTransactionRequest{
		Items: []request.TransactionItemInput{
			{ProductID: prod.ID, Quantity: 5}, // Minta 5
		},
		PaidAmount: 140000,
	}

	_, err := txService.CreateTransaction(ctx, uuid.New(), req)
	if err == nil {
		t.Fatal("seharusnya gagal saat stok tidak mencukupi")
	}

	var appErr2 *appErrors.AppError
	if !errors.As(err, &appErr2) {
		t.Fatalf("ekspektasi AppError, didapat: %v", err)
	}
	if appErr2.Code != appErrors.ErrCodeInsufficientStock {
		t.Errorf("ekspektasi error code INSUFFICIENT_STOCK, didapat %s", appErr2.Code)
	}
}

func TestTransactionService_CreateTransaction_InactiveProduct(t *testing.T) {
	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Kopi Bubuk Nonaktif",
		SellPrice: 10000,
		Stock:     50,
		Unit:      "sachet",
		IsActive:  false, // Nonaktif
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)

	req := request.CreateTransactionRequest{
		Items: []request.TransactionItemInput{
			{ProductID: prod.ID, Quantity: 1},
		},
		PaidAmount: 10000,
	}

	_, err := txService.CreateTransaction(ctx, uuid.New(), req)
	if err == nil {
		t.Fatal("seharusnya gagal saat produk nonaktif")
	}

	var appErr3 *appErrors.AppError
	if !errors.As(err, &appErr3) {
		t.Fatalf("ekspektasi AppError, didapat: %v", err)
	}
	if appErr3.Code != appErrors.ErrCodeProductInvalidInput {
		t.Errorf("ekspektasi error code PRODUCT_INVALID_INPUT, didapat %s", appErr3.Code)
	}
}

// --- Test 4: HTTP Handler & Struk Nota API (TMG-38, TMG-39, TMG-43) ---

func TestTransactionHTTPHandler_CreateAndGetReceipt(t *testing.T) {
	gin.SetMode(gin.TestMode)

	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	cashierID := uuid.New()
	userRepo.users[cashierID] = &entity.User{
		ID:   cashierID,
		Name: "Kasir Uji",
		Role: entity.RoleKasir,
	}

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Minyak Goreng 2L",
		SellPrice: 35000,
		Stock:     30,
		Unit:      "pouch",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)
	txHandler := v1.NewTransactionHandler(txService)

	router := gin.New()
	router.Use(func(c *gin.Context) {
		// Mock token auth context
		c.Set(middleware.ContextKeyUserID, cashierID)
		c.Set(middleware.ContextKeyUserRole, entity.RoleKasir)
		c.Next()
	})
	router.POST("/api/v1/transactions", txHandler.CreateTransaction)
	router.GET("/api/v1/transactions/:id", txHandler.GetTransaction)
	router.GET("/api/v1/transactions/code/:code", txHandler.GetTransactionByCode)

	// 1. Uji Checkout Transaksi Sukses (201 Created)
	payload := map[string]interface{}{
		"items": []map[string]interface{}{
			{
				"product_id": prod.ID.String(),
				"quantity":   2,
			},
		},
		"paid_amount":    100000, // Total = 70.000, Kembalian = 30.000
		"payment_method": "cash",
	}
	payloadBytes, _ := json.Marshal(payload)

	req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusCreated {
		t.Fatalf("ekspektasi status 201 Created, didapat %d: %s", w.Code, w.Body.String())
	}

	var respBody struct {
		Success bool                     `json:"success"`
		Message string                   `json:"message"`
		Data    response.ReceiptResponse `json:"data"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &respBody); err != nil {
		t.Fatalf("gagal unmarshal respons: %v", err)
	}

	if !respBody.Success {
		t.Error("ekspektasi success = true")
	}
	if respBody.Data.StoreName != "TOMUGO" {
		t.Errorf("nama toko salah: ekspektasi TOMUGO, didapat %s", respBody.Data.StoreName)
	}
	if respBody.Data.Transaction.TotalAmount != 70000 {
		t.Errorf("total transaksi salah: ekspektasi 70000, didapat %d", respBody.Data.Transaction.TotalAmount)
	}
	if respBody.Data.Transaction.ChangeAmount != 30000 {
		t.Errorf("kembalian salah: ekspektasi 30000, didapat %d", respBody.Data.Transaction.ChangeAmount)
	}
	if respBody.Data.FormattedTotal != "Rp 70.000" {
		t.Errorf("format total salah: ekspektasi 'Rp 70.000', didapat '%s'", respBody.Data.FormattedTotal)
	}
	if respBody.Data.FormattedChange != "Rp 30.000" {
		t.Errorf("format kembalian salah: ekspektasi 'Rp 30.000', didapat '%s'", respBody.Data.FormattedChange)
	}

	createdTxID := respBody.Data.Transaction.ID
	createdTxCode := respBody.Data.Transaction.Code

	// 2. Uji Ambil Nota Struk berdasarkan ID
	reqGetID := httptest.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/transactions/%s", createdTxID), nil)
	wGetID := httptest.NewRecorder()
	router.ServeHTTP(wGetID, reqGetID)

	if wGetID.Code != http.StatusOK {
		t.Errorf("ekspektasi status 200 OK untuk get receipt by ID, didapat %d", wGetID.Code)
	}

	// 3. Uji Ambil Nota Struk berdasarkan Kode Nota
	reqGetCode := httptest.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/transactions/code/%s", createdTxCode), nil)
	wGetCode := httptest.NewRecorder()
	router.ServeHTTP(wGetCode, reqGetCode)

	if wGetCode.Code != http.StatusOK {
		t.Errorf("ekspektasi status 200 OK untuk get receipt by Code, didapat %d", wGetCode.Code)
	}
}

func TestTransactionHTTPHandler_Underpaid_Returns400(t *testing.T) {
	gin.SetMode(gin.TestMode)

	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	cashierID := uuid.New()
	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Ramos 5kg",
		SellPrice: 65000,
		Stock:     10,
		Unit:      "karung",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)
	txHandler := v1.NewTransactionHandler(txService)

	router := gin.New()
	router.Use(func(c *gin.Context) {
		c.Set(middleware.ContextKeyUserID, cashierID)
		c.Set(middleware.ContextKeyUserRole, entity.RoleKasir)
		c.Next()
	})
	router.POST("/api/v1/transactions", txHandler.CreateTransaction)

	payload := map[string]interface{}{
		"items": []map[string]interface{}{
			{
				"product_id": prod.ID.String(),
				"quantity":   1,
			},
		},
		"paid_amount":    50000, // Total = 65.000, Uang kurang 15.000
		"payment_method": "cash",
	}
	payloadBytes, _ := json.Marshal(payload)

	req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("ekspektasi status 400 Bad Request saat uang kurang, didapat %d", w.Code)
	}

	var respBody struct {
		Success bool        `json:"success"`
		Message string      `json:"message"`
		Errors  interface{} `json:"errors"`
	}
	_ = json.Unmarshal(w.Body.Bytes(), &respBody)
	if respBody.Success {
		t.Error("ekspektasi success = false saat uang kurang")
	}
}

func TestTransactionHTTPHandler_RBAC(t *testing.T) {
	gin.SetMode(gin.TestMode)

	ctx := context.Background()
	productRepo := newMockProductRepository()
	txRepo := newMockTransactionRepository()
	userRepo := &mockUserRepoForTx{users: make(map[uuid.UUID]*entity.User)}

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras 5kg",
		SellPrice: 60000,
		Stock:     10,
		Unit:      "karung",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	txService := service.NewTransactionService(productRepo, txRepo, userRepo)
	txHandler := v1.NewTransactionHandler(txService)

	setupTestRouter := func(role entity.UserRole, authenticated bool) *gin.Engine {
		r := gin.New()
		authMock := func(c *gin.Context) {
			if !authenticated || role == "" {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"success": false, "message": "unauthorized"})
				return
			}
			normRole := entity.NormalizeRole(role)
			if normRole != entity.RoleOwner && normRole != entity.RoleKasir {
				c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
				return
			}
			c.Set(middleware.ContextKeyUserID, uuid.New())
			c.Set(middleware.ContextKeyUserRole, role)
			c.Next()
		}

		txGroup := r.Group("/api/v1/transactions")
		txGroup.Use(authMock)
		{
			txGroup.POST("", txHandler.CreateTransaction)
			txGroup.GET("", txHandler.ListTransactions)
		}
		return r
	}

	payload := map[string]interface{}{
		"items": []map[string]interface{}{
			{"product_id": prod.ID.String(), "quantity": 1},
		},
		"paid_amount": 70000,
	}
	payloadBytes, _ := json.Marshal(payload)

	// 1. Kasir diizinkan
	rKasir := setupTestRouter(entity.RoleKasir, true)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	rKasir.ServeHTTP(w, req)
	if w.Code != http.StatusCreated {
		t.Errorf("Kasir seharusnya diizinkan membuat transaksi (201), didapat: %d", w.Code)
	}

	// 2. Pemilik diizinkan
	rOwner := setupTestRouter(entity.RolePemilik, true)
	reqOwner := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	reqOwner.Header.Set("Content-Type", "application/json")
	wOwner := httptest.NewRecorder()
	rOwner.ServeHTTP(wOwner, reqOwner)
	if wOwner.Code != http.StatusCreated {
		t.Errorf("Pemilik seharusnya diizinkan membuat transaksi (201), didapat: %d", wOwner.Code)
	}

	// 3. Pembeli ditolak (403 Forbidden)
	rPembeli := setupTestRouter(entity.RolePembeli, true)
	reqPembeli := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	reqPembeli.Header.Set("Content-Type", "application/json")
	wPembeli := httptest.NewRecorder()
	rPembeli.ServeHTTP(wPembeli, reqPembeli)
	if wPembeli.Code != http.StatusForbidden {
		t.Errorf("Pembeli seharusnya ditolak mengakses transaksi kasir (403), didapat: %d", wPembeli.Code)
	}

	// 4. Tanpa Autentikasi ditolak (401 Unauthorized)
	rNoAuth := setupTestRouter("", false)
	reqNoAuth := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(payloadBytes))
	reqNoAuth.Header.Set("Content-Type", "application/json")
	wNoAuth := httptest.NewRecorder()
	rNoAuth.ServeHTTP(wNoAuth, reqNoAuth)
	if wNoAuth.Code != http.StatusUnauthorized {
		t.Errorf("Tanpa auth seharusnya ditolak (401), didapat: %d", wNoAuth.Code)
	}
}
