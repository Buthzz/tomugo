// Unit test fitur produk terlaris (5 teratas) untuk dashboard Owner (TMG-83, TMG-84 / PPL-28)
package unit

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

// mockReportRepo mensimulasikan ReportRepository untuk pengujian unit produk terlaris.
type mockReportRepo struct {
	products []entity.TopProduct
	lastFrom time.Time
	lastTo   time.Time
	lastLim  int
}

func (m *mockReportRepo) GetTopProducts(ctx context.Context, startTime, endTime time.Time, limit int) ([]entity.TopProduct, error) {
	m.lastFrom = startTime
	m.lastTo = endTime
	m.lastLim = limit

	if len(m.products) == 0 {
		return make([]entity.TopProduct, 0), nil
	}
	if limit > 0 && len(m.products) > limit {
		return m.products[:limit], nil
	}
	return m.products, nil
}

func (m *mockReportRepo) GetSalesReport(ctx context.Context, startTime, endTime time.Time) (*entity.SalesReport, error) {
	m.lastFrom = startTime
	m.lastTo = endTime
	return &entity.SalesReport{
		DailyPoints:         make([]entity.DailySalesPoint, 0),
		TopProducts:         make([]entity.TopProduct, 0),
		MissingCostProducts: make([]entity.MissingCostProduct, 0),
	}, nil
}

func sampleTopProducts() []entity.TopProduct {
	return []entity.TopProduct{
		{ProductID: uuid.New(), Name: "Beras Ramos 5kg", Category: "Beras", Unit: "sak", TotalSold: 45, TotalRevenue: 3150000},
		{ProductID: uuid.New(), Name: "Minyak Goreng 1L", Category: "Minyak", Unit: "botol", TotalSold: 38, TotalRevenue: 684000},
		{ProductID: uuid.New(), Name: "Gula Pasir 1kg", Category: "Gula", Unit: "kg", TotalSold: 30, TotalRevenue: 510000},
		{ProductID: uuid.New(), Name: "Telur Ayam 1kg", Category: "Telur", Unit: "kg", TotalSold: 24, TotalRevenue: 672000},
		{ProductID: uuid.New(), Name: "Mi Instan Goreng", Category: "Mi Instan", Unit: "pcs", TotalSold: 20, TotalRevenue: 60000},
		{ProductID: uuid.New(), Name: "Tepung Terigu 1kg", Category: "Tepung", Unit: "kg", TotalSold: 12, TotalRevenue: 144000},
	}
}

func TestGetTopProducts_WeekAndLimitFive(t *testing.T) {
	repo := &mockReportRepo{products: sampleTopProducts()}
	svc := service.NewReportService(repo)

	res, err := svc.GetTopProducts(context.Background(), "", 0)
	if err != nil {
		t.Fatalf("tidak diharapkan error, didapat: %v", err)
	}

	if res.Period != entity.ReportPeriodWeek {
		t.Errorf("expected default period 'week', got '%s'", res.Period)
	}
	if res.TotalItems != 5 || len(res.Items) != 5 {
		t.Fatalf("expected 5 top products, got total_items=%d len=%d", res.TotalItems, len(res.Items))
	}
	if res.Items[0].Rank != 1 || res.Items[0].Name != "Beras Ramos 5kg" {
		t.Errorf("expected rank 1 'Beras Ramos 5kg', got rank=%d name=%s", res.Items[0].Rank, res.Items[0].Name)
	}
	if res.Items[4].Rank != 5 || res.Items[4].Name != "Mi Instan Goreng" {
		t.Errorf("expected rank 5 'Mi Instan Goreng', got rank=%d name=%s", res.Items[4].Rank, res.Items[4].Name)
	}
}

func TestGetTopProducts_MonthPeriod(t *testing.T) {
	repo := &mockReportRepo{products: sampleTopProducts()}
	svc := service.NewReportService(repo)

	res, err := svc.GetTopProducts(context.Background(), "month", 5)
	if err != nil {
		t.Fatalf("tidak diharapkan error, didapat: %v", err)
	}

	if res.Period != entity.ReportPeriodMonth {
		t.Errorf("expected period 'month', got '%s'", res.Period)
	}
	if !repo.lastTo.After(repo.lastFrom) {
		t.Errorf("rentang tanggal tidak valid: from=%v to=%v", repo.lastFrom, repo.lastTo)
	}
}

func TestGetTopProducts_InvalidPeriod(t *testing.T) {
	repo := &mockReportRepo{products: sampleTopProducts()}
	svc := service.NewReportService(repo)

	_, err := svc.GetTopProducts(context.Background(), "year", 5)
	if err == nil {
		t.Fatal("diharapkan error validasi untuk periode 'year'")
	}
}

func TestGetTopProducts_EmptyReturnsArrayNotNull(t *testing.T) {
	repo := &mockReportRepo{products: make([]entity.TopProduct, 0)}
	svc := service.NewReportService(repo)

	res, err := svc.GetTopProducts(context.Background(), "week", 5)
	if err != nil {
		t.Fatalf("tidak diharapkan error, didapat: %v", err)
	}

	raw, err := json.Marshal(res)
	if err != nil {
		t.Fatalf("gagal marshal JSON: %v", err)
	}
	if !strings.Contains(string(raw), `"items":[]`) {
		t.Errorf("expected empty array 'items':[], got JSON: %s", string(raw))
	}
}

func TestGetTopProducts_HandlerAndRBAC(t *testing.T) {
	repo := &mockReportRepo{products: sampleTopProducts()}
	svc := service.NewReportService(repo)
	handler := v1.NewReportHandler(svc)
	authMiddleware := middleware.NewAuthMiddleware(nil)

	setupTestRouter := func(role entity.UserRole) *gin.Engine {
		r := gin.New()
		r.GET("/api/v1/reports/top-products", func(c *gin.Context) {
			c.Set(middleware.ContextKeyUserRole, role)
			c.Next()
		}, authMiddleware.RequireRoles(entity.RoleOwner), handler.GetTopProducts)
		return r
	}

	t.Run("OwnerAllowed", func(t *testing.T) {
		r := setupTestRouter(entity.RoleOwner)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/reports/top-products?period=week&limit=5", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected HTTP 200 for Owner, got %d: %s", w.Code, w.Body.String())
		}

		var envelope struct {
			Success bool                         `json:"success"`
			Data    response.TopProductsResponse `json:"data"`
		}
		if err := json.Unmarshal(w.Body.Bytes(), &envelope); err != nil {
			t.Fatalf("gagal unmarshal response: %v", err)
		}
		if !envelope.Success || len(envelope.Data.Items) != 5 {
			t.Errorf("expected success=true and 5 items, got success=%v items=%d", envelope.Success, len(envelope.Data.Items))
		}
	})

	t.Run("CashierForbidden", func(t *testing.T) {
		r := setupTestRouter(entity.RoleCashier)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/reports/top-products", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Errorf("expected HTTP 403 for Cashier, got %d", w.Code)
		}
	})
}
