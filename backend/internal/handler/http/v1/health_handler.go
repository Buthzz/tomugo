// Handler health check
package v1

import (
	"os"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/infrastructure/database"
	"tomugo/backend/internal/pkg/response"
)

const defaultServiceVersion = "1.2.2"

// HealthHandler menangani pengecekan status server dan database.
type HealthHandler struct {
	db *database.PostgresDB
}

// NewHealthHandler membuat instance HealthHandler baru.
func NewHealthHandler(db *database.PostgresDB) *HealthHandler {
	return &HealthHandler{db: db}
}

func resolveServiceVersion() string {
	if v := strings.TrimSpace(os.Getenv("APP_VERSION")); v != "" {
		return v
	}
	return defaultServiceVersion
}

// Check menangani GET /health dan GET /healthz.
func (h *HealthHandler) Check(c *gin.Context) {
	dbStatus := "connected"
	if h.db == nil || h.db.Ping(c.Request.Context()) != nil {
		dbStatus = "disconnected"
	}

	response.OK(c, "server aktif dan sehat", gin.H{
		"status":    "ok",
		"service":   "tomugo-backend",
		"version":   resolveServiceVersion(),
		"database":  dbStatus,
		"timestamp": time.Now().Format(time.RFC3339),
	})
}
