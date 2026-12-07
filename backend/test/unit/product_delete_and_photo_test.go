// Unit test untuk perbaikan bug hapus produk (soft-delete filter) dan ganti foto produk (image_path sync & sanitasi key R2)
package unit

import (
	"bytes"
	"context"
	"encoding/json"
	"io"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"strings"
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
	"tomugo/backend/internal/infrastructure/storage"
	"tomugo/backend/internal/service"
)

type spyProductRepoForPhotoAndDelete struct {
	products   map[uuid.UUID]*entity.Product
	lastFilter repository.ProductFilter
}

func newSpyProductRepoForPhotoAndDelete() *spyProductRepoForPhotoAndDelete {
	return &spyProductRepoForPhotoAndDelete{
		products: make(map[uuid.UUID]*entity.Product),
	}
}

func (r *spyProductRepoForPhotoAndDelete) Create(ctx context.Context, product *entity.Product) error {
	if product.ID == uuid.Nil {
		product.ID = uuid.New()
	}
	cp := *product
	r.products[cp.ID] = &cp
	return nil
}

func (r *spyProductRepoForPhotoAndDelete) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	p, ok := r.products[id]
	if !ok {
		return nil, nil
	}
	cp := *p
	return &cp, nil
}

func (r *spyProductRepoForPhotoAndDelete) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	r.lastFilter = filter
	var out []entity.Product
	for _, p := range r.products {
		if filter.IsActive != nil && p.IsActive != *filter.IsActive {
			continue
		}
		out = append(out, *p)
	}
	return out, int64(len(out)), nil
}

func (r *spyProductRepoForPhotoAndDelete) Update(ctx context.Context, product *entity.Product) error {
	cp := *product
	r.products[cp.ID] = &cp
	return nil
}

func (r *spyProductRepoForPhotoAndDelete) Delete(ctx context.Context, id uuid.UUID) error {
	if p, ok := r.products[id]; ok {
		// Simulasi produk yang sudah memiliki riwayat transaksi/stok -> dinonaktifkan (is_active = false)
		p.IsActive = false
	}
	return nil
}

type spyUploadStorage struct {
	storage.StorageService
	uploadedKeys         []string
	uploadedContentTypes []string
}

func (s *spyUploadStorage) Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error) {
	s.uploadedKeys = append(s.uploadedKeys, key)
	s.uploadedContentTypes = append(s.uploadedContentTypes, contentType)
	return s.StorageService.GetURL(key), nil
}

func TestProductService_UpdatePhotoUpdatesAndClearsImagePath(t *testing.T) {
	repo := newSpyProductRepoForPhotoAndDelete()
	mediaRepo := newMockMediaRepo()
	cdnBase := "https://r2-tomugo.zenx.my.id"
	svc := service.NewProductServiceWithMedia(repo, nil, mediaRepo, cdnBase)

	prodID := uuid.New()
	repo.products[prodID] = &entity.Product{
		ID:        prodID,
		Name:      "Botol Viona",
		Category:  "Sembako",
		ImageURL:  cdnBase + "/products/old-photo.webp",
		ImagePath: "products/old-photo.webp",
		SellPrice: 10000,
		BuyPrice:  8000,
		Stock:     10,
		MinStock:  5,
		Unit:      "pcs",
		IsActive:  true,
		CreatedAt: time.Now(),
		UpdatedAt: time.Now(),
	}

	active := true
	// 1. Ganti foto ke URL R2 baru -> image_url dan image_path wajib berubah ke foto baru
	newURL := cdnBase + "/products/new-photo-1234abcd.webp"
	updated, err := svc.UpdateProduct(context.Background(), prodID, request.UpdateProductRequest{
		Name:      "Botol Viona",
		ImageURL:  newURL,
		Category:  "Sembako",
		SellPrice: 10000,
		BuyPrice:  8000,
		Stock:     10,
		MinStock:  5,
		Unit:      "pcs",
		IsActive:  &active,
	})
	if err != nil {
		t.Fatalf("UpdateProduct ganti foto gagal: %v", err)
	}
	if updated.ImageURL != newURL {
		t.Fatalf("expected ImageURL %q, got %q", newURL, updated.ImageURL)
	}
	if repo.products[prodID].ImagePath != "products/new-photo-1234abcd.webp" {
		t.Fatalf("expected ImagePath updated to new key, got %q", repo.products[prodID].ImagePath)
	}

	// 2. Hapus foto (image_url kosong) -> image_url dan image_path harus dibersihkan
	cleared, err := svc.UpdateProduct(context.Background(), prodID, request.UpdateProductRequest{
		Name:      "Botol Viona",
		ImageURL:  "",
		Category:  "Sembako",
		SellPrice: 10000,
		BuyPrice:  8000,
		Stock:     10,
		MinStock:  5,
		Unit:      "pcs",
		IsActive:  &active,
	})
	if err != nil {
		t.Fatalf("UpdateProduct hapus foto gagal: %v", err)
	}
	if cleared.ImageURL != "" {
		t.Fatalf("expected empty ImageURL after removal, got %q", cleared.ImageURL)
	}
	if repo.products[prodID].ImagePath != "" {
		t.Fatalf("expected empty ImagePath after removal, got %q", repo.products[prodID].ImagePath)
	}

	// 3. Tolak skema berbahaya javascript:
	if _, err := svc.UpdateProduct(context.Background(), prodID, request.UpdateProductRequest{
		Name:      "Botol Viona",
		ImageURL:  "javascript:alert(1)",
		Category:  "Sembako",
		SellPrice: 10000,
		BuyPrice:  8000,
		Stock:     10,
		MinStock:  5,
		Unit:      "pcs",
		IsActive:  &active,
	}); err == nil {
		t.Fatalf("expected invalid scheme image_url to be rejected")
	}
}

func TestProductHandler_UploadImageSanitizesFilenameAndListDefaultsActive(t *testing.T) {
	gin.SetMode(gin.TestMode)

	repo := newSpyProductRepoForPhotoAndDelete()
	activeID := uuid.New()
	inactiveID := uuid.New()
	repo.products[activeID] = &entity.Product{ID: activeID, Name: "Produk Aktif", IsActive: true}
	repo.products[inactiveID] = &entity.Product{ID: inactiveID, Name: "Produk Terhapus", IsActive: false}

	baseStorage := storage.NewR2Storage(&config.R2Config{
		PublicURL: "https://r2-tomugo.zenx.my.id",
	})
	spySt := &spyUploadStorage{StorageService: baseStorage}

	svc := service.NewProductService(repo)
	handler := v1.NewProductHandler(svc, spySt)
	authMW := middleware.NewAuthMiddleware(nil)

	r := gin.New()
	grp := r.Group("/api/v1/products")
	grp.Use(func(c *gin.Context) {
		c.Set(middleware.ContextKeyUserID, uuid.New())
		c.Set(middleware.ContextKeyUserRole, entity.RoleOwner)
		c.Next()
	})
	grp.GET("", authMW.RequireRoles(entity.RoleOwner, entity.RoleCashier), handler.ListProducts)
	grp.POST("/upload-image", authMW.RequireRoles(entity.RoleOwner), handler.UploadImage)

	// 1. Default ListProducts tanpa is_active hanya mengembalikan produk aktif (is_active = true)
	reqList := httptest.NewRequest(http.MethodGet, "/api/v1/products", nil)
	recList := httptest.NewRecorder()
	r.ServeHTTP(recList, reqList)
	if recList.Code != http.StatusOK {
		t.Fatalf("expected 200 GET /products, got %d: %s", recList.Code, recList.Body.String())
	}
	if !strings.Contains(recList.Body.String(), "Produk Aktif") || strings.Contains(recList.Body.String(), "Produk Terhapus") {
		t.Fatalf("expected only active products by default, got: %s", recList.Body.String())
	}

	// 2. is_active=all tetap mengembalikan semua produk bila diminta eksplisit
	reqAll := httptest.NewRequest(http.MethodGet, "/api/v1/products?is_active=all", nil)
	recAll := httptest.NewRecorder()
	r.ServeHTTP(recAll, reqAll)
	if !strings.Contains(recAll.Body.String(), "Produk Terhapus") {
		t.Fatalf("expected inactive products when is_active=all, got: %s", recAll.Body.String())
	}

	// 3. UploadImage membersihkan karakter berbahaya dari nama file Android galeri
	var body bytes.Buffer
	writer := multipart.NewWriter(&body)
	part, err := writer.CreateFormFile("image", "WhatsApp Image 2026-12-07 (1) #baru%20.png")
	if err != nil {
		t.Fatalf("CreateFormFile failed: %v", err)
	}
	// Minimal PNG header
	_, _ = part.Write([]byte{0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3, 4})
	_ = writer.Close()

	reqUp := httptest.NewRequest(http.MethodPost, "/api/v1/products/upload-image", &body)
	reqUp.Header.Set("Content-Type", writer.FormDataContentType())
	recUp := httptest.NewRecorder()
	r.ServeHTTP(recUp, reqUp)

	if recUp.Code != http.StatusCreated {
		t.Fatalf("expected 201 upload-image, got %d: %s", recUp.Code, recUp.Body.String())
	}
	var env struct {
		Success bool `json:"success"`
		Data    struct {
			ImageURL string `json:"image_url"`
			Key      string `json:"key"`
		} `json:"data"`
	}
	if err := json.Unmarshal(recUp.Body.Bytes(), &env); err != nil {
		t.Fatalf("unmarshal upload response: %v", err)
	}
	if strings.ContainsAny(env.Data.Key, " ()#%?") {
		t.Fatalf("expected sanitized R2 key without unsafe URL characters, got %q", env.Data.Key)
	}
	if !strings.HasPrefix(env.Data.Key, "products/whatsapp-image-2026-12-07-1-baru-20-") {
		t.Fatalf("unexpected sanitized key prefix: %q", env.Data.Key)
	}
	if len(spySt.uploadedKeys) != 1 || spySt.uploadedKeys[0] != env.Data.Key {
		t.Fatalf("expected storage upload with key %q, got %v", env.Data.Key, spySt.uploadedKeys)
	}
}
