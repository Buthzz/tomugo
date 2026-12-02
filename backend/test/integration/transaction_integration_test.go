// Integration Test transaksi kasir POS, validasi kembalian, struk nota, dan pemotongan stok otomatis (TMG-38, TMG-39, TMG-43)
package integration

import (
	"bytes"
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
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/dto/request"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

// --- In-Memory Repository untuk Integration Suite ---

type memoryProductRepo struct {
	mu       sync.Mutex
	products map[uuid.UUID]*entity.Product
}

func newMemoryProductRepo() *memoryProductRepo {
	return &memoryProductRepo{products: make(map[uuid.UUID]*entity.Product)}
}

func (m *memoryProductRepo) Create(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *memoryProductRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, ok := m.products[id]
	if !ok {
		return nil, nil
	}
	clone := *p
	return &clone, nil
}

func (m *memoryProductRepo) FindAll(ctx context.Context, f repository.ProductFilter) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.Product
	for _, p := range m.products {
		list = append(list, *p)
	}
	return list, int64(len(list)), nil
}

func (m *memoryProductRepo) Update(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *memoryProductRepo) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.products, id)
	return nil
}

func (m *memoryProductRepo) GetLowStockProducts(ctx context.Context, limit, offset int) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.Product
	for _, p := range m.products {
		if p.Stock <= p.MinStock {
			list = append(list, *p)
		}
	}
	return list, int64(len(list)), nil
}

type memoryTransactionRepo struct {
	mu       sync.Mutex
	txs      map[uuid.UUID]*entity.Transaction
	byCode   map[string]*entity.Transaction
	prodRepo *memoryProductRepo
}

func newMemoryTransactionRepo(prodRepo *memoryProductRepo) *memoryTransactionRepo {
	return &memoryTransactionRepo{
		txs:      make(map[uuid.UUID]*entity.Transaction),
		byCode:   make(map[string]*entity.Transaction),
		prodRepo: prodRepo,
	}
}

func (m *memoryTransactionRepo) Create(ctx context.Context, tx *entity.Transaction) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	if m.prodRepo != nil {
		m.prodRepo.mu.Lock()
		// Validasi dan kurangi stok seperti transaksi PostgreSQL
		for _, it := range tx.Items {
			p, exists := m.prodRepo.products[it.ProductID]
			if !exists || p.Stock < it.Quantity {
				m.prodRepo.mu.Unlock()
				return entity.ErrInsufficientStock
			}
		}
		for _, it := range tx.Items {
			p := m.prodRepo.products[it.ProductID]
			p.Stock -= it.Quantity
		}
		m.prodRepo.mu.Unlock()
	}

	clone := *tx
	m.txs[tx.ID] = &clone
	m.byCode[tx.Code] = &clone
	return nil
}

func (m *memoryTransactionRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	tx, ok := m.txs[id]
	if !ok {
		return nil, nil
	}
	clone := *tx
	return &clone, nil
}

func (m *memoryTransactionRepo) FindByCode(ctx context.Context, code string) (*entity.Transaction, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	tx, ok := m.byCode[code]
	if !ok {
		return nil, nil
	}
	clone := *tx
	return &clone, nil
}

func (m *memoryTransactionRepo) FindAll(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.Transaction
	for _, tx := range m.txs {
		list = append(list, *tx)
	}
	return list, int64(len(list)), nil
}

type memoryUserRepo struct {
	mu    sync.Mutex
	users map[uuid.UUID]*entity.User
}

func newMemoryUserRepo() *memoryUserRepo {
	return &memoryUserRepo{users: make(map[uuid.UUID]*entity.User)}
}

func (m *memoryUserRepo) UpsertFromGoogle(ctx context.Context, u *entity.User) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *u
	m.users[u.ID] = &clone
	return &clone, nil
}

func (m *memoryUserRepo) Create(ctx context.Context, u *entity.User) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *u
	m.users[u.ID] = &clone
	return nil
}

func (m *memoryUserRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	u, ok := m.users[id]
	if !ok {
		return nil, nil
	}
	clone := *u
	return &clone, nil
}

func (m *memoryUserRepo) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, u := range m.users {
		if u.Email == email {
			clone := *u
			return &clone, nil
		}
	}
	return nil, nil
}

func (m *memoryUserRepo) FindByGoogleID(ctx context.Context, gid string) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, u := range m.users {
		if u.GoogleID == gid {
			clone := *u
			return &clone, nil
		}
	}
	return nil, nil
}

func (m *memoryUserRepo) Update(ctx context.Context, u *entity.User) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *u
	m.users[u.ID] = &clone
	return nil
}

func (m *memoryUserRepo) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []*entity.User
	for _, u := range m.users {
		if u.Role == entity.RoleKasir {
			clone := *u
			list = append(list, &clone)
		}
	}
	return list, nil
}

func (m *memoryUserRepo) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *cashier
	clone.Role = entity.RoleKasir
	clone.IsActive = true
	m.users[clone.ID] = &clone
	return &clone, nil
}

func (m *memoryUserRepo) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if u, exists := m.users[cashier.ID]; exists {
		u.Name = cashier.Name
		u.Email = cashier.Email
		u.Phone = cashier.Phone
	}
	return nil
}

func (m *memoryUserRepo) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if u, exists := m.users[id]; exists {
		u.IsActive = isActive
	}
	return nil
}

func (m *memoryUserRepo) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.users, id)
	return nil
}

func (m *memoryUserRepo) FindAll(ctx context.Context) ([]*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []*entity.User
	for _, u := range m.users {
		clone := *u
		list = append(list, &clone)
	}
	return list, nil
}

func (m *memoryUserRepo) UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if u, exists := m.users[id]; exists {
		u.Role = role
		u.IsActive = isActive
		clone := *u
		return &clone, nil
	}
	return nil, nil
}

func (m *memoryUserRepo) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.users, id)
	return nil
}

func (m *memoryUserRepo) List(ctx context.Context, limit, offset int) ([]entity.User, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.User
	for _, u := range m.users {
		list = append(list, *u)
	}
	return list, int64(len(list)), nil
}

// TestTransactionIntegration_FullPOSFlow menguji integrasi transaksi POS, pemotongan stok, dan nota struk
func TestTransactionIntegration_FullPOSFlow(t *testing.T) {
	jwtCfg := &config.JWTConfig{
		Secret:              "super-secret-jwt-key-min-32-chars-long",
		AccessExpiryMinutes: 60,
		RefreshExpiryDays:   30,
	}
	tokenService := service.NewTokenService(jwtCfg)

	prodRepo := newMemoryProductRepo()
	txRepo := newMemoryTransactionRepo(prodRepo)
	userRepo := newMemoryUserRepo()

	ctx := context.Background()

	// 1. Buat User Kasir dan Pembeli
	cashierID := uuid.New()
	cashierUser := &entity.User{
		ID:        cashierID,
		Name:      "Kasir Siti",
		Email:     "siti_kasir@tomugo.id",
		Role:      entity.RoleCashier,
		IsActive:  true,
		CreatedAt: time.Now(),
	}
	_, _ = userRepo.UpsertFromGoogle(ctx, cashierUser)

	buyerID := uuid.New()
	buyerUser := &entity.User{
		ID:        buyerID,
		Name:      "Budi Pembeli",
		Email:     "budi@gmail.com",
		Role:      entity.RoleBuyer,
		IsActive:  true,
		CreatedAt: time.Now(),
	}
	_, _ = userRepo.UpsertFromGoogle(ctx, buyerUser)

	cashierToken, _ := tokenService.GenerateAccessToken(cashierUser)
	buyerToken, _ := tokenService.GenerateAccessToken(buyerUser)

	// 2. Buat Produk Awal: Minyak Goreng (Stok: 10, Harga Jual: 34000, Modal: 28000)
	prodID := uuid.New()
	product := &entity.Product{
		ID:        prodID,
		Name:      "Minyak Goreng 2L",
		SellPrice: 34000,
		BuyPrice:  28000,
		Stock:     10,
		MinStock:  2,
		Unit:      "pcs",
		IsActive:  true,
		CreatedBy: cashierID,
		CreatedAt: time.Now(),
	}
	_ = prodRepo.Create(ctx, product)

	txService := service.NewTransactionService(prodRepo, txRepo, userRepo)
	txHandler := v1.NewTransactionHandler(txService)

	// Setup Router Pengujian
	r := gin.New()
	r.Use(gin.Recovery())

	authMiddleware := func(allowedRoles ...entity.UserRole) gin.HandlerFunc {
		return func(c *gin.Context) {
			authHeader := c.GetHeader("Authorization")
			if authHeader == "" || !strings.HasPrefix(authHeader, "Bearer ") {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "unauthorized"})
				return
			}
			tokenStr := strings.TrimPrefix(authHeader, "Bearer ")
			claims, err := tokenService.ValidateAccessToken(tokenStr)
			if err != nil {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"error": "invalid token"})
				return
			}

			// RBAC Check
			roleAllowed := false
			for _, r := range allowedRoles {
				if claims.Role == r {
					roleAllowed = true
					break
				}
			}
			if !roleAllowed {
				c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"error": "forbidden"})
				return
			}

			c.Set("user_id", claims.UserID)
			c.Set("role", claims.Role)
			c.Next()
		}
	}

	txGroup := r.Group("/api/v1/transactions")
	txGroup.Use(authMiddleware(entity.RoleCashier, entity.RoleOwner))
	{
		txGroup.POST("", txHandler.CreateTransaction)
		txGroup.GET("", txHandler.ListTransactions)
		txGroup.GET("/:id", txHandler.GetTransaction)
		txGroup.GET("/code/:code", txHandler.GetTransactionByCode)
	}

	// 3. Test RBAC: Pembeli mencoba akses endpoint POS kasir -> Wajib 403 Forbidden
	t.Run("RBAC: Pembeli Ditolak Mengakses Kasir POS (403)", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/transactions", nil)
		req.Header.Set("Authorization", "Bearer "+buyerToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusForbidden {
			t.Fatalf("ekspektasi status 403 Forbidden untuk pembeli, didapat: %d", w.Code)
		}
	})

	var createdTxCode string
	var createdTxID string

	// 4. Test Transaksi POS Berhasil: Kasir input 2 pcs Minyak (Total 68.000, Bayar 100.000, Kembalian 32.000)
	t.Run("Transaksi Kasir POS Berhasil dan Stok Berkurang Otomatis", func(t *testing.T) {
		reqBody, _ := json.Marshal(request.CreateTransactionRequest{
			PaymentMethod: entity.PaymentMethodCash,
			PaidAmount:    100000,
			Items: []request.TransactionItemInput{
				{
					ProductID: prodID,
					Quantity:  2,
				},
			},
		})

		req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(reqBody))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer "+cashierToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusCreated {
			t.Fatalf("ekspektasi status 201 Created, didapat %d: %s", w.Code, w.Body.String())
		}

		var resp struct {
			Success bool `json:"success"`
			Data    struct {
				Transaction struct {
					ID            string `json:"id"`
					Code          string `json:"code"`
					TotalAmount   int64  `json:"total_amount"`
					PaidAmount    int64  `json:"paid_amount"`
					ChangeAmount  int64  `json:"change_amount"`
					PaymentMethod string `json:"payment_method"`
					CashierName   string `json:"cashier_name"`
				} `json:"transaction"`
				FormattedTotal  string `json:"formatted_total"`
				FormattedChange string `json:"formatted_change"`
			} `json:"data"`
		}

		if err := json.Unmarshal(w.Body.Bytes(), &resp); err != nil {
			t.Fatalf("gagal unmarshal respons transaksi: %v", err)
		}

		// Validasi data kalkulasi
		if resp.Data.Transaction.TotalAmount != 68000 {
			t.Errorf("ekspektasi total 68000, didapat: %d", resp.Data.Transaction.TotalAmount)
		}
		if resp.Data.Transaction.ChangeAmount != 32000 {
			t.Errorf("ekspektasi kembalian 32000, didapat: %d", resp.Data.Transaction.ChangeAmount)
		}
		if !strings.HasPrefix(resp.Data.Transaction.Code, "TRX-") {
			t.Errorf("ekspektasi kode transaksi berawalan TRX-, didapat: %s", resp.Data.Transaction.Code)
		}

		createdTxCode = resp.Data.Transaction.Code
		createdTxID = resp.Data.Transaction.ID

		// Verifikasi sisa stok di database/repositori berkurang dari 10 menjadi 8
		updatedProd, _ := prodRepo.FindByID(ctx, prodID)
		if updatedProd.Stock != 8 {
			t.Errorf("ekspektasi sisa stok 8, didapat: %d", updatedProd.Stock)
		}
	})

	// 5. Test Pencarian Nota Struk Berdasarkan Kode Transaksi Unik (TMG-43)
	t.Run("Ambil Struk Nota Berdasarkan Kode Unik (TMG-43)", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/api/v1/transactions/code/"+createdTxCode, nil)
		req.Header.Set("Authorization", "Bearer "+cashierToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200 OK untuk pencarian nota, didapat %d: %s", w.Code, w.Body.String())
		}

		if !strings.Contains(w.Body.String(), createdTxID) {
			t.Errorf("nota tidak memuat ID transaksi yang benar")
		}
	})

	// 6. Test Validasi Pembayaran Kurang (Underpaid) Ditolak (HTTP 400)
	t.Run("Validasi Pembayaran Kurang Ditolak (HTTP 400)", func(t *testing.T) {
		reqBody, _ := json.Marshal(request.CreateTransactionRequest{
			PaymentMethod: entity.PaymentMethodCash,
			PaidAmount:    50000, // Total 68.000, dibayar 50.000 -> Kurang!
			Items: []request.TransactionItemInput{
				{
					ProductID: prodID,
					Quantity:  2,
				},
			},
		})

		req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(reqBody))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer "+cashierToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi status 400 Bad Request untuk pembayaran kurang, didapat: %d", w.Code)
		}
	})

	// 7. Test Validasi Overselling: Membeli kuantitas melebihi stok yang ada ditolak (HTTP 400)
	t.Run("Validasi Stok Kurang (Overselling) Ditolak (HTTP 400)", func(t *testing.T) {
		reqBody, _ := json.Marshal(request.CreateTransactionRequest{
			PaymentMethod: entity.PaymentMethodCash,
			PaidAmount:    500000,
			Items: []request.TransactionItemInput{
				{
					ProductID: prodID,
					Quantity:  50, // Sisa stok hanya 8!
				},
			},
		})

		req := httptest.NewRequest(http.MethodPost, "/api/v1/transactions", bytes.NewBuffer(reqBody))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer "+cashierToken)
		w := httptest.NewRecorder()

		r.ServeHTTP(w, req)
		if w.Code != http.StatusBadRequest {
			t.Fatalf("ekspektasi status 400 Bad Request untuk kuantitas melebihi stok, didapat: %d", w.Code)
		}
	})
}
