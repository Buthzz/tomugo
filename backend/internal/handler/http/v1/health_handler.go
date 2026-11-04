// Handler health check
package v1

import (
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/infrastructure/database"
	"tomugo/backend/internal/pkg/response"
)

// HealthHandler menangani pengecekan status server dan database.
type HealthHandler struct {
	db *database.PostgresDB
}

// NewHealthHandler membuat instance HealthHandler baru.
func NewHealthHandler(db *database.PostgresDB) *HealthHandler {
	return &HealthHandler{db: db}
}

// Check menangani GET /health.
func (h *HealthHandler) Check(c *gin.Context) {
	dbStatus := "connected"
	if err := h.db.Ping(c.Request.Context()); err != nil {
		dbStatus = "disconnected"
	}

	response.OK(c, "server aktif dan sehat", gin.H{
		"status":    "ok",
		"service":   "tomugo-backend",
		"database":  dbStatus,
		"timestamp": time.Now().Format(time.RFC3339),
	})
}
