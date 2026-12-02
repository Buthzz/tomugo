// Unit test keamanan RBAC dan proteksi buy_price pada endpoint produk (TMG-87)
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
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

type mockProductRepoRBAC struct {
	product *entity.Product
}

func (m *mockProductRepoRBAC) Create(ctx context.Context, product *entity.Product) error {
	return nil
}

func (m *mockProductRepoRBAC) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	if m.product != nil && m.product.ID == id {
		return m.product, nil
	}
	return nil, nil
}

func (m *mockProductRepoRBAC) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	if m.product == nil {
		return []entity.Product{}, 0, nil
	}
	return []entity.Product{*m.product}, 1, nil
}

func (m *mockProductRepoRBAC) Update(ctx context.Context, product *entity.Product) error {
	return nil
}

func (m *mockProductRepoRBAC) Delete(ctx context.Context, id uuid.UUID) error {
	return nil
}

func TestProductsEndpoint_RBACAndBuyPriceRedaction(t *testing.T) {
	gin.SetMode(gin.TestMode)

	prodID := uuid.New()
	repo := &mockProductRepoRBAC{
		product: &entity.Product{
			ID:        prodID,
			Name:      "Minyak Goreng 1L",
			Category:  "Minyak",
			SellPrice: 18000,
			BuyPrice:  14500,
			Stock:     15,
			MinStock:  5,
			Unit:      "botol",
			IsActive:  true,
			CreatedAt: time.Now(),
			UpdatedAt: time.Now(),
		},
	}

	svc := service.NewProductService(repo)
	handler := v1.NewProductHandler(svc)
	authMw := middleware.NewAuthMiddleware(nil)

	setupRouterWithOptionalRole := func(authenticated bool, role entity.UserRole) *gin.Engine {
		r := gin.New()
		r.GET("/api/v1/catalog", handler.ListCatalog)

		products := r.Group("/api/v1/products")
		if !authenticated {
			products.Use(authMw.RequireAuth())
		} else {
			products.Use(func(c *gin.Context) {
				c.Set(middleware.ContextKeyUserID, uuid.New())
				c.Set(middleware.ContextKeyUserRole, role)
				c.Next()
			})
		}
		products.GET("", authMw.RequireRoles(entity.RoleOwner, entity.RoleCashier), handler.ListProducts)
		products.GET("/:id", authMw.RequireRoles(entity.RoleOwner, entity.RoleCashier), handler.GetProduct)
		return r
	}

	t.Run("UnauthenticatedBlockedOnProducts", func(t *testing.T) {
		r := setupRouterWithOptionalRole(false, "")
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401 Unauthorized, got %d", w.Code)
		}
	})

	t.Run("BuyerForbiddenOnProducts", func(t *testing.T) {
		r := setupRouterWithOptionalRole(true, entity.RoleBuyer)
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/products", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Fatalf("expected 403 Forbidden for Buyer, got %d", w.Code)
		}
	})

	t.Run("CashierAllowedButBuyPriceRedacted", func(t *testing.T) {
		r := setupRouterWithOptionalRole(true, entity.RoleCashier)

		reqList, _ := http.NewRequest(http.MethodGet, "/api/v1/products", nil)
		wList := httptest.NewRecorder()
		r.ServeHTTP(wList, reqList)
		if wList.Code != http.StatusOK {
			t.Fatalf("expected 200 OK for Cashier list, got %d", wList.Code)
		}
		if strings.Contains(wList.Body.String(), `"buy_price"`) {
			t.Errorf("buy_price must NOT be exposed to Cashier in list: %s", wList.Body.String())
		}

		reqDetail, _ := http.NewRequest(http.MethodGet, "/api/v1/products/"+prodID.String(), nil)
		wDetail := httptest.NewRecorder()
		r.ServeHTTP(wDetail, reqDetail)
		if wDetail.Code != http.StatusOK {
			t.Fatalf("expected 200 OK for Cashier detail, got %d", wDetail.Code)
		}
		if strings.Contains(wDetail.Body.String(), `"buy_price"`) {
			t.Errorf("buy_price must NOT be exposed to Cashier in detail: %s", wDetail.Body.String())
		}
	})

	t.Run("OwnerReceivesBuyPrice", func(t *testing.T) {
		r := setupRouterWithOptionalRole(true, entity.RoleOwner)
		reqDetail, _ := http.NewRequest(http.MethodGet, "/api/v1/products/"+prodID.String(), nil)
		wDetail := httptest.NewRecorder()
		r.ServeHTTP(wDetail, reqDetail)

		if wDetail.Code != http.StatusOK {
			t.Fatalf("expected 200 OK for Owner detail, got %d", wDetail.Code)
		}

		var env struct {
			Success bool `json:"success"`
			Data    struct {
				BuyPrice *float64 `json:"buy_price"`
			} `json:"data"`
		}
		if err := json.Unmarshal(wDetail.Body.Bytes(), &env); err != nil {
			t.Fatalf("gagal unmarshal JSON: %v", err)
		}
		if env.Data.BuyPrice == nil || *env.Data.BuyPrice != 14500 {
			t.Errorf("expected Owner buy_price = 14500, got %v", env.Data.BuyPrice)
		}
	})

	t.Run("PublicCatalogOmitsBuyPrice", func(t *testing.T) {
		r := setupRouterWithOptionalRole(false, "")
		req, _ := http.NewRequest(http.MethodGet, "/api/v1/catalog", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected 200 OK on public catalog, got %d", w.Code)
		}
		if strings.Contains(w.Body.String(), `"buy_price"`) {
			t.Errorf("public catalog must NEVER expose buy_price: %s", w.Body.String())
		}
	})
}
