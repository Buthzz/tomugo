// Unit test otorisasi peran (RBAC) dan middleware autentikasi (TMG-19 / PPL-02, PPL-03)
package unit

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/handler/http/middleware"
)

func init() {
	gin.SetMode(gin.TestMode)
}

// TestRequireRoles_OwnerAllowed memvalidasi bahwa peran Pemilik/Owner diizinkan mengakses rute terproteksi Pemilik
func TestRequireRoles_OwnerAllowed(t *testing.T) {
	testRoles := []entity.UserRole{entity.RolePemilik, entity.RoleOwner}
	for _, role := range testRoles {
		t.Run("Allowed_"+string(role), func(t *testing.T) {
			r := gin.New()
			authMiddleware := middleware.NewAuthMiddleware(nil)

			r.GET("/owner-route", func(c *gin.Context) {
				c.Set(middleware.ContextKeyUserRole, role)
				c.Next()
			}, authMiddleware.RequireRoles(entity.RolePemilik), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"status": "sukses"})
			})

			req, _ := http.NewRequest(http.MethodGet, "/owner-route", nil)
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusOK {
				t.Errorf("Pemilik seharusnya diizinkan (HTTP 200), didapat status code: %d", w.Code)
			}
		})
	}
}

// TestRequireRoles_ForbiddenForKasirAndBuyer memvalidasi penolakan akses rute Pemilik untuk Kasir dan Pembeli (HTTP 403)
func TestRequireRoles_ForbiddenForKasirAndBuyer(t *testing.T) {
	testRoles := []entity.UserRole{entity.RoleKasir, entity.RolePembeli, entity.RoleBuyer}

	for _, role := range testRoles {
		t.Run("Role_"+string(role), func(t *testing.T) {
			r := gin.New()
			authMiddleware := middleware.NewAuthMiddleware(nil)

			r.POST("/manage-product", func(c *gin.Context) {
				c.Set(middleware.ContextKeyUserRole, role)
				c.Next()
			}, authMiddleware.RequireRoles(entity.RolePemilik), func(c *gin.Context) {
				c.JSON(http.StatusCreated, gin.H{"status": "produk dibuat"})
			})

			req, _ := http.NewRequest(http.MethodPost, "/manage-product", nil)
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusForbidden {
				t.Errorf("Peran '%s' seharusnya ditolak dengan HTTP 403 Forbidden, tetapi didapat: %d", role, w.Code)
			}
		})
	}
}

// TestRequireRoles_MissingRoleInContext memvalidasi penolakan jika context request tidak memuat peran pengguna
func TestRequireRoles_MissingRoleInContext(t *testing.T) {
	r := gin.New()
	authMiddleware := middleware.NewAuthMiddleware(nil)

	r.GET("/protected", authMiddleware.RequireRoles(entity.RoleOwner), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	req, _ := http.NewRequest(http.MethodGet, "/protected", nil)
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusForbidden {
		t.Errorf("Request tanpa konteks peran harus ditolak (HTTP 403), didapat: %d", w.Code)
	}
}

// TestRequireAuth_MissingHeader memvalidasi penolakan jika header Authorization tidak disertakan (HTTP 401)
func TestRequireAuth_MissingHeader(t *testing.T) {
	r := gin.New()
	authMiddleware := middleware.NewAuthMiddleware(nil)

	r.GET("/api/v1/profile", authMiddleware.RequireAuth(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	req, _ := http.NewRequest(http.MethodGet, "/api/v1/profile", nil)
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusUnauthorized {
		t.Errorf("Request tanpa header Authorization harus ditolak (HTTP 401), didapat: %d", w.Code)
	}
}

// TestRequireAuth_InvalidBearerFormat memvalidasi penolakan jika token tidak menggunakan skema Bearer
func TestRequireAuth_InvalidBearerFormat(t *testing.T) {
	invalidHeaders := []string{
		"Basic dXNlcjpwYXNz",
		"Token xyz123",
		"BearerOnlyWithoutToken",
		"JustTokenString",
	}

	for _, headerVal := range invalidHeaders {
		t.Run("Format_"+headerVal, func(t *testing.T) {
			r := gin.New()
			authMiddleware := middleware.NewAuthMiddleware(nil)

			r.GET("/api/v1/profile", authMiddleware.RequireAuth(), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"status": "ok"})
			})

			req, _ := http.NewRequest(http.MethodGet, "/api/v1/profile", nil)
			req.Header.Set("Authorization", headerVal)
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			if w.Code != http.StatusUnauthorized {
				t.Errorf("Header '%s' seharusnya ditolak dengan HTTP 401, didapat: %d", headerVal, w.Code)
			}
		})
	}
}

// TestGetUserIDFromContext memvalidasi pembacaan UUID user dari context Gin
func TestGetUserIDFromContext(t *testing.T) {
	c, _ := gin.CreateTestContext(httptest.NewRecorder())
	expectedID := uuid.New()

	c.Set(middleware.ContextKeyUserID, expectedID)

	extractedID, err := middleware.GetUserIDFromContext(c)
	if err != nil {
		t.Fatalf("GetUserIDFromContext gagal membaca UUID: %v", err)
	}
	if extractedID != expectedID {
		t.Errorf("UUID tidak sesuai: expected %v, got %v", expectedID, extractedID)
	}
}
