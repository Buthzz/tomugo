// Full-stack E2E regression test API & RBAC seluruh alur Sprint 1-4 tanpa ketergantungan DB eksternal (TMG-89, TMG-124)
package e2e

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"sort"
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
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/infrastructure/cache"
	"tomugo/backend/internal/infrastructure/payment"
	"tomugo/backend/internal/infrastructure/shipping"
	"tomugo/backend/internal/infrastructure/storage"
	"tomugo/backend/internal/service"
)

func init() {
	gin.SetMode(gin.TestMode)
}

// =====================================================================
// In-Memory Repositories & External Clients (Deterministic E2E Fixture)
// =====================================================================

type e2eState struct {
	mu           sync.RWMutex
	users        map[uuid.UUID]*entity.User
	products     map[uuid.UUID]*entity.Product
	movements    []entity.StockMovement
	transactions map[uuid.UUID]*entity.Transaction
	orders       map[uuid.UUID]*entity.Order
	media        map[string]*entity.MediaUpload
	store        *entity.StoreSettings
	sessions     map[string]*entity.Session
}

func newE2EState() *e2eState {
	return &e2eState{
		users:        make(map[uuid.UUID]*entity.User),
		products:     make(map[uuid.UUID]*entity.Product),
		transactions: make(map[uuid.UUID]*entity.Transaction),
		orders:       make(map[uuid.UUID]*entity.Order),
		media:        make(map[string]*entity.MediaUpload),
		sessions:     make(map[string]*entity.Session),
		store: &entity.StoreSettings{
			ID:             "store-01",
			Name:           "Toko Muttoyah Go",
			Address:        "Jl. Raya Telang, Kamal, Bangkalan 69112",
			Phone:          "081234567890",
			OperatingHours: "07:00 - 21:00 WIB",
			UpdatedAt:      time.Now(),
		},
	}
}

type e2eUserRepo struct{ s *e2eState }

func (r *e2eUserRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	u, ok := r.s.users[id]
	if !ok {
		return nil, nil
	}
	cp := *u
	return &cp, nil
}
func (r *e2eUserRepo) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	for _, u := range r.s.users {
		if strings.EqualFold(u.Email, email) {
			cp := *u
			return &cp, nil
		}
	}
	return nil, nil
}
func (r *e2eUserRepo) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	return nil, nil
}
func (r *e2eUserRepo) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	for _, existing := range r.s.users {
		if strings.EqualFold(existing.Email, user.Email) {
			existing.GoogleID = user.GoogleID
			if existing.Name == "" {
				existing.Name = user.Name
			}
			if existing.AvatarURL == "" {
				existing.AvatarURL = user.AvatarURL
			}
			existing.Role = user.Role
			cp := *existing
			return &cp, nil
		}
	}
	if user.ID == uuid.Nil {
		user.ID = uuid.New()
	}
	cp := *user
	r.s.users[cp.ID] = &cp
	return &cp, nil
}
func (r *e2eUserRepo) Update(ctx context.Context, user *entity.User) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	cp := *user
	r.s.users[cp.ID] = &cp
	return nil
}
func (r *e2eUserRepo) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	var out []*entity.User
	for _, u := range r.s.users {
		if u.Role == entity.RoleCashier || u.Role == entity.RoleKasir {
			cp := *u
			out = append(out, &cp)
		}
	}
	return out, nil
}
func (r *e2eUserRepo) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	return r.UpsertFromGoogle(ctx, cashier)
}
func (r *e2eUserRepo) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	return r.Update(ctx, cashier)
}
func (r *e2eUserRepo) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if u, ok := r.s.users[id]; ok {
		u.IsActive = isActive
	}
	return nil
}
func (r *e2eUserRepo) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	delete(r.s.users, id)
	return nil
}
func (r *e2eUserRepo) FindAll(ctx context.Context) ([]*entity.User, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	var out []*entity.User
	for _, u := range r.s.users {
		cp := *u
		out = append(out, &cp)
	}
	return out, nil
}
func (r *e2eUserRepo) UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error) {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if u, ok := r.s.users[id]; ok {
		u.Role = role
		u.IsActive = isActive
		cp := *u
		return &cp, nil
	}
	return nil, nil
}

type e2eAuthRepo struct{ s *e2eState }

func (r *e2eAuthRepo) CreateSession(ctx context.Context, session *entity.Session) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	cp := *session
	r.s.sessions[cp.RefreshToken] = &cp
	return nil
}
func (r *e2eAuthRepo) FindSessionByRefreshToken(ctx context.Context, rt string) (*entity.Session, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	sess, ok := r.s.sessions[rt]
	if !ok {
		return nil, nil
	}
	cp := *sess
	return &cp, nil
}
func (r *e2eAuthRepo) RevokeSession(ctx context.Context, rt string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	delete(r.s.sessions, rt)
	return nil
}
func (r *e2eAuthRepo) RevokeAllUserSessions(ctx context.Context, userID uuid.UUID) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	for k, v := range r.s.sessions {
		if v.UserID == userID {
			delete(r.s.sessions, k)
		}
	}
	return nil
}

type e2eStoreRepo struct{ s *e2eState }

func (r *e2eStoreRepo) GetStore(ctx context.Context) (*entity.StoreSettings, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	cp := *r.s.store
	return &cp, nil
}
func (r *e2eStoreRepo) UpdateStore(ctx context.Context, st *entity.StoreSettings) (*entity.StoreSettings, error) {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	cp := *st
	r.s.store = &cp
	return &cp, nil
}

type e2eProductRepo struct{ s *e2eState }

func (r *e2eProductRepo) Create(ctx context.Context, p *entity.Product) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if p.ID == uuid.Nil {
		p.ID = uuid.New()
	}
	now := time.Now()
	p.CreatedAt = now
	p.UpdatedAt = now
	cp := *p
	r.s.products[cp.ID] = &cp
	return nil
}
func (r *e2eProductRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	p, ok := r.s.products[id]
	if !ok {
		return nil, nil
	}
	cp := *p
	return &cp, nil
}
func (r *e2eProductRepo) FindAll(ctx context.Context, f repository.ProductFilter) ([]entity.Product, int64, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	out := make([]entity.Product, 0)
	for _, p := range r.s.products {
		if f.IsActive != nil && p.IsActive != *f.IsActive {
			continue
		}
		if f.LowStockOnly != nil && *f.LowStockOnly && !p.IsLowStock() {
			continue
		}
		out = append(out, *p)
	}
	return out, int64(len(out)), nil
}
func (r *e2eProductRepo) Update(ctx context.Context, p *entity.Product) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	p.UpdatedAt = time.Now()
	cp := *p
	r.s.products[cp.ID] = &cp
	return nil
}
func (r *e2eProductRepo) Delete(ctx context.Context, id uuid.UUID) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	delete(r.s.products, id)
	return nil
}

type e2eWeeklySalesRepo struct{}

func (r *e2eWeeklySalesRepo) GetWeeklySalesLast3Weeks(ctx context.Context, ids []uuid.UUID, ref time.Time) (map[uuid.UUID][3]int, error) {
	res := make(map[uuid.UUID][3]int, len(ids))
	for _, id := range ids {
		res[id] = [3]int{6, 9, 12} // SMA-3 = 9
	}
	return res, nil
}

type e2eStockRepo struct{ s *e2eState }

func (r *e2eStockRepo) RecordMovement(ctx context.Context, m *entity.StockMovement) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	r.s.movements = append(r.s.movements, *m)
	return nil
}
func (r *e2eStockRepo) GetMovementsByProductID(ctx context.Context, productID uuid.UUID, limit, offset int) ([]entity.StockMovement, int64, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	var out []entity.StockMovement
	for _, m := range r.s.movements {
		if m.ProductID == productID {
			out = append(out, m)
		}
	}
	return out, int64(len(out)), nil
}
func (r *e2eStockRepo) DeductStockAtomic(ctx context.Context, productID uuid.UUID, qty int, mov *entity.StockMovement) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	p, ok := r.s.products[productID]
	if !ok {
		return errors.New("produk tidak ditemukan")
	}
	if p.Stock < qty {
		return entity.ErrInsufficientStock
	}
	p.Stock -= qty
	if mov != nil {
		r.s.movements = append(r.s.movements, *mov)
	}
	return nil
}
func (r *e2eStockRepo) AddStockAtomic(ctx context.Context, productID uuid.UUID, qty int, mov *entity.StockMovement) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	p, ok := r.s.products[productID]
	if !ok {
		return errors.New("produk tidak ditemukan")
	}
	p.Stock += qty
	if mov != nil {
		r.s.movements = append(r.s.movements, *mov)
	}
	return nil
}

type e2eTxRepo struct{ s *e2eState }

func (r *e2eTxRepo) Create(ctx context.Context, tx *entity.Transaction) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	for _, it := range tx.Items {
		if p, ok := r.s.products[it.ProductID]; ok {
			if p.Stock < it.Quantity {
				return entity.ErrInsufficientStock
			}
			p.Stock -= it.Quantity
		}
	}
	cp := *tx
	cp.Items = append([]entity.TransactionItem(nil), tx.Items...)
	r.s.transactions[cp.ID] = &cp
	return nil
}
func (r *e2eTxRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Transaction, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	tx, ok := r.s.transactions[id]
	if !ok {
		return nil, nil
	}
	cp := *tx
	return &cp, nil
}
func (r *e2eTxRepo) FindByCode(ctx context.Context, code string) (*entity.Transaction, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	for _, tx := range r.s.transactions {
		if tx.Code == code {
			cp := *tx
			return &cp, nil
		}
	}
	return nil, nil
}
func (r *e2eTxRepo) FindAll(ctx context.Context, filter request.TransactionFilter) ([]entity.Transaction, int64, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	out := make([]entity.Transaction, 0, len(r.s.transactions))
	for _, tx := range r.s.transactions {
		out = append(out, *tx)
	}
	return out, int64(len(out)), nil
}

type e2eOrderRepo struct{ s *e2eState }

func (r *e2eOrderRepo) Create(ctx context.Context, order *entity.Order) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	cp := *order
	cp.Items = append([]entity.OrderItem(nil), order.Items...)
	r.s.orders[cp.ID] = &cp
	return nil
}
func (r *e2eOrderRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Order, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	o, ok := r.s.orders[id]
	if !ok {
		return nil, nil
	}
	cp := *o
	cp.Items = append([]entity.OrderItem(nil), o.Items...)
	return &cp, nil
}
func (r *e2eOrderRepo) FindByOrderNumber(ctx context.Context, orderNumber string) (*entity.Order, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	for _, o := range r.s.orders {
		if o.OrderNumber == orderNumber {
			cp := *o
			cp.Items = append([]entity.OrderItem(nil), o.Items...)
			return &cp, nil
		}
	}
	return nil, nil
}
func (r *e2eOrderRepo) FindAllByBuyer(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]entity.Order, int64, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	out := make([]entity.Order, 0)
	for _, o := range r.s.orders {
		if o.BuyerID == buyerID {
			out = append(out, *o)
		}
	}
	return out, int64(len(out)), nil
}
func (r *e2eOrderRepo) FindAllForStore(ctx context.Context, filter request.StoreOrderFilter) ([]entity.Order, int64, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	out := make([]entity.Order, 0, len(r.s.orders))
	for _, o := range r.s.orders {
		out = append(out, *o)
	}
	return out, int64(len(out)), nil
}
func (r *e2eOrderRepo) UpdateStatus(ctx context.Context, id uuid.UUID, status entity.OrderStatus, notes string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if o, ok := r.s.orders[id]; ok {
		o.Status = status
		if notes != "" {
			o.Notes = notes
		}
		o.UpdatedAt = time.Now()
	}
	return nil
}
func (r *e2eOrderRepo) UpdatePaymentInfo(ctx context.Context, id uuid.UUID, method, ref string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if o, ok := r.s.orders[id]; ok {
		o.PaymentMethod = method
		o.PaymentRef = ref
	}
	return nil
}
func (r *e2eOrderRepo) FindByBiteshipOrderID(ctx context.Context, biteshipID string) (*entity.Order, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	for _, o := range r.s.orders {
		if o.BiteshipOrderID == biteshipID {
			cp := *o
			return &cp, nil
		}
	}
	return nil, nil
}
func (r *e2eOrderRepo) UpdateShippingBooking(ctx context.Context, id uuid.UUID, bID, waybill, shipStatus string, weight int) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if o, ok := r.s.orders[id]; ok {
		o.BiteshipOrderID = bID
		o.WaybillNumber = waybill
		o.ShippingStatus = shipStatus
		o.ShippingStatusWeight = weight
	}
	return nil
}
func (r *e2eOrderRepo) UpdateShippingWebhook(ctx context.Context, id uuid.UUID, shipStatus string, weight int, waybill string, actualCost, diff int64) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if o, ok := r.s.orders[id]; ok {
		o.ShippingStatus = shipStatus
		o.ShippingStatusWeight = weight
		if waybill != "" {
			o.WaybillNumber = waybill
		}
		o.ActualShippingCost = actualCost
		o.ShippingCostDiff = diff
	}
	return nil
}
func (r *e2eOrderRepo) UpdateManualWaybill(ctx context.Context, id uuid.UUID, courierCode, courierName, waybill string, newStatus entity.OrderStatus, notes string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if o, ok := r.s.orders[id]; ok {
		if courierCode != "" {
			o.CourierCode = courierCode
		}
		if courierName != "" {
			o.CourierName = courierName
		}
		o.WaybillNumber = waybill
		o.Status = newStatus
		o.Notes = notes
		o.UpdatedAt = time.Now()
	}
	return nil
}

type e2eReportRepo struct{ s *e2eState }

func (r *e2eReportRepo) GetTopProducts(ctx context.Context, start, end time.Time, limit int) ([]entity.TopProduct, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	agg := make(map[uuid.UUID]*entity.TopProduct)
	addItem := func(pid uuid.UUID, name string, qty int, sub int64) {
		item, ok := agg[pid]
		if !ok {
			item = &entity.TopProduct{ProductID: pid, Name: name, Unit: "pcs"}
			agg[pid] = item
		}
		item.TotalSold += int64(qty)
		item.TotalRevenue += sub
	}
	for _, tx := range r.s.transactions {
		for _, it := range tx.Items {
			addItem(it.ProductID, it.ProductName, it.Quantity, it.Subtotal)
		}
	}
	for _, o := range r.s.orders {
		if o.Status == entity.OrderStatusPaid || o.Status == entity.OrderStatusProcessing || o.Status == entity.OrderStatusShipped || o.Status == entity.OrderStatusDelivered {
			for _, it := range o.Items {
				addItem(it.ProductID, it.ProductName, it.Quantity, it.Subtotal)
			}
		}
	}
	out := make([]entity.TopProduct, 0, len(agg))
	for _, v := range agg {
		out = append(out, *v)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].TotalSold > out[j].TotalSold })
	if len(out) > limit {
		out = out[:limit]
	}
	return out, nil
}
func (r *e2eReportRepo) GetSalesReport(ctx context.Context, start, end time.Time) (*entity.SalesReport, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	rep := &entity.SalesReport{}
	for _, tx := range r.s.transactions {
		rep.POSTransactionCount++
		if tx.PaymentMethod == entity.PaymentMethodCash {
			rep.POSCashRevenue += tx.TotalAmount
		} else {
			rep.POSNonCashRevenue += tx.TotalAmount
		}
		for _, it := range tx.Items {
			rep.TotalCost += int64(it.Quantity) * it.CostPriceSnapshot
		}
	}
	for _, o := range r.s.orders {
		if o.Status == entity.OrderStatusPaid || o.Status == entity.OrderStatusProcessing || o.Status == entity.OrderStatusShipped || o.Status == entity.OrderStatusDelivered {
			rep.OnlineOrderCount++
			rep.OnlineOrderRevenue += o.Subtotal
			for _, it := range o.Items {
				rep.TotalCost += int64(it.Quantity) * it.CostPriceSnapshot
			}
		}
	}
	rep.TotalRevenue = rep.POSCashRevenue + rep.POSNonCashRevenue + rep.OnlineOrderRevenue
	rep.GrossProfit = rep.TotalRevenue - rep.TotalCost
	rep.TotalTransactions = rep.POSTransactionCount + rep.OnlineOrderCount
	top, _ := r.GetTopProducts(ctx, start, end, 5)
	rep.TopProducts = top
	return rep, nil
}

type e2eMediaRepo struct{ s *e2eState }

func (r *e2eMediaRepo) CreatePending(ctx context.Context, up *entity.MediaUpload) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	cp := *up
	r.s.media[cp.ObjectKey] = &cp
	return nil
}
func (r *e2eMediaRepo) FindByObjectKey(ctx context.Context, key string) (*entity.MediaUpload, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	m, ok := r.s.media[key]
	if !ok {
		return nil, nil
	}
	cp := *m
	return &cp, nil
}
func (r *e2eMediaRepo) MarkAttached(ctx context.Context, key string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	m, ok := r.s.media[key]
	if !ok {
		return fmt.Errorf("not found")
	}
	m.Status = entity.MediaStatusAttached
	return nil
}
func (r *e2eMediaRepo) ListStalePending(ctx context.Context, olderThan time.Time, limit int) ([]entity.MediaUpload, error) {
	r.s.mu.RLock()
	defer r.s.mu.RUnlock()
	out := make([]entity.MediaUpload, 0)
	for _, m := range r.s.media {
		if m.Status == entity.MediaStatusPending && m.CreatedAt.Before(olderThan) {
			out = append(out, *m)
		}
	}
	return out, nil
}
func (r *e2eMediaRepo) MarkDeleted(ctx context.Context, key string) error {
	r.s.mu.Lock()
	defer r.s.mu.Unlock()
	if m, ok := r.s.media[key]; ok {
		m.Status = entity.MediaStatusDeleted
	}
	return nil
}

type e2eBiteshipStub struct{}

func (b *e2eBiteshipStub) GetCourierRates(ctx context.Context, query shipping.CourierRateQuery) ([]shipping.BiteshipRateOption, bool, error) {
	return []shipping.BiteshipRateOption{
		{CourierCode: "jne", CourierName: "JNE", CourierServiceCode: "reg", CourierServiceName: "Reguler", Price: 18000, Duration: "2 - 3 hari"},
		{CourierCode: "gosend", CourierName: "GoSend", CourierServiceCode: "instant", CourierServiceName: "Instant", Price: 25000, Duration: "1 - 2 jam"},
	}, false, nil
}
func (b *e2eBiteshipStub) CreateShipmentOrder(ctx context.Context, req shipping.CreateShipmentRequest) (*shipping.BiteshipOrderResponse, error) {
	return &shipping.BiteshipOrderResponse{BiteshipOrderID: "BSHIP-E2E-1", WaybillNumber: "RESI-AUTO-1", Status: "confirmed"}, nil
}
func (b *e2eBiteshipStub) ValidateWebhookSignature(body []byte, sig string) error { return nil }
func (b *e2eBiteshipStub) OriginPostalCode() string                               { return "69112" }

// =====================================================================
// Comprehensive Full-Router API & RBAC E2E Regression Suite
// =====================================================================

func doJSONReq(r http.Handler, method, path, token string, body any) *httptest.ResponseRecorder {
	var buf bytes.Buffer
	if body != nil {
		_ = json.NewEncoder(&buf).Encode(body)
	}
	req := httptest.NewRequest(method, path, &buf)
	req.Header.Set("Content-Type", "application/json")
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	rec := httptest.NewRecorder()
	r.ServeHTTP(rec, req)
	return rec
}

func TestE2E_FullAPIRegressionAndRBAC(t *testing.T) {
	state := newE2EState()
	owner := &entity.User{ID: uuid.New(), Email: "owner@tomugo.id", Name: "Owner Muttoyah", Role: entity.RoleOwner, IsActive: true}
	cashier := &entity.User{ID: uuid.New(), Email: "kasir@tomugo.id", Name: "Kasir Zakaria", Role: entity.RoleCashier, IsActive: true}
	buyer := &entity.User{ID: uuid.New(), Email: "pembeli@tomugo.id", Name: "Pembeli Satu", Role: entity.RoleBuyer, IsActive: true}
	otherBuyer := &entity.User{ID: uuid.New(), Email: "pembeli2@tomugo.id", Name: "Pembeli Lain", Role: entity.RoleBuyer, IsActive: true}
	for _, u := range []*entity.User{owner, cashier, buyer, otherBuyer} {
		state.users[u.ID] = u
	}

	jwtCfg := config.JWTConfig{
		Secret:              "e2e-super-secret-jwt-key-minimum-32-chars",
		AccessExpiryMinutes: 60,
		RefreshExpiryDays:   7,
	}
	duitkuCfg := config.DuitkuConfig{
		MerchantCode: "DS12345",
		APIKey:       "e2e-duitku-key-secret", // gitleaks:allow
		Env:          "sandbox",
	}
	r2Cfg := config.R2Config{
		AccountID:         "acc-e2e",
		AccessKeyID:       "r2-key",    // gitleaks:allow
		SecretAccessKey:   "r2-secret", // gitleaks:allow
		BucketName:        "public-assets",
		PrivateBucketName: "private-docs",
		Endpoint:          "https://acc-e2e.r2.cloudflarestorage.com",
		PublicURL:         "https://r2-tomugo.zenx.my.id",
	}

	userRepo := &e2eUserRepo{s: state}
	authRepo := &e2eAuthRepo{s: state}
	storeRepo := &e2eStoreRepo{s: state}
	prodRepo := &e2eProductRepo{s: state}
	stockRepo := &e2eStockRepo{s: state}
	txRepo := &e2eTxRepo{s: state}
	orderRepo := &e2eOrderRepo{s: state}
	reportRepo := &e2eReportRepo{s: state}
	mediaRepo := &e2eMediaRepo{s: state}

	tokenSvc := service.NewTokenService(&jwtCfg)
	authSvc := service.NewAuthService(userRepo, authRepo, tokenSvc)
	storageSvc := storage.NewR2Storage(&r2Cfg)
	userSvc := service.NewUserServiceWithMedia(userRepo, mediaRepo, storageSvc.PublicBaseURL())
	storeSvc := service.NewStoreServiceWithMedia(storeRepo, mediaRepo, storageSvc.PublicBaseURL())
	prodSvc := service.NewProductServiceWithMedia(prodRepo, &e2eWeeklySalesRepo{}, mediaRepo, storageSvc.PublicBaseURL())
	stockSvc := service.NewStockService(prodRepo, stockRepo)
	txSvc := service.NewTransactionService(prodRepo, txRepo, userRepo)
	duitkuClient := payment.NewDuitkuClient(&duitkuCfg)
	paySvc := service.NewPaymentService(duitkuClient, orderRepo, stockRepo)
	shipSvc := service.NewShippingService(&e2eBiteshipStub{}, cache.NewRateQuoteStore(), prodRepo, orderRepo, storeRepo)
	orderSvc := service.NewOrderServiceWithShipping(orderRepo, prodRepo, stockRepo, userRepo, shipSvc)
	mediaSvc := service.NewMediaService(mediaRepo, storageSvc)
	reportSvc := service.NewReportService(reportRepo)

	router := v1.SetupRouter(v1.RouterConfig{
		AuthHandler:        v1.NewAuthHandler(authSvc),
		UserHandler:        v1.NewUserHandler(userSvc, storageSvc),
		StoreHandler:       v1.NewStoreHandler(storeSvc, storageSvc),
		ProductHandler:     v1.NewProductHandler(prodSvc, storageSvc),
		StockHandler:       v1.NewStockHandler(stockSvc),
		TransactionHandler: v1.NewTransactionHandler(txSvc),
		PaymentHandler:     v1.NewPaymentHandler(paySvc),
		OrderHandler:       v1.NewOrderHandler(orderSvc),
		ShippingHandler:    v1.NewShippingHandler(shipSvc),
		MediaHandler:       v1.NewMediaHandler(mediaSvc),
		ReportHandler:      v1.NewReportHandler(reportSvc),
		HealthHandler:      v1.NewHealthHandler(nil),
		DocsHandler:        v1.NewDocsHandler(),
		AuthMiddleware:     middleware.NewAuthMiddleware(authSvc),
	})

	ownerTok, _ := tokenSvc.GenerateAccessToken(owner)
	cashierTok, _ := tokenSvc.GenerateAccessToken(cashier)
	buyerTok, _ := tokenSvc.GenerateAccessToken(buyer)
	otherBuyerTok, _ := tokenSvc.GenerateAccessToken(otherBuyer)

	// 1. Health & Scalar/OpenAPI Endpoints (/health dan /healthz + sinkronisasi container OpenAPI + versi lokal)
	versionsMD, err := os.ReadFile("../../../VERSIONS.md")
	if err != nil {
		t.Fatalf("failed reading VERSIONS.md: %v", err)
	}
	for _, p := range []string{"/", "/privacy", "/terms"} {
		rec := doJSONReq(router, http.MethodGet, p, "", nil)
		if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), "TOMUGO") {
			t.Fatalf("expected 200 HTML page on %s, got %d", p, rec.Code)
		}
	}
	for _, p := range []string{"/health", "/healthz"} {
		rec := doJSONReq(router, http.MethodGet, p, "", nil)
		if rec.Code != http.StatusOK {
			t.Fatalf("expected 200 on %s, got %d", p, rec.Code)
		}
		var env map[string]any
		_ = json.Unmarshal(rec.Body.Bytes(), &env)
		dataMap, _ := env["data"].(map[string]any)
		ver, _ := dataMap["version"].(string)
		if ver == "" || !bytes.Contains(versionsMD, []byte(ver)) {
			t.Fatalf("expected %s version %q recorded in VERSIONS.md", p, ver)
		}
	}
	backendSpec, err := os.ReadFile("../../docs/openapi.yaml")
	if err != nil {
		t.Fatalf("failed reading backend/docs/openapi.yaml: %v", err)
	}
	rootSpec, err := os.ReadFile("../../../docs/openapi.yaml")
	if err != nil {
		t.Fatalf("failed reading docs/openapi.yaml: %v", err)
	}
	if !bytes.Equal(backendSpec, rootSpec) {
		t.Fatalf("backend/docs/openapi.yaml drifted from root docs/openapi.yaml; Docker container will serve stale API docs")
	}
	for _, requiredPath := range []string{
		"/api/v1/shipping/rates:",
		"/api/v1/orders/store/{id}/waybill:",
		"/api/v1/reports/sales:",
		"/api/v1/reports/top-products:",
		"/api/v1/media/presign-upload:",
		"/api/v1/users:",
		"/api/v1/users/{id}/role:",
	} {
		if !bytes.Contains(backendSpec, []byte(requiredPath)) {
			t.Fatalf("backend/docs/openapi.yaml missing Sprint 4 path %s", requiredPath)
		}
	}

	// 2. Media Presign Upload + Auto-Attach via POST /api/v1/products (TMG-134)
	presignRec := doJSONReq(router, http.MethodPost, "/api/v1/media/presign-upload", ownerTok, request.PresignUploadRequest{
		AssetType:   entity.MediaAssetProduct,
		ContentType: "image/webp",
		SizeBytes:   150000,
	})
	if presignRec.Code != http.StatusCreated {
		t.Fatalf("expected 201 presign-upload, got %d: %s", presignRec.Code, presignRec.Body.String())
	}
	var presignEnv struct {
		Data struct {
			ObjectKey string `json:"object_key"`
			PublicURL string `json:"public_url"`
		} `json:"data"`
	}
	_ = json.Unmarshal(presignRec.Body.Bytes(), &presignEnv)

	createProdRec := doJSONReq(router, http.MethodPost, "/api/v1/products", ownerTok, request.CreateProductRequest{
		Name:      "Minyak Goreng 2L",
		Category:  "Sembako",
		ImageURL:  presignEnv.Data.PublicURL,
		SellPrice: 36000,
		BuyPrice:  31000,
		Stock:     10,
		MinStock:  5,
		Unit:      "pouch",
	})
	if createProdRec.Code != http.StatusCreated {
		t.Fatalf("expected 201 create product, got %d: %s", createProdRec.Code, createProdRec.Body.String())
	}
	var createdProdEnv struct {
		Data struct {
			ID uuid.UUID `json:"id"`
		} `json:"data"`
	}
	_ = json.Unmarshal(createProdRec.Body.Bytes(), &createdProdEnv)
	prodID := createdProdEnv.Data.ID

	if med, _ := mediaRepo.FindByObjectKey(context.Background(), presignEnv.Data.ObjectKey); med == nil || med.Status != entity.MediaStatusAttached {
		t.Fatalf("expected product image auto-attached on create, got %+v", med)
	}

	// 3. RBAC Matrix Checks across roles (TMG-87, TMG-80, TMG-84, TMG-78, TMG-134)
	rbacChecks := []struct {
		method string
		path   string
		token  string
		want   int
	}{
		{http.MethodGet, "/api/v1/products", "", http.StatusUnauthorized},
		{http.MethodGet, "/api/v1/products", buyerTok, http.StatusForbidden},
		{http.MethodGet, "/api/v1/products", cashierTok, http.StatusOK},
		{http.MethodGet, "/api/v1/catalog", "", http.StatusOK},
		{http.MethodGet, "/api/v1/products/low-stock", buyerTok, http.StatusForbidden},
		{http.MethodGet, "/api/v1/reports/sales", cashierTok, http.StatusForbidden},
		{http.MethodGet, "/api/v1/reports/top-products", buyerTok, http.StatusForbidden},
		{http.MethodPost, "/api/v1/media/cleanup-orphans", cashierTok, http.StatusForbidden},
		{http.MethodPost, "/api/v1/media/cleanup-orphans", ownerTok, http.StatusOK},
		{http.MethodGet, "/api/v1/cashiers", cashierTok, http.StatusForbidden},
		{http.MethodGet, "/api/v1/cashiers", ownerTok, http.StatusOK},
	}
	for _, tc := range rbacChecks {
		rec := doJSONReq(router, tc.method, tc.path, tc.token, nil)
		if rec.Code != tc.want {
			t.Fatalf("RBAC mismatch %s %s: want %d, got %d (%s)", tc.method, tc.path, tc.want, rec.Code, rec.Body.String())
		}
	}
	// Pastikan catalog & cashier list TIDAK membocorkan buy_price
	catBody := doJSONReq(router, http.MethodGet, "/api/v1/catalog", "", nil).Body.String()
	if strings.Contains(catBody, "buy_price") {
		t.Fatalf("catalog leaked buy_price: %s", catBody)
	}
	cashierProdBody := doJSONReq(router, http.MethodGet, "/api/v1/products", cashierTok, nil).Body.String()
	if strings.Contains(cashierProdBody, `"buy_price":31000`) {
		t.Fatalf("cashier product response leaked buy_price: %s", cashierProdBody)
	}

	// 4. Kasir POS Transaction (TMG-38, TMG-39) -> Stok turun 10 -> 4 (< min_stock 5) -> Low stock SMA-3 terpicu
	posRec := doJSONReq(router, http.MethodPost, "/api/v1/transactions", cashierTok, request.CreateTransactionRequest{
		Items:         []request.TransactionItemInput{{ProductID: prodID, Quantity: 6}},
		PaidAmount:    250000,
		PaymentMethod: entity.PaymentMethodCash,
	})
	if posRec.Code != http.StatusCreated {
		t.Fatalf("expected 201 POS transaction, got %d: %s", posRec.Code, posRec.Body.String())
	}
	if lowRec := doJSONReq(router, http.MethodGet, "/api/v1/products/low-stock", ownerTok, nil); lowRec.Code != http.StatusOK || !strings.Contains(lowRec.Body.String(), "Minyak Goreng 2L") {
		t.Fatalf("expected Minyak Goreng in low-stock alert, got %d: %s", lowRec.Code, lowRec.Body.String())
	}

	// 5. Shipping Rates Anti-Spoofing & Checkout -> Duitku Webhook -> Manual Waybill (TMG-74, TMG-62, TMG-78)
	// 5a. Tolak client shipping_cost spoofing & instant tanpa GPS
	spoofCost := int64(0)
	if rec := doJSONReq(router, http.MethodPost, "/api/v1/orders", buyerTok, request.CreateOrderRequest{
		Items:              []request.OrderItemInput{{ProductID: prodID, Quantity: 1}},
		DeliveryType:       entity.DeliveryTypeCourier,
		ClientShippingCost: &spoofCost,
	}); rec.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 rejecting client shipping_cost spoofing, got %d", rec.Code)
	}
	if rec := doJSONReq(router, http.MethodPost, "/api/v1/orders", buyerTok, request.CreateOrderRequest{
		Items:              []request.OrderItemInput{{ProductID: prodID, Quantity: 1}},
		DeliveryType:       entity.DeliveryTypeCourier,
		CourierServiceCode: "instant",
	}); rec.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 rejecting instant courier without GPS, got %d", rec.Code)
	}

	// 5b. Hitung tarif luar desa -> dapat quote JNE -> Checkout 2 pcs (stok 4 -> 2)
	ratesRec := doJSONReq(router, http.MethodPost, "/api/v1/shipping/rates", buyerTok, request.CalculateShippingRatesRequest{
		DeliveryType:          "courier",
		DestinationAddress:    "Jl. Tunjungan No. 10 Surabaya",
		DestinationPostalCode: "60111",
		Items:                 []request.ShippingRateItemRequest{{ProductID: prodID, Quantity: 2}},
	})
	if ratesRec.Code != http.StatusOK {
		t.Fatalf("expected 200 shipping rates, got %d: %s", ratesRec.Code, ratesRec.Body.String())
	}
	var ratesEnv struct {
		Data struct {
			Options []struct {
				DeliveryType string `json:"delivery_type"`
				CourierCode  string `json:"courier_code"`
				RateQuoteID  string `json:"rate_quote_id"`
			} `json:"options"`
		} `json:"data"`
	}
	_ = json.Unmarshal(ratesRec.Body.Bytes(), &ratesEnv)
	var jneQuote string
	for _, opt := range ratesEnv.Data.Options {
		if opt.DeliveryType == "courier" && opt.CourierCode == "jne" {
			jneQuote = opt.RateQuoteID
		}
	}
	if jneQuote == "" {
		t.Fatalf("expected JNE rate_quote_id in shipping options")
	}

	orderRec := doJSONReq(router, http.MethodPost, "/api/v1/orders", buyerTok, request.CreateOrderRequest{
		Items:                 []request.OrderItemInput{{ProductID: prodID, Quantity: 2}},
		DeliveryType:          entity.DeliveryTypeCourier,
		BuyerPhone:            "081234567890",
		ShippingAddress:       "Jl. Tunjungan No. 10 Surabaya",
		DestinationPostalCode: "60111",
		CourierCode:           "jne",
		CourierServiceCode:    "reg",
		RateQuoteID:           jneQuote,
	})
	if orderRec.Code != http.StatusCreated {
		t.Fatalf("expected 201 create order, got %d: %s", orderRec.Code, orderRec.Body.String())
	}
	var orderEnv struct {
		Data struct {
			ID                 uuid.UUID `json:"id"`
			OrderNumber        string    `json:"order_number"`
			TotalAmount        int64     `json:"total_amount"`
			WaybillStatusLabel string    `json:"waybill_status_label"`
		} `json:"data"`
	}
	_ = json.Unmarshal(orderRec.Body.Bytes(), &orderEnv)
	if orderEnv.Data.TotalAmount != 90000 || orderEnv.Data.WaybillStatusLabel != "Belum dikirim" {
		t.Fatalf("unexpected initial order payload: %+v", orderEnv.Data)
	}

	// Book courier ditolak sebelum PAID
	if rec := doJSONReq(router, http.MethodPost, fmt.Sprintf("/api/v1/orders/%s/book-courier", orderEnv.Data.ID), cashierTok, request.BookCourierRequest{}); rec.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 booking courier before PAID, got %d", rec.Code)
	}

	// 5c. Duitku Callback Settlement "00" (valid MD5 signature) -> order PAID
	amtStr := fmt.Sprintf("%d", orderEnv.Data.TotalAmount)
	sig := duitkuClient.CalculateCallbackSignature(amtStr, orderEnv.Data.OrderNumber)
	cbRec := doJSONReq(router, http.MethodPost, "/api/v1/payments/duitku/callback", "", request.DuitkuCallbackPayload{
		MerchantCode:    duitkuCfg.MerchantCode,
		Amount:          amtStr,
		MerchantOrderId: orderEnv.Data.OrderNumber,
		ResultCode:      "00",
		Reference:       "DUITKU-REF-E2E-001",
		Signature:       sig,
	})
	if cbRec.Code != http.StatusOK {
		t.Fatalf("expected 200 duitku callback, got %d: %s", cbRec.Code, cbRec.Body.String())
	}

	// 5d. Buyer lain dilarang mengintip detail pesanan / resi (RBAC ownership TMG-77)
	if rec := doJSONReq(router, http.MethodGet, fmt.Sprintf("/api/v1/orders/%s", orderEnv.Data.ID), otherBuyerTok, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 cross-buyer order access, got %d", rec.Code)
	}

	// 5e. Pencatatan resi manual oleh Kasir (TMG-78) -> Buyer dilarang (403), Kasir berhasil (200) -> status "shipped"
	waybillPath := fmt.Sprintf("/api/v1/orders/store/%s/waybill", orderEnv.Data.ID)
	if rec := doJSONReq(router, http.MethodPatch, waybillPath, buyerTok, request.UpdateOrderWaybillRequest{WaybillNumber: "JP88776655"}); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 buyer manual waybill, got %d", rec.Code)
	}
	wbRec := doJSONReq(router, http.MethodPatch, waybillPath, cashierTok, request.UpdateOrderWaybillRequest{
		WaybillNumber: "JP8877665544",
		CourierName:   "JNE Reguler",
		CourierCode:   "jne",
	})
	if wbRec.Code != http.StatusOK {
		t.Fatalf("expected 200 cashier waybill update, got %d: %s", wbRec.Code, wbRec.Body.String())
	}
	buyerDetail := doJSONReq(router, http.MethodGet, fmt.Sprintf("/api/v1/orders/%s", orderEnv.Data.ID), buyerTok, nil)
	if buyerDetail.Code != http.StatusOK || !strings.Contains(buyerDetail.Body.String(), "JP8877665544") || !strings.Contains(buyerDetail.Body.String(), `"waybill_status_label":"Dikirim"`) {
		t.Fatalf("expected buyer order detail with recorded waybill and Dikirim label, got %d: %s", buyerDetail.Code, buyerDetail.Body.String())
	}

	// 5f. Biteship monotonic webhook (picked -> 4; stale allocated -> 2 ignored)
	_ = doJSONReq(router, http.MethodPost, "/api/v1/shipping/biteship/webhook", "", request.BiteshipWebhookPayload{
		OrderReferenceID: orderEnv.Data.OrderNumber,
		Status:           "picked",
	})
	_ = doJSONReq(router, http.MethodPost, "/api/v1/shipping/biteship/webhook", "", request.BiteshipWebhookPayload{
		OrderReferenceID: orderEnv.Data.OrderNumber,
		Status:           "allocated",
	})
	if ord, _ := orderRepo.FindByID(context.Background(), orderEnv.Data.ID); ord == nil || ord.ShippingStatus != "picked" {
		t.Fatalf("expected shipping status preserved at picked against stale webhook, got %+v", ord)
	}

	// 6. Owner Reports & Top Products (TMG-80, TMG-84)
	salesRec := doJSONReq(router, http.MethodGet, "/api/v1/reports/sales?period=monthly", ownerTok, nil)
	if salesRec.Code != http.StatusOK {
		t.Fatalf("expected 200 sales report for owner, got %d: %s", salesRec.Code, salesRec.Body.String())
	}
	var salesEnv struct {
		Data struct {
			POSCashRevenue     int64 `json:"pos_cash_revenue"`
			OnlineOrderRevenue int64 `json:"online_order_revenue"`
			TotalRevenue       int64 `json:"total_revenue"`
			GrossProfit        int64 `json:"gross_profit"`
		} `json:"data"`
	}
	_ = json.Unmarshal(salesRec.Body.Bytes(), &salesEnv)
	// POS: 6*36000 = 216000; Online: 2*36000 = 72000; TotalRevenue = 288000; HPP = 8*31000 = 248000; Laba = 40000
	if salesEnv.Data.POSCashRevenue != 216000 || salesEnv.Data.OnlineOrderRevenue != 72000 || salesEnv.Data.GrossProfit != 40000 {
		t.Fatalf("unexpected sales report calculation: %+v", salesEnv.Data)
	}

	topRec := doJSONReq(router, http.MethodGet, "/api/v1/reports/top-products?period=week", ownerTok, nil)
	if topRec.Code != http.StatusOK || !strings.Contains(topRec.Body.String(), `"total_sold":8`) {
		t.Fatalf("expected top-products total_sold=8, got %d: %s", topRec.Code, topRec.Body.String())
	}

	// 7. Arbitrary Email Auto-Registration (pembeli) & Owner Account/Role Management
	arbLoginRec := doJSONReq(router, http.MethodPost, "/api/v1/auth/google", "", request.GoogleLoginRequest{
		IDToken: "mock-google-sembarang.user@gmail.com",
	})
	if arbLoginRec.Code != http.StatusOK {
		t.Fatalf("expected 200 arbitrary email login, got %d: %s", arbLoginRec.Code, arbLoginRec.Body.String())
	}
	var arbLoginEnv struct {
		Data struct {
			User struct {
				ID   uuid.UUID `json:"id"`
				Role string    `json:"role"`
			} `json:"user"`
		} `json:"data"`
	}
	_ = json.Unmarshal(arbLoginRec.Body.Bytes(), &arbLoginEnv)
	if arbLoginEnv.Data.User.Role != string(entity.RolePembeli) {
		t.Fatalf("expected unregistered Google email default role 'pembeli', got %q", arbLoginEnv.Data.User.Role)
	}

	// Non-owner dilarang akses daftar semua akun & ubah role (403)
	if rec := doJSONReq(router, http.MethodGet, "/api/v1/users", buyerTok, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 buyer GET /users, got %d", rec.Code)
	}
	if rec := doJSONReq(router, http.MethodGet, "/api/v1/users", cashierTok, nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 cashier GET /users, got %d", rec.Code)
	}
	roleUpdatePath := fmt.Sprintf("/api/v1/users/%s/role", arbLoginEnv.Data.User.ID)
	if rec := doJSONReq(router, http.MethodPatch, roleUpdatePath, cashierTok, request.UpdateUserRoleRequest{Role: "kasir"}); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 cashier PATCH /users/:id/role, got %d", rec.Code)
	}

	// Owner melihat daftar semua akun terdaftar
	listUsersRec := doJSONReq(router, http.MethodGet, "/api/v1/users", ownerTok, nil)
	if listUsersRec.Code != http.StatusOK || !strings.Contains(listUsersRec.Body.String(), "sembarang.user@gmail.com") {
		t.Fatalf("expected 200 GET /users containing sembarang.user@gmail.com, got %d: %s", listUsersRec.Code, listUsersRec.Body.String())
	}

	// Owner dilarang self-demote
	if rec := doJSONReq(router, http.MethodPatch, fmt.Sprintf("/api/v1/users/%s/role", owner.ID), ownerTok, request.UpdateUserRoleRequest{Role: "pembeli"}); rec.Code != http.StatusBadRequest {
		t.Fatalf("expected 400 owner self-demotion guard, got %d", rec.Code)
	}

	// Owner assign arbitrary user menjadi kasir -> login ulang mempertahankan role kasir dari DB
	assignRec := doJSONReq(router, http.MethodPatch, roleUpdatePath, ownerTok, request.UpdateUserRoleRequest{Role: "kasir"})
	if assignRec.Code != http.StatusOK || !strings.Contains(assignRec.Body.String(), `"role":"kasir"`) {
		t.Fatalf("expected 200 role assign kasir, got %d: %s", assignRec.Code, assignRec.Body.String())
	}
	reloginRec := doJSONReq(router, http.MethodPost, "/api/v1/auth/google", "", request.GoogleLoginRequest{
		IDToken: "mock-google-sembarang.user@gmail.com",
	})
	if reloginRec.Code != http.StatusOK || !strings.Contains(reloginRec.Body.String(), `"role":"kasir"`) {
		t.Fatalf("expected persistent role 'kasir' on subsequent Google login, got %d: %s", reloginRec.Code, reloginRec.Body.String())
	}

	// Owner nonaktifkan user -> login ulang ditolak 403
	inactive := false
	deactRec := doJSONReq(router, http.MethodPatch, roleUpdatePath, ownerTok, request.UpdateUserRoleRequest{Role: "kasir", IsActive: &inactive})
	if deactRec.Code != http.StatusOK || !strings.Contains(deactRec.Body.String(), `"is_active":false`) {
		t.Fatalf("expected 200 deactivate user, got %d: %s", deactRec.Code, deactRec.Body.String())
	}
	blockedRec := doJSONReq(router, http.MethodPost, "/api/v1/auth/google", "", request.GoogleLoginRequest{
		IDToken: "mock-google-sembarang.user@gmail.com",
	})
	if blockedRec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 deactivated user Google login, got %d: %s", blockedRec.Code, blockedRec.Body.String())
	}
}
