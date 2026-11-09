// Middleware penanganan recovery dari panic menggunakan Gin HandlerFunc
package middleware

import (
	"fmt"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/pkg/logger"
	"tomugo/backend/internal/pkg/response"
)

// RecoveryMiddleware menangkap panic dan mengembalikan respons HTTP 500 JSON.
func RecoveryMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		defer func() {
			if r := recover(); r != nil {
				errStr := fmt.Sprintf("%v", r)
				logger.Error("panic tertangkap di handler", "error", errStr)
				response.InternalServerError(c, "terjadi kesalahan internal pada server")
				c.Abort()
			}
		}()
		c.Next()
	}
}
