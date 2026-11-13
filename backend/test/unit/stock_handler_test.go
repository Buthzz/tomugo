// Unit test endpoint HTTP manajemen dan mutasi stok barang (TMG-33 / PPL-06, PPL-07)
package unit

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/service"
)

func TestStockHTTPHandler_OperationsAndRBAC(t *testing.T) {
	gin.SetMode(gin.TestMode)

	ctx := context.Background()
	productRepo := newMockProductRepository()
	stockRepo := newMockStockRepository(productRepo)

	prod := &entity.Product{
		ID:        uuid.New(),
		Name:      "Beras Merah 5kg",
		Stock:     15,
		SellPrice: 85000,
		BuyPrice:  75000,
		Unit:      "karung",
		IsActive:  true,
	}
	_ = productRepo.Create(ctx, prod)

	stockService := service.NewStockService(productRepo, stockRepo)
	stockHandler := v1.NewStockHandler(stockService)

	operatorID := uuid.New()

	setupStockRouter := func(role entity.UserRole, authenticated bool) *gin.Engine {
		r := gin.New()
		authMock := func(c *gin.Context) {
			if !authenticated || role == "" {
				c.AbortWithStatusJSON(http.StatusUnauthorized, gin.H{"success": false, "message": "unauthorized"})
				return
			}
			c.Set(middleware.ContextKeyUserID, operatorID)
			c.Set(middleware.ContextKeyUserRole, role)
			c.Next()
		}

		stockGroup := r.Group("/api/v1/stocks")
		stockGroup.Use(authMock)
		{
			// AddStock: Khusus Owner
			stockGroup.POST("/add", func(c *gin.Context) {
				if entity.NormalizeRole(role) != entity.RoleOwner {
					c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
					return
				}
				stockHandler.AddStock(c)
			})

			// DeductStock: Kasir & Owner
			stockGroup.POST("/deduct", func(c *gin.Context) {
				norm := entity.NormalizeRole(role)
				if norm != entity.RoleOwner && norm != entity.RoleKasir {
					c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
					return
				}
				stockHandler.DeductStock(c)
			})

			// AdjustStock: Khusus Owner
			stockGroup.POST("/adjust", func(c *gin.Context) {
				if entity.NormalizeRole(role) != entity.RoleOwner {
					c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
					return
				}
				stockHandler.AdjustStock(c)
			})

			// Movements: Kasir & Owner
			stockGroup.GET("/movements/:id", func(c *gin.Context) {
				norm := entity.NormalizeRole(role)
				if norm != entity.RoleOwner && norm != entity.RoleKasir {
					c.AbortWithStatusJSON(http.StatusForbidden, gin.H{"success": false, "message": "forbidden"})
					return
				}
				stockHandler.GetMovements(c)
			})
		}

		return r
	}

	// 1. Uji Tambah Stok (Restock) oleh Owner (200 OK)
	t.Run("Owner dapat restock barang masuk (PPL-07)", func(t *testing.T) {
		r := setupStockRouter(entity.RoleOwner, true)
		payload := map[string]interface{}{
			"product_id": prod.ID.String(),
			"quantity":   20,
			"notes":      "Restock distributor beras",
		}
		b, _ := json.Marshal(payload)
		req := httptest.NewRequest(http.MethodPost, "/api/v1/stocks/add", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi 200 OK untuk AddStock, didapat %d: %s", w.Code, w.Body.String())
		}

		var res struct {
			Success bool                           `json:"success"`
			Data    response.StockMovementResponse `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &res)
		if !res.Success {
			t.Error("ekspektasi success = true")
		}
		if res.Data.Type != entity.MovementTypeIn {
			t.Errorf("tipe mutasi salah: ekspektasi 'in', didapat %s", res.Data.Type)
		}
	})

	// 2. Uji Kasir dilarang Restock (403 Forbidden)
	t.Run("Kasir dilarang restock barang masuk", func(t *testing.T) {
		r := setupStockRouter(entity.RoleKasir, true)
		payload := map[string]interface{}{
			"product_id": prod.ID.String(),
			"quantity":   10,
		}
		b, _ := json.Marshal(payload)
		req := httptest.NewRequest(http.MethodPost, "/api/v1/stocks/add", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Errorf("Kasir seharusnya dilarang restock (403), didapat: %d", w.Code)
		}
	})

	// 3. Uji Potong Stok oleh Kasir (200 OK)
	t.Run("Kasir dapat memotong stok transaksi POS (PPL-06)", func(t *testing.T) {
		r := setupStockRouter(entity.RoleKasir, true)
		payload := map[string]interface{}{
			"product_id":     prod.ID.String(),
			"quantity":       5,
			"reference_type": "pos_transaction",
			"notes":          "Penjualan langsung kasir",
		}
		b, _ := json.Marshal(payload)
		req := httptest.NewRequest(http.MethodPost, "/api/v1/stocks/deduct", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi 200 OK untuk DeductStock, didapat %d: %s", w.Code, w.Body.String())
		}

		var res struct {
			Success bool                           `json:"success"`
			Data    response.StockMovementResponse `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &res)
		if res.Data.Type != entity.MovementTypeOut {
			t.Errorf("tipe mutasi salah: ekspektasi 'out', didapat %s", res.Data.Type)
		}
	})

	// 4. Uji Penyesuaian Stok Opname oleh Owner (200 OK)
	t.Run("Owner dapat melakukan penyesuaian stok opname", func(t *testing.T) {
		r := setupStockRouter(entity.RoleOwner, true)
		payload := map[string]interface{}{
			"product_id": prod.ID.String(),
			"new_stock":  40,
			"reason":     "Audit stok fisik mingguan",
		}
		b, _ := json.Marshal(payload)
		req := httptest.NewRequest(http.MethodPost, "/api/v1/stocks/adjust", bytes.NewBuffer(b))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi 200 OK untuk AdjustStock, didapat %d: %s", w.Code, w.Body.String())
		}

		var res struct {
			Success bool                           `json:"success"`
			Data    response.StockMovementResponse `json:"data"`
		}
		_ = json.Unmarshal(w.Body.Bytes(), &res)
		if res.Data.Type != entity.MovementTypeAdjustment {
			t.Errorf("tipe mutasi salah: ekspektasi 'adjustment', didapat %s", res.Data.Type)
		}
	})

	// 5. Uji Riwayat Mutasi Stok
	t.Run("Ambil riwayat mutasi stok produk", func(t *testing.T) {
		r := setupStockRouter(entity.RoleOwner, true)
		req := httptest.NewRequest(http.MethodGet, fmt.Sprintf("/api/v1/stocks/movements/%s", prod.ID), nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("ekspektasi 200 OK untuk GetMovements, didapat %d: %s", w.Code, w.Body.String())
		}
	})
}
