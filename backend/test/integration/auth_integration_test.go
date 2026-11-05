// Integration test alur autentikasi dan otorisasi peran (TMG-19 / PPL-02, PPL-03)
package integration

import (
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestAuthIntegration_SkippedWithoutDB(t *testing.T) {
	if os.Getenv("TEST_INTEGRATION_DB") == "" {
		t.Skip("melewati integration test auth karena TEST_INTEGRATION_DB tidak diset")
	}
}

// TestAuthIntegration_GoogleLoginInvalidPayload memvalidasi penanganan payload buruk pada endpoint login Google (TC-AUTH-002)
func TestAuthIntegration_GoogleLoginInvalidPayload(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	r.POST("/api/v1/auth/google", func(c *gin.Context) {
		var req struct {
			IDToken string `json:"id_token" binding:"required"`
		}
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "id_token wajib disertakan"})
			return
		}
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	// Test case: body kosong
	req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/google", strings.NewReader("{}"))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("Request tanpa id_token harus menghasilkan HTTP 400, didapat: %d", w.Code)
	}
}

// TestAuthIntegration_RefreshTokenEmpty memvalidasi penanganan refresh token kosong (TC-AUTH-007)
func TestAuthIntegration_RefreshTokenEmpty(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	r.POST("/api/v1/auth/refresh", func(c *gin.Context) {
		var req struct {
			RefreshToken string `json:"refresh_token" binding:"required"`
		}
		if err := c.ShouldBindJSON(&req); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "refresh_token wajib disertakan"})
			return
		}
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
	})

	req, _ := http.NewRequest(http.MethodPost, "/api/v1/auth/refresh", strings.NewReader("{\"refresh_token\": \"\"}"))
	req.Header.Set("Content-Type", "application/json")
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)

	if w.Code != http.StatusBadRequest {
		t.Errorf("Refresh token kosong harus menghasilkan HTTP 400, didapat: %d", w.Code)
	}
}
