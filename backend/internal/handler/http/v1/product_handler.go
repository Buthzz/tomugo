// Handler endpoint manajemen produk dan katalog online
package v1

import (
	"bytes"
	"errors"
	"fmt"
	"io"
	"net/http"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/domain/repository"
	"tomugo/backend/internal/domain/usecase"
	"tomugo/backend/internal/dto/request"
	dtoResponse "tomugo/backend/internal/dto/response"
	"tomugo/backend/internal/handler/http/middleware"
	"tomugo/backend/internal/infrastructure/storage"
	appErrors "tomugo/backend/internal/pkg/errors"
	"tomugo/backend/internal/pkg/imageutil"
	"tomugo/backend/internal/pkg/response"
)

// ProductHandler menangani request HTTP terkait produk dan katalog.
type ProductHandler struct {
	productUsecase usecase.ProductUsecase
	storageService storage.StorageService
}

// NewProductHandler membuat instance ProductHandler baru.
func NewProductHandler(productUsecase usecase.ProductUsecase, storageService ...storage.StorageService) *ProductHandler {
	var st storage.StorageService
	if len(storageService) > 0 {
		st = storageService[0]
	}
	return &ProductHandler{
		productUsecase: productUsecase,
		storageService: st,
	}
}

// SetStorageService menyetel adapter object storage (Cloudflare R2).
func (h *ProductHandler) SetStorageService(st storage.StorageService) {
	h.storageService = st
}

var unsafeImageNameRegex = regexp.MustCompile(`[^a-z0-9-]+`)

func sanitizeProductImageBaseName(filename, ext string) string {
	baseName := strings.TrimSuffix(filepath.Base(filename), ext)
	clean := strings.ToLower(strings.TrimSpace(baseName))
	clean = unsafeImageNameRegex.ReplaceAllString(clean, "-")
	clean = strings.Trim(clean, "-")
	if len(clean) > 64 {
		clean = strings.TrimRight(clean[:64], "-")
	}
	if clean == "" {
		return "product"
	}
	return clean
}

func detectImageContentTypeAndExt(data []byte, fallbackExt string) (contentType string, ext string) {
	if len(data) >= 12 && string(data[:4]) == "RIFF" && string(data[8:12]) == "WEBP" {
		return "image/webp", ".webp"
	}
	if len(data) >= 8 && data[0] == 0x89 && data[1] == 0x50 && data[2] == 0x4E && data[3] == 0x47 {
		return "image/png", ".png"
	}
	if len(data) >= 3 && data[0] == 0xFF && data[1] == 0xD8 && data[2] == 0xFF {
		return "image/jpeg", ".jpg"
	}
	switch strings.ToLower(fallbackExt) {
	case ".png":
		return "image/png", ".png"
	case ".jpg", ".jpeg":
		return "image/jpeg", ".jpg"
	default:
		return "image/webp", ".webp"
	}
}

// UploadImage menangani POST /api/v1/products/upload-image (Khusus Owner - TMG-23 / TMG-45).
// Mengunggah berkas gambar produk, validasi ukuran & ekstensi, dan menyimpan ke Cloudflare R2 bucket.
func (h *ProductHandler) UploadImage(c *gin.Context) {
	file, header, err := c.Request.FormFile("image")
	if err != nil {
		response.BadRequest(c, "berkas foto produk (field 'image') wajib disertakan", nil)
		return
	}
	defer file.Close()

	if header.Size > 5*1024*1024 {
		response.BadRequest(c, "ukuran berkas melebihi batas maksimal 5 MB", nil)
		return
	}

	ext := strings.ToLower(filepath.Ext(header.Filename))
	if ext != ".webp" && ext != ".png" && ext != ".jpg" && ext != ".jpeg" {
		response.BadRequest(c, "format gambar hanya mendukung .webp, .png, .jpg, .jpeg", nil)
		return
	}

	cleanName := sanitizeProductImageBaseName(header.Filename, ext)

	if h.storageService == nil {
		response.InternalServerError(c, "layanan penyimpanan Cloudflare R2 belum aktif")
		return
	}

	fileBytes, err := io.ReadAll(file)
	if err != nil || len(fileBytes) == 0 {
		response.BadRequest(c, "gagal membaca berkas gambar produk", nil)
		return
	}
	if len(fileBytes) > 5*1024*1024 {
		response.BadRequest(c, "ukuran berkas melebihi batas maksimal 5 MB", nil)
		return
	}

	webpBytes, err := imageutil.ConvertToWebP(fileBytes)
	if err != nil {
		webpBytes = fileBytes
	}

	contentType, finalExt := detectImageContentTypeAndExt(webpBytes, ext)
	key := fmt.Sprintf("products/%s-%s%s", cleanName, uuid.New().String()[:8], finalExt)

	imageURL, err := h.storageService.Upload(c.Request.Context(), key, bytes.NewReader(webpBytes), contentType)
	if err != nil {
		response.InternalServerError(c, "gagal mengunggah foto ke Cloudflare R2")
		return
	}

	response.Success(c, http.StatusCreated, "foto produk berhasil diunggah ke Cloudflare R2", gin.H{
		"image_url": imageURL,
		"key":       key,
	})
}

// ListCatalog menangani GET /api/v1/catalog (Akses Publik / Tanpa Autentikasi - TMG-45 / TMG-45).
// Menampilkan katalog barang toko kelontong tanpa data rahasia harga beli (buy_price).
func (h *ProductHandler) ListCatalog(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "10"))
	search := c.Query("search")
	category := c.Query("category")

	var inStockOnly *bool
	if inStockStr := c.Query("in_stock_only"); inStockStr != "" {
		val := inStockStr == "true" || inStockStr == "1"
		inStockOnly = &val
	}

	filter := repository.ProductFilter{
		Search:      search,
		Category:    category,
		InStockOnly: inStockOnly,
		Page:        page,
		Limit:       limit,
	}

	result, err := h.productUsecase.ListCatalog(c.Request.Context(), filter)
	if err != nil {
		response.InternalServerError(c, "gagal mengambil katalog produk")
		return
	}

	response.OK(c, "berhasil mengambil katalog produk", result)
}

// GetCatalogProduct menangani GET /api/v1/catalog/:id (Akses Publik / Tanpa Autentikasi - TMG-45 / TMG-45).
// Menampilkan detail produk katalog tanpa data rahasia harga beli (buy_price).
func (h *ProductHandler) GetCatalogProduct(c *gin.Context) {
	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id produk tidak valid", nil)
		return
	}

	prod, err := h.productUsecase.GetCatalogProductByID(c.Request.Context(), id)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengambil detail produk katalog")
		return
	}

	response.OK(c, "berhasil mengambil detail produk katalog", prod)
}

// ListProducts menangani GET /api/v1/products (Manajemen internal produk).
func (h *ProductHandler) ListProducts(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "10"))
	search := c.Query("search")
	category := c.Query("category")

	var isActive *bool
	activeStr := strings.ToLower(strings.TrimSpace(c.Query("is_active")))
	switch activeStr {
	case "":
		// Default hanya tampilkan produk aktif agar produk yang dinonaktifkan (soft-delete) tidak muncul lagi.
		val := true
		isActive = &val
	case "all":
		isActive = nil
	default:
		val := activeStr == "true" || activeStr == "1"
		isActive = &val
	}

	var inStockOnly *bool
	if inStockStr := c.Query("in_stock_only"); inStockStr != "" {
		val := inStockStr == "true" || inStockStr == "1"
		inStockOnly = &val
	}

	var lowStockOnly *bool
	if lowStockStr := c.Query("low_stock_only"); lowStockStr != "" {
		val := lowStockStr == "true" || lowStockStr == "1"
		lowStockOnly = &val
	}

	filter := repository.ProductFilter{
		Search:       search,
		Category:     category,
		InStockOnly:  inStockOnly,
		LowStockOnly: lowStockOnly,
		IsActive:     isActive,
		Page:         page,
		Limit:        limit,
	}

	result, err := h.productUsecase.ListProducts(c.Request.Context(), filter)
	if err != nil {
		response.InternalServerError(c, "gagal mengambil daftar produk")
		return
	}

	// Hanya Owner yang berhak melihat harga modal/beli (buy_price) (TMG-87)
	role, roleErr := middleware.GetUserRoleFromContext(c)
	if roleErr != nil || role != entity.RoleOwner {
		if items, ok := result.Items.([]dtoResponse.ProductResponse); ok {
			redacted := make([]dtoResponse.ProductResponse, len(items))
			copy(redacted, items)
			for i := range redacted {
				redacted[i].RedactSensitiveCost()
			}
			result.Items = redacted
		}
	}

	response.OK(c, "berhasil mengambil daftar produk", result)
}

// GetLowStockAlerts menangani GET /api/v1/products/low-stock (Khusus Owner - TMG-37 / TMG-36, TMG-37).
// Mengembalikan ringkasan produk yang stoknya menipis (stock <= min_stock) untuk peringatan dashboard Owner.
func (h *ProductHandler) GetLowStockAlerts(c *gin.Context) {
	summary, err := h.productUsecase.GetLowStockAlerts(c.Request.Context())
	if err != nil {
		response.InternalServerError(c, "gagal mengambil daftar peringatan stok menipis")
		return
	}

	response.OK(c, "berhasil mengambil daftar peringatan stok menipis", summary)
}

// GetProduct menangani GET /api/v1/products/:id (Manajemen internal produk).
func (h *ProductHandler) GetProduct(c *gin.Context) {
	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id produk tidak valid", nil)
		return
	}

	prod, err := h.productUsecase.GetProductByID(c.Request.Context(), id)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal mengambil detail produk")
		return
	}

	// Hanya Owner yang berhak melihat harga modal/beli (buy_price) (TMG-87)
	role, roleErr := middleware.GetUserRoleFromContext(c)
	if roleErr != nil || role != entity.RoleOwner {
		copyProd := *prod
		copyProd.RedactSensitiveCost()
		prod = &copyProd
	}

	response.OK(c, "berhasil mengambil detail produk", prod)
}

// CreateProduct menangani POST /api/v1/products (Khusus Owner).
func (h *ProductHandler) CreateProduct(c *gin.Context) {
	userID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		response.Unauthorized(c, "sesi tidak sah")
		return
	}

	var req request.CreateProductRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload produk tidak valid", err.Error())
		return
	}

	prod, err := h.productUsecase.CreateProduct(c.Request.Context(), userID, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal membuat produk baru")
		return
	}

	response.Created(c, "produk berhasil ditambahkan", prod)
}

// UpdateProduct menangani PUT /api/v1/products/:id (Khusus Owner).
func (h *ProductHandler) UpdateProduct(c *gin.Context) {
	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id produk tidak valid", nil)
		return
	}

	var req request.UpdateProductRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, "payload pembaruan produk tidak valid", err.Error())
		return
	}

	prod, err := h.productUsecase.UpdateProduct(c.Request.Context(), id, req)
	if err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal memperbarui produk")
		return
	}

	response.OK(c, "produk berhasil diperbarui", prod)
}

// DeleteProduct menangani DELETE /api/v1/products/:id (Khusus Owner).
func (h *ProductHandler) DeleteProduct(c *gin.Context) {
	idStr := c.Param("id")
	id, err := uuid.Parse(idStr)
	if err != nil {
		response.BadRequest(c, "format id produk tidak valid", nil)
		return
	}

	if err := h.productUsecase.DeleteProduct(c.Request.Context(), id); err != nil {
		var appErr *appErrors.AppError
		if errors.As(err, &appErr) {
			response.Error(c, appErr.HTTPStatus, appErr.Message, gin.H{"code": appErr.Code})
			return
		}
		response.InternalServerError(c, "gagal menghapus produk")
		return
	}

	response.OK(c, "produk berhasil dihapus", nil)
}
