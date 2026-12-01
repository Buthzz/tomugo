// Pengujian unit presigned upload/download Cloudflare R2, validasi MIME/ukuran, dan pembersihan berkas yatim (TMG-134)
package unit

import (
	"bytes"
	"context"
	"encoding/json"
	"io"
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
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/infrastructure/storage"
	"tomugo/backend/internal/service"
)

type mockMediaRepo struct {
	mu      sync.Mutex
	records map[string]*entity.MediaUpload
}

func newMockMediaRepo() *mockMediaRepo {
	return &mockMediaRepo{records: make(map[string]*entity.MediaUpload)}
}

func (m *mockMediaRepo) CreatePending(ctx context.Context, upload *entity.MediaUpload) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	cp := *upload
	if cp.ID == uuid.Nil {
		cp.ID = uuid.New()
	}
	m.records[cp.ObjectKey] = &cp
	return nil
}

func (m *mockMediaRepo) FindByObjectKey(ctx context.Context, objectKey string) (*entity.MediaUpload, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	rec, ok := m.records[objectKey]
	if !ok {
		return nil, nil
	}
	cp := *rec
	return &cp, nil
}

func (m *mockMediaRepo) MarkAttached(ctx context.Context, objectKey string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	rec, ok := m.records[objectKey]
	if !ok {
		return http.ErrMissingFile
	}
	rec.Status = entity.MediaStatusAttached
	return nil
}

func (m *mockMediaRepo) ListStalePending(ctx context.Context, olderThan time.Time, limit int) ([]entity.MediaUpload, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	out := make([]entity.MediaUpload, 0)
	for _, rec := range m.records {
		if rec.Status == entity.MediaStatusPending && rec.CreatedAt.Before(olderThan) {
			out = append(out, *rec)
		}
	}
	return out, nil
}

func (m *mockMediaRepo) MarkDeleted(ctx context.Context, objectKey string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	if rec, ok := m.records[objectKey]; ok {
		rec.Status = entity.MediaStatusDeleted
	}
	return nil
}

type spyStorageService struct {
	storage.StorageService
	mu           sync.Mutex
	deletedCalls []string
}

func (s *spyStorageService) DeleteFromBucket(ctx context.Context, bucket, key string) error {
	s.mu.Lock()
	s.deletedCalls = append(s.deletedCalls, bucket+"/"+key)
	s.mu.Unlock()
	return nil
}

func (s *spyStorageService) Upload(ctx context.Context, key string, data io.Reader, contentType string) (string, error) {
	return s.StorageService.GetURL(key), nil
}

func TestMediaService_ValidationObjectKeyAndOrphanCleanup(t *testing.T) {
	baseStorage := storage.NewR2Storage(&config.R2Config{
		AccountID:         "acc-123",
		AccessKeyID:       "test-key",    // gitleaks:allow
		SecretAccessKey:   "test-secret", // gitleaks:allow
		BucketName:        "public-assets",
		PrivateBucketName: "private-docs",
		Endpoint:          "https://acc-123.r2.cloudflarestorage.com",
		PublicURL:         "https://r2-tomugo.zenx.my.id",
	})
	spy := &spyStorageService{StorageService: baseStorage}
	repo := newMockMediaRepo()

	now := time.Date(2026, 11, 28, 10, 0, 0, 0, time.UTC)
	svc := service.NewMediaServiceWithClock(repo, spy, func() time.Time { return now })
	uploaderID := uuid.New()

	// 1. Tolak Content-Type tidak diizinkan
	if _, err := svc.PresignUpload(context.Background(), uploaderID, request.PresignUploadRequest{
		AssetType:   "product",
		ContentType: "application/x-msdownload",
		SizeBytes:   1024,
	}); err == nil {
		t.Fatalf("expected error for invalid MIME type")
	}

	// 2. Tolak avatar > 2MB
	if _, err := svc.PresignUpload(context.Background(), uploaderID, request.PresignUploadRequest{
		AssetType:   "avatar",
		ContentType: "image/webp",
		SizeBytes:   3 * 1024 * 1024,
	}); err == nil {
		t.Fatalf("expected error for avatar > 2MB")
	}

	// 3. Sukses presign produk WebP 3MB -> TTL 600s, object_key relatif (bukan URL r2.dev)
	resProd, err := svc.PresignUpload(context.Background(), uploaderID, request.PresignUploadRequest{
		AssetType:   "product",
		ContentType: "image/webp",
		SizeBytes:   3 * 1024 * 1024,
	})
	if err != nil {
		t.Fatalf("PresignUpload product failed: %v", err)
	}
	if resProd.ExpiresIn != 600 || !strings.HasPrefix(resProd.ObjectKey, "products/2026/") || strings.Contains(resProd.ObjectKey, "https://") {
		t.Fatalf("unexpected object_key or TTL: %+v", resProd)
	}
	if !strings.HasPrefix(resProd.PublicURL, "https://r2-tomugo.zenx.my.id/products/2026/") {
		t.Fatalf("expected CDN PublicURL prefix, got %s", resProd.PublicURL)
	}

	// 4. NormalizeObjectKey memastikan DB hanya menyimpan path relatif walau input berupa URL penuh
	normalized := entity.NormalizeObjectKey(resProd.PublicURL, "https://r2-tomugo.zenx.my.id")
	if normalized != resProd.ObjectKey {
		t.Fatalf("expected normalized relative key %s, got %s", resProd.ObjectKey, normalized)
	}

	// 5. Private doc masuk ke private bucket & presigned GET 5 menit + isolasi akses peran
	resPriv, err := svc.PresignUpload(context.Background(), uploaderID, request.PresignUploadRequest{
		AssetType:   "private_doc",
		ContentType: "application/pdf",
		SizeBytes:   512 * 1024,
	})
	if err != nil {
		t.Fatalf("PresignUpload private_doc failed: %v", err)
	}
	if resPriv.Bucket != "private-docs" || resPriv.PublicURL != "" {
		t.Fatalf("expected private-docs bucket and empty public_url, got %+v", resPriv)
	}

	// Pembeli lain ditolak mengakses private doc
	if _, err := svc.PresignDownload(context.Background(), uuid.New(), entity.RoleBuyer, resPriv.ObjectKey); err == nil {
		t.Fatalf("expected forbidden for unauthorized buyer accessing private doc")
	}

	// Owner diizinkan & menerima TTL 300s (5 menit)
	dlRes, err := svc.PresignDownload(context.Background(), uuid.New(), entity.RoleOwner, resPriv.ObjectKey)
	if err != nil || dlRes.ExpiresIn != 300 || !strings.Contains(dlRes.PresignedURL, "X-Amz-Expires=300") {
		t.Fatalf("expected valid 5m presigned download for owner, got %+v err=%v", dlRes, err)
	}

	// 6. Attach produk -> status menjadi ATTACHED (aman dari cleanup); private doc dibiarkan PENDING lalu majukan jam >24 jam
	if _, err := svc.AttachUpload(context.Background(), resProd.PublicURL); err != nil {
		t.Fatalf("AttachUpload failed: %v", err)
	}
	now = now.Add(25 * time.Hour)
	cleanupRes, err := svc.CleanupOrphans(context.Background(), 24*time.Hour)
	if err != nil {
		t.Fatalf("CleanupOrphans failed: %v", err)
	}
	if cleanupRes.DeletedCount != 1 || len(spy.deletedCalls) != 1 || !strings.Contains(spy.deletedCalls[0], resPriv.ObjectKey) {
		t.Fatalf("expected exactly 1 stale PENDING private doc deleted, got res=%+v calls=%v", cleanupRes, spy.deletedCalls)
	}
}

func TestMediaHandler_HTTPEndpointsAndRBAC(t *testing.T) {
	gin.SetMode(gin.TestMode)
	baseStorage := storage.NewR2Storage(&config.R2Config{
		AccountID:         "acc-123",
		AccessKeyID:       "test-key",    // gitleaks:allow
		SecretAccessKey:   "test-secret", // gitleaks:allow
		BucketName:        "public-assets",
		PrivateBucketName: "private-docs",
		Endpoint:          "https://acc-123.r2.cloudflarestorage.com",
		PublicURL:         "https://r2-tomugo.zenx.my.id",
	})
	svc := service.NewMediaService(newMockMediaRepo(), baseStorage)
	handler := v1.NewMediaHandler(svc)
	authMW := middleware.NewAuthMiddleware(nil)

	setupRouter := func(role entity.UserRole) *gin.Engine {
		r := gin.New()
		grp := r.Group("/api/v1/media")
		grp.Use(func(c *gin.Context) {
			c.Set(middleware.ContextKeyUserID, uuid.New())
			c.Set(middleware.ContextKeyUserRole, role)
			c.Next()
		})
		grp.POST("/presign-upload", handler.PresignUpload)
		grp.POST("/cleanup-orphans", authMW.RequireRoles(entity.RoleOwner), handler.CleanupOrphans)
		return r
	}

	// Valid presign-upload returns HTTP 201 Created
	body := bytes.NewBufferString(`{"asset_type":"product","content_type":"image/webp","size_bytes":204800}`)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/media/presign-upload", body)
	req.Header.Set("Content-Type", "application/json")
	rec := httptest.NewRecorder()
	setupRouter(entity.RoleCashier).ServeHTTP(rec, req)
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected HTTP 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var env map[string]any
	_ = json.Unmarshal(rec.Body.Bytes(), &env)

	// CleanupOrphans ditolak untuk Cashier (403 Forbidden), diizinkan untuk Owner (200 OK)
	reqCleanCashier := httptest.NewRequest(http.MethodPost, "/api/v1/media/cleanup-orphans", nil)
	recCleanCashier := httptest.NewRecorder()
	setupRouter(entity.RoleCashier).ServeHTTP(recCleanCashier, reqCleanCashier)
	if recCleanCashier.Code != http.StatusForbidden {
		t.Fatalf("expected HTTP 403 for Cashier on cleanup-orphans, got %d", recCleanCashier.Code)
	}

	reqCleanOwner := httptest.NewRequest(http.MethodPost, "/api/v1/media/cleanup-orphans", nil)
	recCleanOwner := httptest.NewRecorder()
	setupRouter(entity.RoleOwner).ServeHTTP(recCleanOwner, reqCleanOwner)
	if recCleanOwner.Code != http.StatusOK {
		t.Fatalf("expected HTTP 200 for Owner on cleanup-orphans, got %d", recCleanOwner.Code)
	}
}

type mockSimpleProductRepo struct {
	products map[uuid.UUID]*entity.Product
}

func (m *mockSimpleProductRepo) Create(ctx context.Context, product *entity.Product) error {
	if product.ID == uuid.Nil {
		product.ID = uuid.New()
	}
	cp := *product
	m.products[cp.ID] = &cp
	return nil
}

func (m *mockSimpleProductRepo) FindByID(ctx context.Context, id uuid.UUID) (*entity.Product, error) {
	p, ok := m.products[id]
	if !ok {
		return nil, nil
	}
	cp := *p
	return &cp, nil
}

func (m *mockSimpleProductRepo) FindAll(ctx context.Context, filter repository.ProductFilter) ([]entity.Product, int64, error) {
	return nil, 0, nil
}

func (m *mockSimpleProductRepo) Update(ctx context.Context, product *entity.Product) error {
	cp := *product
	m.products[cp.ID] = &cp
	return nil
}

func (m *mockSimpleProductRepo) Delete(ctx context.Context, id uuid.UUID) error {
	return nil
}

func TestMediaWorker_PeriodicCleanupAndAutoAttachOnSave(t *testing.T) {
	mediaRepo := newMockMediaRepo()
	baseStorage := storage.NewR2Storage(&config.R2Config{
		AccountID:         "acc-123",
		AccessKeyID:       "test-key",    // gitleaks:allow
		SecretAccessKey:   "test-secret", // gitleaks:allow
		BucketName:        "public-assets",
		PrivateBucketName: "private-docs",
		Endpoint:          "https://acc-123.r2.cloudflarestorage.com",
		PublicURL:         "https://r2-tomugo.zenx.my.id",
	})
	spy := &spyStorageService{StorageService: baseStorage}

	var clockMu sync.RWMutex
	baseNow := time.Date(2026, 12, 1, 10, 0, 0, 0, time.UTC)
	mediaSvc := service.NewMediaServiceWithClock(mediaRepo, spy, func() time.Time {
		clockMu.RLock()
		defer clockMu.RUnlock()
		return baseNow
	})

	// 1. Produk mengunggah gambar via presign-upload -> CreateProduct harus otomatis menandai ATTACHED
	upAttached, err := mediaSvc.PresignUpload(context.Background(), uuid.New(), request.PresignUploadRequest{
		AssetType:   entity.MediaAssetProduct,
		ContentType: "image/webp",
		SizeBytes:   120000,
	})
	if err != nil {
		t.Fatalf("presign attached failed: %v", err)
	}

	prodRepo := &mockSimpleProductRepo{products: make(map[uuid.UUID]*entity.Product)}
	prodSvc := service.NewProductServiceWithMedia(prodRepo, nil, mediaRepo, baseStorage.PublicBaseURL())
	if _, err := prodSvc.CreateProduct(context.Background(), uuid.New(), request.CreateProductRequest{
		Name:      "Beras Premium",
		Category:  "Sembako",
		ImageURL:  upAttached.PublicURL,
		SellPrice: 70000,
		BuyPrice:  62000,
		Stock:     10,
		Unit:      "karung",
	}); err != nil {
		t.Fatalf("CreateProduct auto-attach failed: %v", err)
	}

	recAttached, _ := mediaRepo.FindByObjectKey(context.Background(), upAttached.ObjectKey)
	if recAttached == nil || recAttached.Status != entity.MediaStatusAttached {
		t.Fatalf("expected product image to be auto-attached, got %+v", recAttached)
	}

	// 2. Satu file yatim (>24 jam) tetap PENDING dan harus dibersihkan oleh StartOrphanCleanupWorker
	upOrphan, err := mediaSvc.PresignUpload(context.Background(), uuid.New(), request.PresignUploadRequest{
		AssetType:   entity.MediaAssetProduct,
		ContentType: "image/webp",
		SizeBytes:   90000,
	})
	if err != nil {
		t.Fatalf("presign orphan failed: %v", err)
	}

	// Majukan clock 26 jam secara thread-safe agar orphan stale
	clockMu.Lock()
	baseNow = baseNow.Add(26 * time.Hour)
	clockMu.Unlock()

	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	service.StartOrphanCleanupWorker(ctx, 10*time.Millisecond, mediaSvc, func() bool { return true })

	deadline := time.Now().Add(500 * time.Millisecond)
	for time.Now().Before(deadline) {
		recOrphan, _ := mediaRepo.FindByObjectKey(context.Background(), upOrphan.ObjectKey)
		if recOrphan != nil && recOrphan.Status == entity.MediaStatusDeleted {
			break
		}
		time.Sleep(10 * time.Millisecond)
	}
	cancel()

	recOrphan, _ := mediaRepo.FindByObjectKey(context.Background(), upOrphan.ObjectKey)
	if recOrphan == nil || recOrphan.Status != entity.MediaStatusDeleted {
		t.Fatalf("expected worker to mark stale orphan DELETED, got %+v", recOrphan)
	}
	recStillAttached, _ := mediaRepo.FindByObjectKey(context.Background(), upAttached.ObjectKey)
	if recStillAttached == nil || recStillAttached.Status != entity.MediaStatusAttached {
		t.Fatalf("expected attached media to survive cleanup worker, got %+v", recStillAttached)
	}
}
