// Unit test fitur laporan penjualan, HPP snapshot historis, zona WIB, dan proteksi RBAC Owner (TMG-80 / PPL-26, PPL-27)
package unit

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

type mockSalesReportRepo struct {
	report   *entity.SalesReport
	err      error
	lastFrom time.Time
	lastTo   time.Time
}

func (m *mockSalesReportRepo) GetTopProducts(ctx context.Context, startTime, endTime time.Time, limit int) ([]entity.TopProduct, error) {
	return make([]entity.TopProduct, 0), nil
}

func (m *mockSalesReportRepo) GetSalesReport(ctx context.Context, startTime, endTime time.Time) (*entity.SalesReport, error) {
	m.lastFrom = startTime
	m.lastTo = endTime
	if m.err != nil {
		return nil, m.err
	}
	return m.report, nil
}

func TestSalesReport_TimezoneWIBAndProfitAccuracy(t *testing.T) {
	// 2026-11-28 23:30:00 WIB = 16:30:00 UTC -> masih tanggal 28 Nov di WIB!
	loc := time.FixedZone("Asia/Jakarta", 7*3600)
	fixedUTC := time.Date(2026, 11, 28, 16, 30, 0, 0, time.UTC)

	repo := &mockSalesReportRepo{
		report: &entity.SalesReport{
			POSCashRevenue:      250000,
			POSNonCashRevenue:   150000,
			POSTransactionCount: 4,
			OnlineOrderRevenue:  300000,
			OnlineOrderCount:    2,
			TotalRevenue:        700000,
			TotalCost:           515000,
			GrossProfit:         185000,
			TotalTransactions:   6,
			DailyPoints: []entity.DailySalesPoint{
				{
					Date:             "2026-11-28",
					Revenue:          700000,
					CostOfGoods:      515000,
					GrossProfit:      185000,
					TransactionCount: 6,
				},
			},
			TopProducts:         make([]entity.TopProduct, 0),
			MissingCostProducts: make([]entity.MissingCostProduct, 0),
		},
	}

	svc := service.NewReportServiceWithClock(repo, func() time.Time { return fixedUTC })
	res, err := svc.GetSalesReport(context.Background(), "daily", "", "")
	if err != nil {
		t.Fatalf("unexpected error GetSalesReport: %v", err)
	}

	if res.Timezone != "Asia/Jakarta" {
		t.Fatalf("expected timezone Asia/Jakarta, got %s", res.Timezone)
	}
	expectedStart := time.Date(2026, 11, 28, 0, 0, 0, 0, loc)
	if !repo.lastFrom.Equal(expectedStart) {
		t.Fatalf("expected WIB start %v, got %v", expectedStart, repo.lastFrom)
	}
	if res.POSCashRevenue != 250000 || res.POSNonCashRevenue != 150000 || res.OnlineOrderRevenue != 300000 {
		t.Fatalf("expected cash=250000 noncash=150000 online=300000, got %+v", res)
	}
	if res.GrossProfit != 185000 || res.TotalRevenue != 700000 || res.TotalCost != 515000 {
		t.Fatalf("expected profit=185000, got %d", res.GrossProfit)
	}
}

func TestSalesReport_HistoricalCostSnapshotInTransactionAndOrder(t *testing.T) {
	// Verifikasi CostPriceSnapshot tertangkap saat checkout/transaksi sebelum buy_price produk berubah nanti
	prodID := uuid.New()
	prodRepo := newMockProductRepoForOrder()
	prodRepo.products[prodID] = &entity.Product{
		ID:        prodID,
		Name:      "Gula Pasir 1kg",
		SellPrice: 17000,
		BuyPrice:  13500,
		Stock:     20,
		IsActive:  true,
		Unit:      "kg",
	}

	orderRepo := newMockOrderRepo()
	stockRepo := newMockStockRepoForOrder(prodRepo)
	orderSvc := service.NewOrderService(orderRepo, prodRepo, stockRepo, nil)

	ord, err := orderSvc.CreateOrder(context.Background(), uuid.New(), request.CreateOrderRequest{
		Items:           []request.OrderItemInput{{ProductID: prodID, Quantity: 2}},
		DeliveryType:    entity.DeliveryTypePickup,
		BuyerPhone:      "081234567890",
		ShippingAddress: "Ambil di Toko",
	})
	if err != nil {
		t.Fatalf("CreateOrder failed: %v", err)
	}
	if len(ord.Items) != 1 || ord.Items[0].CostPriceSnapshot != 13500 {
		t.Fatalf("expected historical cost_price_snapshot 13500, got %+v", ord.Items)
	}

	// Naikkan harga modal masa depan -> snapshot pesanan lampau tetap 13500
	prodRepo.products[prodID].BuyPrice = 16000
	saved, _ := orderRepo.FindByID(context.Background(), ord.ID)
	if saved.Items[0].CostPriceSnapshot != 13500 {
		t.Fatalf("expected historical snapshot untouched at 13500, got %d", saved.Items[0].CostPriceSnapshot)
	}
}

func TestSalesReport_HandlerRBACAndAntiNullAndNoErrorLeak(t *testing.T) {
	gin.SetMode(gin.TestMode)

	// 1. Sukses Owner & slice kosong di-serialize menjadi [] bukan null
	okRepo := &mockSalesReportRepo{
		report: &entity.SalesReport{
			DailyPoints:         nil,
			TopProducts:         nil,
			MissingCostProducts: nil,
		},
	}
	reportHandler := v1.NewReportHandler(service.NewReportService(okRepo))

	makeRouter := func(h *v1.ReportHandler, role entity.UserRole, authenticated bool) *gin.Engine {
		r := gin.New()
		authMW := middleware.NewAuthMiddleware(nil)
		grp := r.Group("/api/v1/reports")
		grp.Use(func(c *gin.Context) {
			if !authenticated {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"code": "AUTH_UNAUTHORIZED", "message": "wajib login"})
				return
			}
			c.Set(middleware.ContextKeyUserRole, role)
			c.Next()
		})
		grp.Use(authMW.RequireRoles(entity.RoleOwner))
		grp.GET("/sales", h.GetSalesReport)
		return r
	}

	// Owner allowed
	recOwner := httptest.NewRecorder()
	reqOwner := httptest.NewRequest(http.MethodGet, "/api/v1/reports/sales?period=weekly", nil)
	makeRouter(reportHandler, entity.RoleOwner, true).ServeHTTP(recOwner, reqOwner)
	if recOwner.Code != http.StatusOK {
		t.Fatalf("expected HTTP 200 for Owner, got %d: %s", recOwner.Code, recOwner.Body.String())
	}
	rawJSON := recOwner.Body.String()
	if !strings.Contains(rawJSON, `"daily_points":[]`) || !strings.Contains(rawJSON, `"missing_cost_products":[]`) {
		t.Fatalf("expected non-null empty arrays [] in JSON, got %s", rawJSON)
	}

	// Cashier forbidden (403)
	recCashier := httptest.NewRecorder()
	reqCashier := httptest.NewRequest(http.MethodGet, "/api/v1/reports/sales", nil)
	makeRouter(reportHandler, entity.RoleCashier, true).ServeHTTP(recCashier, reqCashier)
	if recCashier.Code != http.StatusForbidden {
		t.Fatalf("expected HTTP 403 for Cashier, got %d", recCashier.Code)
	}

	// Error internal DB tidak boleh bocor
	errRepo := &mockSalesReportRepo{err: errors.New("pq: secret internal table password column leaked")}
	errHandler := v1.NewReportHandler(service.NewReportService(errRepo))
	recErr := httptest.NewRecorder()
	reqErr := httptest.NewRequest(http.MethodGet, "/api/v1/reports/sales", nil)
	makeRouter(errHandler, entity.RoleOwner, true).ServeHTTP(recErr, reqErr)
	if recErr.Code != http.StatusInternalServerError {
		t.Fatalf("expected HTTP 500 on repo error, got %d", recErr.Code)
	}
	var errBody map[string]any
	_ = json.Unmarshal(recErr.Body.Bytes(), &errBody)
	if strings.Contains(recErr.Body.String(), "secret internal table") {
		t.Fatalf("raw internal DB error leaked in HTTP response: %s", recErr.Body.String())
	}
}
