// Unit test untuk modul Informasi Toko (Store Settings)
package unit

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/entity"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/service"
)

type mockStoreRepository struct {
	store *entity.StoreSettings
}

func (m *mockStoreRepository) GetStore(ctx context.Context) (*entity.StoreSettings, error) {
	if m.store == nil {
		m.store = &entity.StoreSettings{
			ID:             "default",
			Name:           "TOMUGO (Toko Muttoyah Go)",
			Address:        "Jl. Raya Telang No. 12, Bangkalan",
			Phone:          "081234567890",
			OperatingHours: "07:00 - 21:00 WIB",
			Description:    "Toko Kelontong Modern Mitra Resmi TOMUGO (Toko Muttoyah Go)",
			UpdatedAt:      time.Now(),
		}
	}
	return m.store, nil
}

func (m *mockStoreRepository) UpdateStore(ctx context.Context, settings *entity.StoreSettings) (*entity.StoreSettings, error) {
	m.store = settings
	m.store.UpdatedAt = time.Now()
	return m.store, nil
}

func TestStoreService_GetAndUpdateStore(t *testing.T) {
	repo := &mockStoreRepository{}
	svc := service.NewStoreService(repo)

	// 1. Get Store
	storeResp, err := svc.GetStore(context.Background())
	if err != nil {
		t.Fatalf("GetStore gagal: %v", err)
	}
	if storeResp.Name != "TOMUGO (Toko Muttoyah Go)" {
		t.Errorf("ekspektasi nama toko 'TOMUGO (Toko Muttoyah Go)', didapat '%s'", storeResp.Name)
	}

	// 2. Update Store
	updated, err := svc.UpdateStore(context.Background(), request.UpdateStoreRequest{
		Name:    "Toko Muttoyah Sejahtera",
		Address: "Jl. Baru No. 99",
		Phone:   "081999888777",
	})
	if err != nil {
		t.Fatalf("UpdateStore gagal: %v", err)
	}
	if updated.Name != "Toko Muttoyah Sejahtera" {
		t.Errorf("ekspektasi nama terupdate 'Toko Muttoyah Sejahtera', didapat '%s'", updated.Name)
	}
	if updated.Address != "Jl. Baru No. 99" {
		t.Errorf("ekspektasi alamat terupdate, didapat '%s'", updated.Address)
	}
}

func TestStoreHandler_GetAndUpdateStore(t *testing.T) {
	gin.SetMode(gin.TestMode)
	repo := &mockStoreRepository{}
	svc := service.NewStoreService(repo)
	handler := v1.NewStoreHandler(svc, nil)

	r := gin.New()
	r.GET("/api/v1/store", handler.GetStore)
	r.PUT("/api/v1/store", handler.UpdateStore)

	// 1. Test GET /api/v1/store
	req := httptest.NewRequest(http.MethodGet, "/api/v1/store", nil)
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Errorf("ekspektasi status 200, didapat %d", w.Code)
	}

	// 2. Test PUT /api/v1/store
	body := `{"name":"Toko TOMUGO Bangkalan","phone":"0812345678"}`
	putReq := httptest.NewRequest(http.MethodPut, "/api/v1/store", strings.NewReader(body))
	putReq.Header.Set("Content-Type", "application/json")
	wPut := httptest.NewRecorder()
	r.ServeHTTP(wPut, putReq)
	if wPut.Code != http.StatusOK {
		t.Errorf("ekspektasi status 200 pada update toko, didapat %d", wPut.Code)
	}
}
