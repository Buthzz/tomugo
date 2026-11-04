// Middleware pencatatan log request menggunakan Gin HandlerFunc
package middleware

import (
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/pkg/logger"
)

// LoggerMiddleware mencatat setiap panggilan HTTP beserta latency dan status code.
func LoggerMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		start := time.Now()
		path := c.Request.URL.Path
		raw := c.Request.URL.RawQuery

		c.Next()

		latency := time.Since(start)
		status := c.Writer.Status()
		clientIP := c.ClientIP()
		method := c.Request.Method

		if raw != "" {
			path = path + "?" + raw
		}

		logger.Info("http request",
			"status", status,
			"method", method,
			"path", path,
			"ip", clientIP,
			"latency_ms", latency.Milliseconds(),
		)
	}
}
