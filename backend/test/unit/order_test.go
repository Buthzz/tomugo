// Unit test komprehensif logika pemesanan online, riwayat belanja, dan status toko (TMG-58, TMG-59)
package unit

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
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
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

// --- In-Memory Mock Repository Khusus Pengujian Order ---

type mockOrderRepo struct {
	mu     sync.Mutex
	orders map[uuid.UUID]*entity.Order
}

func newMockOrderRepo() *mockOrderRepo {
	return &mockOrderRepo{
		orders: make(map[uuid.UUID]*entity.Order),
	}
}

func (m *mockOrderRepo) Create(ctx context.Context, order *entity.Order) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if order.ID == uuid.Nil {
		order.ID = uuid.New()
	}
	clone := *order
	clone.Items = make([]entity.OrderItem, len(order.Items))
	copy(clone.Items, order.Items)
	m.orders[order.ID] = &clone
	return nil
}

func (m *mockOrderRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Order, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	order, exists := m.orders[id]
	if !exists {
		return nil, nil
	}
	clone := *order
	clone.Items = make([]entity.OrderItem, len(order.Items))
	copy(clone.Items, order.Items)
	return &clone, nil
}

func (m *mockOrderRepo) FindByOrderNumber(ctx context.Context, orderNumber string) (*entity.Order, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, o := range m.orders {
		if o.OrderNumber == orderNumber {
			clone := *o
			clone.Items = make([]entity.OrderItem, len(o.Items))
			copy(clone.Items, o.Items)
			return &clone, nil
		}
	}
	return nil, nil
}

func (m *mockOrderRepo) FindAllByBuyer(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]entity.Order, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	var matched []entity.Order
	for _, o := range m.orders {
		if o.BuyerID == buyerID {
			if filter.Status != nil && *filter.Status != "" && o.Status != *filter.Status {
				continue
			}
			clone := *o
			clone.Items = make([]entity.OrderItem, len(o.Items))
			copy(clone.Items, o.Items)
			matched = append(matched, clone)
		}
	}

	// Simulasi pengurutan DESC (terbaru dulu)
	for i := 0; i < len(matched)-1; i++ {
		for j := i + 1; j < len(matched); j++ {
			if matched[i].CreatedAt.Before(matched[j].CreatedAt) {
				matched[i], matched[j] = matched[j], matched[i]
			}
		}
	}

	total := int64(len(matched))
	return matched, total, nil
}

func (m *mockOrderRepo) FindAllForStore(ctx context.Context, filter request.StoreOrderFilter) ([]entity.Order, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	var matched []entity.Order
	for _, o := range m.orders {
		// Filter delivery_only=true (TMG-59: Pesanan perlu diantar satu desa)
		if filter.DeliveryOnly != nil && *filter.DeliveryOnly {
			if o.DeliveryType != entity.DeliveryTypeStoreDelivery {
				continue
			}
			if o.Status != entity.OrderStatusPaid && o.Status != entity.OrderStatusProcessing && o.Status != entity.OrderStatusShipped {
				continue
			}
		} else {
			if filter.Status != nil && *filter.Status != "" && o.Status != *filter.Status {
				continue
			}
			if filter.DeliveryType != nil && *filter.DeliveryType != "" && o.DeliveryType != *filter.DeliveryType {
				continue
			}
		}

		if filter.Search != "" {
			searchLower := strings.ToLower(filter.Search)
			if !strings.Contains(strings.ToLower(o.OrderNumber), searchLower) && !strings.Contains(strings.ToLower(o.BuyerName), searchLower) {
				continue
			}
		}

		clone := *o
		clone.Items = make([]entity.OrderItem, len(o.Items))
		copy(clone.Items, o.Items)
		matched = append(matched, clone)
	}

	// Urutkan terbaru
	for i := 0; i < len(matched)-1; i++ {
		for j := i + 1; j < len(matched); j++ {
			if matched[i].CreatedAt.Before(matched[j].CreatedAt) {
				matched[i], matched[j] = matched[j], matched[i]
			}
		}
	}

	return matched, int64(len(matched)), nil
}

func (m *mockOrderRepo) UpdateStatus(ctx context.Context, id uuid.UUID, status entity.OrderStatus, notes string) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	order, exists := m.orders[id]
	if !exists {
		return fmt.Errorf("pesanan ID %s tidak ditemukan", id)
	}
	order.Status = status
	if notes != "" {
		order.Notes = notes
	}
	order.UpdatedAt = time.Now()
	return nil
}

func (m *mockOrderRepo) UpdatePaymentInfo(ctx context.Context, id uuid.UUID, paymentMethod, paymentRef string) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	order, exists := m.orders[id]
	if !exists {
		return fmt.Errorf("pesanan ID %s tidak ditemukan", id)
	}
	order.PaymentMethod = paymentMethod
	order.PaymentRef = paymentRef
	order.UpdatedAt = time.Now()
	return nil
}

func (m *mockOrderRepo) FindByBiteshipOrderID(ctx context.Context, biteshipOrderID string) (*entity.Order, error) {
	m.mu.Lock()
	defer m.mu.Unlock()

	for _, o := range m.orders {
		if o.BiteshipOrderID == biteshipOrderID && biteshipOrderID != "" {
			cp := *o
			return &cp, nil
		}
	}
	return nil, nil
}

func (m *mockOrderRepo) UpdateShippingBooking(ctx context.Context, id uuid.UUID, biteshipOrderID, waybillNumber, shippingStatus string, statusWeight int) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	order, exists := m.orders[id]
	if !exists {
		return fmt.Errorf("pesanan ID %s tidak ditemukan", id)
	}
	order.BiteshipOrderID = biteshipOrderID
	order.WaybillNumber = waybillNumber
	order.ShippingStatus = shippingStatus
	order.ShippingStatusWeight = statusWeight
	order.UpdatedAt = time.Now()
	return nil
}

func (m *mockOrderRepo) UpdateShippingWebhook(ctx context.Context, id uuid.UUID, shippingStatus string, statusWeight int, waybillNumber string, actualCost, costDiff int64) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	order, exists := m.orders[id]
	if !exists {
		return fmt.Errorf("pesanan ID %s tidak ditemukan", id)
	}
	order.ShippingStatus = shippingStatus
	order.ShippingStatusWeight = statusWeight
	if waybillNumber != "" {
		order.WaybillNumber = waybillNumber
	}
	if actualCost > 0 {
		order.ActualShippingCost = actualCost
		order.ShippingCostDiff = costDiff
	}
	order.UpdatedAt = time.Now()
	return nil
}

func (m *mockOrderRepo) UpdateManualWaybill(ctx context.Context, id uuid.UUID, courierCode, courierName, waybillNumber string, newStatus entity.OrderStatus, notes string) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	order, exists := m.orders[id]
	if !exists {
		return fmt.Errorf("pesanan ID %s tidak ditemukan", id)
	}
	if courierCode != "" {
		order.CourierCode = courierCode
	}
	if courierName != "" {
		order.CourierName = courierName
	}
	order.WaybillNumber = waybillNumber
	order.Status = newStatus
	if order.ShippingStatusWeight < 2 {
		order.ShippingStatus = "allocated"
		order.ShippingStatusWeight = 2
	}
	if notes != "" {
		order.Notes = notes
	}
	order.UpdatedAt = time.Now()
	return nil
}

// --- Mock Product Repo ---

type mockProductRepoForOrder struct {
	mu       sync.Mutex
	products map[uuid.UUID]*entity.Product
}

func newMockProductRepoForOrder() *mockProductRepoForOrder {
	return &mockProductRepoForOrder{
		products: make(map[uuid.UUID]*entity.Product),
	}
}

func (m *mockProductRepoForOrder) Create(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if p.ID == uuid.Nil {
		p.ID = uuid.New()
	}
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepoForOrder) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	p, exists := m.products[id]
	if !exists {
		return nil, nil
	}
	clone := *p
	return &clone, nil
}

func (m *mockProductRepoForOrder) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	var list []entity.Product
	for _, p := range m.products {
		list = append(list, *p)
	}
	return list, int64(len(list)), nil
}

func (m *mockProductRepoForOrder) Update(ctx context.Context, p *entity.Product) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	clone := *p
	m.products[p.ID] = &clone
	return nil
}

func (m *mockProductRepoForOrder) Delete(ctx context.Context, id uuid.UUID) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.products, id)
	return nil
}

// --- Mock Stock Repo ---

type mockStockRepoForOrder struct {
	mu        sync.Mutex
	prodRepo  *mockProductRepoForOrder
	movements []entity.StockMovement
}

func newMockStockRepoForOrder(pRepo *mockProductRepoForOrder) *mockStockRepoForOrder {
	return &mockStockRepoForOrder{
		prodRepo: pRepo,
	}
}

func (m *mockStockRepoForOrder) DeductStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	p, exists := m.prodRepo.products[productID]
	if !exists {
		return fmt.Errorf("produk tidak ditemukan")
	}
	if p.Stock < quantity {
		return fmt.Errorf("stok tidak cukup")
	}
	p.Stock -= quantity
	m.movements = append(m.movements, *movement)
	return nil
}

func (m *mockStockRepoForOrder) AddStockAtomic(ctx context.Context, productID uuid.UUID, quantity int, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()

	p, exists := m.prodRepo.products[productID]
	if !exists {
		return fmt.Errorf("produk tidak ditemukan")
	}
	p.Stock += quantity
	m.movements = append(m.movements, *movement)
	return nil
}

func (m *mockStockRepoForOrder) RecordMovement(ctx context.Context, movement *entity.StockMovement) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.movements = append(m.movements, *movement)
	return nil
}

func (m *mockStockRepoForOrder) GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return m.movements, int64(len(m.movements)), nil
}

// --- Mock User Repo ---

type mockUserRepoForOrder struct {
	users map[uuid.UUID]*entity.User
}

func newMockUserRepoForOrder() *mockUserRepoForOrder {
	return &mockUserRepoForOrder{
		users: make(map[uuid.UUID]*entity.User),
	}
}

func (m *mockUserRepoForOrder) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	u, exists := m.users[id]
	if !exists {
		return nil, nil
	}
	return u, nil
}

func (m *mockUserRepoForOrder) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	for _, u := range m.users {
		if u.Email == email {
			return u, nil
		}
	}
	return nil, nil
}

func (m *mockUserRepoForOrder) Create(ctx context.Context, u *entity.User) error {
	m.users[u.ID] = u
	return nil
}

func (m *mockUserRepoForOrder) Update(ctx context.Context, u *entity.User) error {
	m.users[u.ID] = u
	return nil
}

func (m *mockUserRepoForOrder) Delete(ctx context.Context, id uuid.UUID) error {
	delete(m.users, id)
	return nil
}

func (m *mockUserRepoForOrder) FindByRole(ctx context.Context, role entity.UserRole, limit, offset int) ([]entity.User, int64, error) {
	var list []entity.User
	for _, u := range m.users {
		if u.Role == role {
			list = append(list, *u)
		}
	}
	return list, int64(len(list)), nil
}

func (m *mockUserRepoForOrder) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	return nil, nil
}

func (m *mockUserRepoForOrder) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	if m.users == nil {
		m.users = make(map[uuid.UUID]*entity.User)
	}
	m.users[user.ID] = user
	return user, nil
}

func (m *mockUserRepoForOrder) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		if u.Role == entity.RoleKasir {
			list = append(list, u)
		}
	}
	return list, nil
}

func (m *mockUserRepoForOrder) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	if m.users == nil {
		m.users = make(map[uuid.UUID]*entity.User)
	}
	cashier.Role = entity.RoleKasir
	cashier.IsActive = true
	m.users[cashier.ID] = cashier
	return cashier, nil
}

func (m *mockUserRepoForOrder) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	if u, exists := m.users[cashier.ID]; exists {
		u.Name = cashier.Name
		u.Email = cashier.Email
		u.Phone = cashier.Phone
	}
	return nil
}

func (m *mockUserRepoForOrder) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	if u, exists := m.users[id]; exists {
		u.IsActive = isActive
	}
	return nil
}

func (m *mockUserRepoForOrder) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	delete(m.users, id)
	return nil
}

func (m *mockUserRepoForOrder) FindAll(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		list = append(list, u)
	}
	return list, nil
}

func (m *mockUserRepoForOrder) UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error) {
	if u, exists := m.users[id]; exists {
		u.Role = role
		u.IsActive = isActive
		return u, nil
	}
	return nil, nil
}

// =========================================================================
// TEST SUITE: PENGUJIAN LOGIKA BISNIS PESANAN ONLINE (TMG-58, TMG-59)
// =========================================================================

func TestOrderStatusStateMachine(t *testing.T) {
	t.Run("Validasi Label Bahasa Indonesia Seluruh Status Pesanan", func(t *testing.T) {
		tests := []struct {
			status   entity.OrderStatus
			expected string
		}{
			{entity.OrderStatusPendingPayment, "Menunggu Pembayaran"},
			{entity.OrderStatusPaid, "Pembayaran Diterima"},
			{entity.OrderStatusProcessing, "Sedang Diproses"},
			{entity.OrderStatusShipped, "Sedang Diantar"},
			{entity.OrderStatusDelivered, "Pesanan Selesai"},
			{entity.OrderStatusCancelled, "Dibatalkan"},
		}

		for _, tc := range tests {
			if tc.status.StatusLabel() != tc.expected {
				t.Errorf("status %s: ekspektasi '%s', didapat '%s'", tc.status, tc.expected, tc.status.StatusLabel())
			}
		}
	})

	t.Run("Validasi Transisi Status State Machine TMG-63 & Otoritas Peran", func(t *testing.T) {
		// 1. Pending payment -> Cancelled: diizinkan untuk Pembeli & Kasir
		if !entity.OrderStatusPendingPayment.CanTransitionTo(entity.OrderStatusCancelled, entity.RoleBuyer) {
			t.Errorf("Pembeli seharusnya boleh membatalkan pesanan pending_payment")
		}
		if !entity.OrderStatusPendingPayment.CanTransitionTo(entity.OrderStatusPaid, entity.RoleCashier) {
			t.Errorf("Kasir/Sistem seharusnya boleh menandai pending_payment menjadi paid")
		}

		// 2. Paid -> Processing: hanya Kasir/Owner
		if !entity.OrderStatusPaid.CanTransitionTo(entity.OrderStatusProcessing, entity.RoleCashier) {
			t.Errorf("Kasir seharusnya boleh memproses pesanan yang sudah dibayar")
		}
		if entity.OrderStatusPaid.CanTransitionTo(entity.OrderStatusProcessing, entity.RoleBuyer) {
			t.Errorf("Pembeli DILARANG mengubah status ke processing")
		}

		// 3. Processing -> Shipped: hanya Kasir/Owner
		if !entity.OrderStatusProcessing.CanTransitionTo(entity.OrderStatusShipped, entity.RoleCashier) {
			t.Errorf("Kasir seharusnya boleh mengubah status processing ke shipped")
		}
		if entity.OrderStatusProcessing.CanTransitionTo(entity.OrderStatusShipped, entity.RoleBuyer) {
			t.Errorf("Pembeli DILARANG mengubah status ke shipped")
		}

		// 4. Shipped -> Delivered: Kasir, Owner, atau Pembeli
		if !entity.OrderStatusShipped.CanTransitionTo(entity.OrderStatusDelivered, entity.RoleBuyer) {
			t.Errorf("Pembeli seharusnya boleh mengonfirmasi pesanan telah sampai/selesai")
		}
		if !entity.OrderStatusShipped.CanTransitionTo(entity.OrderStatusDelivered, entity.RoleCashier) {
			t.Errorf("Kasir seharusnya boleh menandai pesanan selesai")
		}

		// 5. Terminal State (Delivered / Cancelled) tidak boleh bertransisi ke status manapun
		if entity.OrderStatusDelivered.CanTransitionTo(entity.OrderStatusPaid, entity.RoleOwner) {
			t.Errorf("Pesanan delivered tidak boleh diubah kembali ke status apapun")
		}
		if entity.OrderStatusCancelled.CanTransitionTo(entity.OrderStatusPendingPayment, entity.RoleOwner) {
			t.Errorf("Pesanan cancelled tidak boleh diubah kembali ke pending_payment")
		}
	})
}

func TestOrderService_CreateOrder(t *testing.T) {
	ctx := context.Background()
	pRepo := newMockProductRepoForOrder()
	sRepo := newMockStockRepoForOrder(pRepo)
	oRepo := newMockOrderRepo()
	uRepo := newMockUserRepoForOrder()

	orderSvc := service.NewOrderService(oRepo, pRepo, sRepo, uRepo)

	buyerID := uuid.New()
	_ = uRepo.Create(ctx, &entity.User{
		ID:    buyerID,
		Name:  "Budi Pembeli",
		Email: "budi@gmail.com",
		Phone: "08123456789",
		Role:  entity.RoleBuyer,
	})

	prod1ID := uuid.New()
	_ = pRepo.Create(ctx, &entity.Product{
		ID:        prod1ID,
		Name:      "Beras Premium 5kg",
		SellPrice: 65000,
		Stock:     20,
		IsActive:  true,
		Unit:      "sak",
	})

	t.Run("Gagal jika nomor telepon penerima kosong", func(t *testing.T) {
		noPhoneBuyerID := uuid.New()
		_ = uRepo.Create(ctx, &entity.User{
			ID:    noPhoneBuyerID,
			Name:  "Pembeli Tanpa HP",
			Email: "nophone@gmail.com",
			Phone: "",
			Role:  entity.RoleBuyer,
		})
		_, err := orderSvc.CreateOrder(ctx, noPhoneBuyerID, request.CreateOrderRequest{
			Items:        []request.OrderItemInput{{ProductID: prod1ID, Quantity: 1}},
			DeliveryType: entity.DeliveryTypePickup,
		})
		if err == nil {
			t.Fatalf("seharusnya gagal jika nomor telepon penerima kosong")
		}
	})

	t.Run("Gagal jika keranjang belanja kosong", func(t *testing.T) {
		req := request.CreateOrderRequest{
			Items:        []request.OrderItemInput{},
			DeliveryType: entity.DeliveryTypePickup,
		}
		_, err := orderSvc.CreateOrder(ctx, buyerID, req)
		if err == nil {
			t.Fatalf("seharusnya gagal jika keranjang kosong")
		}
	})

	t.Run("Gagal jika layanan antar tanpa alamat pengantaran", func(t *testing.T) {
		req := request.CreateOrderRequest{
			Items: []request.OrderItemInput{
				{ProductID: prod1ID, Quantity: 1},
			},
			DeliveryType:    entity.DeliveryTypeStoreDelivery,
			ShippingAddress: "", // Kosong
		}
		_, err := orderSvc.CreateOrder(ctx, buyerID, req)
		if err == nil {
			t.Fatalf("seharusnya gagal jika alamat antar kosong pada store_delivery")
		}
	})

	t.Run("Gagal jika stok produk tidak mencukupi (Anti-Overselling)", func(t *testing.T) {
		req := request.CreateOrderRequest{
			Items: []request.OrderItemInput{
				{ProductID: prod1ID, Quantity: 50}, // Stok hanya 20
			},
			DeliveryType: entity.DeliveryTypePickup,
		}
		_, err := orderSvc.CreateOrder(ctx, buyerID, req)
		if err == nil {
			t.Fatalf("seharusnya gagal jika kuantitas melebihi stok yang tersedia")
		}
	})

	t.Run("Berhasil membuat pesanan antar desa gratis dan memotong stok", func(t *testing.T) {
		req := request.CreateOrderRequest{
			Items: []request.OrderItemInput{
				{ProductID: prod1ID, Quantity: 2}, // 2 x 65.000 = 130.000
			},
			DeliveryType:    entity.DeliveryTypeStoreDelivery,
			ShippingAddress: "Jl. Mawar No. 12 RT 01 RW 02 Desa Telang",
			Notes:           "Tolong antar sebelum sore",
		}

		order, err := orderSvc.CreateOrder(ctx, buyerID, req)
		if err != nil {
			t.Fatalf("pembuatan pesanan gagal: %v", err)
		}

		if order.Status != entity.OrderStatusPendingPayment {
			t.Errorf("status awal harus pending_payment, didapat: %s", order.Status)
		}
		if order.Subtotal != 130000 {
			t.Errorf("subtotal salah: ekspektasi 130000, didapat: %d", order.Subtotal)
		}
		if order.ShippingCost != 0 {
			t.Errorf("ongkir antar desa harus gratis (0), didapat: %d", order.ShippingCost)
		}
		if order.TotalAmount != 130000 {
			t.Errorf("total salah: ekspektasi 130000, didapat: %d", order.TotalAmount)
		}

		// Verifikasi stok produk berkurang: 20 - 2 = 18
		p, _ := pRepo.FindByID(ctx, prod1ID)
		if p.Stock != 18 {
			t.Errorf("stok produk harus terpotong menjadi 18, didapat: %d", p.Stock)
		}
	})
}

func TestOrderService_RBACAccessControl(t *testing.T) {
	ctx := context.Background()
	pRepo := newMockProductRepoForOrder()
	sRepo := newMockStockRepoForOrder(pRepo)
	oRepo := newMockOrderRepo()
	uRepo := newMockUserRepoForOrder()

	orderSvc := service.NewOrderService(oRepo, pRepo, sRepo, uRepo)

	buyerA := uuid.New()
	buyerB := uuid.New()
	cashierID := uuid.New()

	orderID := uuid.New()
	_ = oRepo.Create(ctx, &entity.Order{
		ID:          orderID,
		OrderNumber: "ORD-TEST-001",
		BuyerID:     buyerA,
		BuyerName:   "Pembeli A",
		Status:      entity.OrderStatusPaid,
		TotalAmount: 50000,
		CreatedAt:   time.Now(),
	})

	t.Run("Pembeli A dapat melihat pesanan miliknya", func(t *testing.T) {
		o, err := orderSvc.GetOrderByID(ctx, orderID, buyerA, entity.RoleBuyer)
		if err != nil || o == nil {
			t.Fatalf("pembeli A seharusnya dapat melihat pesanannya: %v", err)
		}
	})

	t.Run("Pembeli B DILARANG melihat pesanan milik Pembeli A (TMG-58 Kriteria 3)", func(t *testing.T) {
		_, err := orderSvc.GetOrderByID(ctx, orderID, buyerB, entity.RoleBuyer)
		if err == nil {
			t.Fatalf("pembeli B harus mendapatkan 403 Forbidden saat melihat pesanan orang lain")
		}
	})

	t.Run("Kasir dan Owner diizinkan melihat pesanan siapapun (TMG-59)", func(t *testing.T) {
		o, err := orderSvc.GetOrderByID(ctx, orderID, cashierID, entity.RoleCashier)
		if err != nil || o == nil {
			t.Fatalf("kasir seharusnya dapat melihat pesanan: %v", err)
		}
	})
}

func TestOrderService_StoreDeliveryFilter(t *testing.T) {
	ctx := context.Background()
	pRepo := newMockProductRepoForOrder()
	sRepo := newMockStockRepoForOrder(pRepo)
	oRepo := newMockOrderRepo()
	uRepo := newMockUserRepoForOrder()

	orderSvc := service.NewOrderService(oRepo, pRepo, sRepo, uRepo)

	buyerID := uuid.New()

	// 1. Pesanan Ambil di Toko (Pickup) - Paid
	_ = oRepo.Create(ctx, &entity.Order{
		ID:           uuid.New(),
		OrderNumber:  "ORD-PICKUP-01",
		BuyerID:      buyerID,
		BuyerName:    "Siti",
		DeliveryType: entity.DeliveryTypePickup,
		Status:       entity.OrderStatusPaid,
		TotalAmount:  40000,
		CreatedAt:    time.Now().Add(-1 * time.Hour),
	})

	// 2. Pesanan Antar Toko (Perlu Diantar Desa) - Paid
	_ = oRepo.Create(ctx, &entity.Order{
		ID:              uuid.New(),
		OrderNumber:     "ORD-DELIVERY-01",
		BuyerID:         buyerID,
		BuyerName:       "Agus",
		BuyerPhone:      "085234567890",
		DeliveryType:    entity.DeliveryTypeStoreDelivery,
		ShippingAddress: "Gang Melati RT 03 Desa Telang",
		Status:          entity.OrderStatusPaid,
		TotalAmount:     75000,
		CreatedAt:       time.Now(),
	})

	t.Run("Filter delivery_only=true hanya memunculkan pesanan antar desa (TMG-59)", func(t *testing.T) {
		isDelOnly := true
		filter := request.StoreOrderFilter{
			DeliveryOnly: &isDelOnly,
		}

		res, meta, err := orderSvc.ListStoreOrders(ctx, filter)
		if err != nil {
			t.Fatalf("gagal list store orders: %v", err)
		}

		if meta.TotalItems != 1 {
			t.Fatalf("ekspektasi 1 pesanan perlu diantar, didapat: %d", meta.TotalItems)
		}
		if res[0].OrderNumber != "ORD-DELIVERY-01" {
			t.Errorf("pesanan yang muncul salah: %s", res[0].OrderNumber)
		}
		if res[0].BuyerPhone != "085234567890" {
			t.Errorf("nomor HP pembeli harus muncul untuk kurir desa: %s", res[0].BuyerPhone)
		}
		if res[0].ShippingAddress != "Gang Melati RT 03 Desa Telang" {
			t.Errorf("alamat pengantaran salah: %s", res[0].ShippingAddress)
		}
	})
}

func TestOrderService_CancellationAndStockRollback(t *testing.T) {
	ctx := context.Background()
	pRepo := newMockProductRepoForOrder()
	sRepo := newMockStockRepoForOrder(pRepo)
	oRepo := newMockOrderRepo()
	uRepo := newMockUserRepoForOrder()

	orderSvc := service.NewOrderService(oRepo, pRepo, sRepo, uRepo)

	prodID := uuid.New()
	_ = pRepo.Create(ctx, &entity.Product{
		ID:        prodID,
		Name:      "Minyak Goreng 2L",
		SellPrice: 34000,
		Stock:     10,
		IsActive:  true,
	})

	buyerID := uuid.New()
	order, err := orderSvc.CreateOrder(ctx, buyerID, request.CreateOrderRequest{
		Items:        []request.OrderItemInput{{ProductID: prodID, Quantity: 3}},
		DeliveryType: entity.DeliveryTypePickup,
		BuyerPhone:   "081234567890",
	})
	if err != nil {
		t.Fatalf("gagal membuat pesanan: %v", err)
	}

	// Stok awal 10 - 3 = 7
	pAfterOrder, _ := pRepo.FindByID(ctx, prodID)
	if pAfterOrder.Stock != 7 {
		t.Fatalf("stok setelah order harus 7, didapat: %d", pAfterOrder.Stock)
	}

	// Pembeli membatalkan pesanan (pending_payment -> cancelled)
	cancelReq := request.UpdateOrderStatusRequest{
		Status: entity.OrderStatusCancelled,
		Notes:  "Pembeli membatalkan pesanan",
	}

	updated, err := orderSvc.UpdateOrderStatus(ctx, order.ID, cancelReq, buyerID, entity.RoleBuyer)
	if err != nil {
		t.Fatalf("pembatalan pesanan gagal: %v", err)
	}
	if updated.Status != entity.OrderStatusCancelled {
		t.Errorf("status harus cancelled, didapat: %s", updated.Status)
	}

	// Verifikasi pengembalian stok atomik (Rollback): 7 + 3 = 10
	pAfterRollback, _ := pRepo.FindByID(ctx, prodID)
	if pAfterRollback.Stock != 10 {
		t.Errorf("stok setelah rollback pembatalan harus kembali ke 10, didapat: %d", pAfterRollback.Stock)
	}
}

// =========================================================================
// TEST SUITE: PENGUJIAN HTTP HANDLER & ROUTER GIN (SHIFT-LEFT TESTING)
// =========================================================================

func setupOrderTestRouter(orderSvc usecase.OrderUsecase, currentUserID uuid.UUID, currentRole entity.UserRole) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	handler := v1.NewOrderHandler(orderSvc)

	// Mock Auth Middleware yang menginjeksi UserID dan Role
	mockAuth := func(c *gin.Context) {
		c.Set("user_id", currentUserID)
		c.Set("user_role", currentRole)
		c.Next()
	}

	mockRequireStoreRole := func(c *gin.Context) {
		roleVal, exists := c.Get("user_role")
		if !exists || (roleVal != entity.RoleCashier && roleVal != entity.RoleOwner) {
			c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "akses khusus kasir atau pemilik"})
			return
		}
		c.Next()
	}

	v1Group := r.Group("/api/v1")
	orders := v1Group.Group("/orders")
	orders.Use(mockAuth)
	{
		// Operasional toko
		store := orders.Group("/store")
		store.Use(mockRequireStoreRole)
		{
			store.GET("", handler.ListStoreOrders)
			store.PATCH("/:id/status", handler.UpdateOrderStatus)
		}

		// Pembeli
		orders.POST("", handler.CreateOrder)
		orders.GET("", handler.ListBuyerOrders)
		orders.GET("/:id", handler.GetOrderDetail)
	}

	return r
}

func TestOrderHTTPHandler(t *testing.T) {
	ctx := context.Background()
	pRepo := newMockProductRepoForOrder()
	sRepo := newMockStockRepoForOrder(pRepo)
	oRepo := newMockOrderRepo()
	uRepo := newMockUserRepoForOrder()

	orderSvc := service.NewOrderService(oRepo, pRepo, sRepo, uRepo)

	prodID := uuid.New()
	_ = pRepo.Create(ctx, &entity.Product{
		ID:        prodID,
		Name:      "Gula Pasir 1kg",
		SellPrice: 17500,
		Stock:     30,
		IsActive:  true,
		Unit:      "kg",
	})

	buyerID := uuid.New()
	_ = uRepo.Create(ctx, &entity.User{
		ID:    buyerID,
		Name:  "Dewi",
		Email: "dewi@gmail.com",
		Phone: "081987654321",
		Role:  entity.RoleBuyer,
	})

	t.Run("POST /api/v1/orders - Sukses Membuat Pesanan (HTTP 201 Created)", func(t *testing.T) {
		router := setupOrderTestRouter(orderSvc, buyerID, entity.RoleBuyer)

		payload := request.CreateOrderRequest{
			Items: []request.OrderItemInput{
				{ProductID: prodID, Quantity: 2},
			},
			DeliveryType: entity.DeliveryTypePickup,
			Notes:        "Ambil jam 10 pagi",
		}

		bodyBytes, _ := json.Marshal(payload)
		req, _ := http.NewRequest(http.MethodPost, "/api/v1/orders", bytes.NewBuffer(bodyBytes))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()

		router.ServeHTTP(w, req)

		if w.Code != http.StatusCreated {
			t.Fatalf("ekspektasi status 201, didapat: %d, body: %s", w.Code, w.Body.String())
		}

		var res struct {
			Success bool                   `json:"success"`
			Data    response.OrderResponse `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &res)

		if !res.Success || res.Data.TotalAmount != 35000 {
			t.Errorf("total pesanan salah: ekspektasi 35000, didapat: %d", res.Data.TotalAmount)
		}
	})

	t.Run("GET /api/v1/orders - Sukses Mengambil Riwayat Pembeli (HTTP 200 OK)", func(t *testing.T) {
		router := setupOrderTestRouter(orderSvc, buyerID, entity.RoleBuyer)

		req, _ := http.NewRequest(http.MethodGet, "/api/v1/orders", nil)
		w := httptest.NewRecorder()

		router.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi status 200, didapat: %d", w.Code)
		}

		var res struct {
			Data struct {
				Items []response.OrderSummaryResponse `json:"items"`
			} `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &res)

		if len(res.Data.Items) == 0 {
			t.Errorf("riwayat belanja pembeli tidak boleh kosong")
		}
	})

	t.Run("GET /api/v1/orders/store - Kasir Diizinkan (HTTP 200), Pembeli Ditolak (HTTP 403 Forbidden)", func(t *testing.T) {
		cashierID := uuid.New()

		// 1. Kasir mengakses: Sukses 200
		cashierRouter := setupOrderTestRouter(orderSvc, cashierID, entity.RoleCashier)
		reqCashier, _ := http.NewRequest(http.MethodGet, "/api/v1/orders/store", nil)
		wCashier := httptest.NewRecorder()
		cashierRouter.ServeHTTP(wCashier, reqCashier)

		if wCashier.Code != http.StatusOK {
			t.Errorf("kasir seharusnya dapat mengakses /api/v1/orders/store (HTTP 200), didapat: %d", wCashier.Code)
		}

		// 2. Pembeli mencoba mengakses: Ditolak 403
		buyerRouter := setupOrderTestRouter(orderSvc, buyerID, entity.RoleBuyer)
		reqBuyer, _ := http.NewRequest(http.MethodGet, "/api/v1/orders/store", nil)
		wBuyer := httptest.NewRecorder()
		buyerRouter.ServeHTTP(wBuyer, reqBuyer)

		if wBuyer.Code != http.StatusForbidden {
			t.Errorf("pembeli harus ditolak dengan HTTP 403 Forbidden pada rute /orders/store, didapat: %d", wBuyer.Code)
		}
	})
}
