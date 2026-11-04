// Handler upgrade koneksi websocket
package websocket

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// Handler menangani endpoint koneksi websocket.
type Handler struct {
	hub *Hub
}

// NewHandler membuat instance handler websocket baru.
func NewHandler(hub *Hub) *Handler {
	return &Handler{hub: hub}
}

// HandleWS endpoint handler websocket.
func (h *Handler) HandleWS(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"status": "websocket ready"})
}
