// Middleware pembatas laju request (rate limiter) menggunakan Gin HandlerFunc
package middleware

import (
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/pkg/response"
)

type clientVisitor struct {
	lastSeen time.Time
	count    int
}

// RateLimiter membatasi jumlah request per alamat IP per menit.
func RateLimiter(requestsPerMinute int) gin.HandlerFunc {
	var visitors sync.Map

	// Cleanup goroutine setiap 5 menit
	go func() {
		for {
			time.Sleep(5 * time.Minute)
			now := time.Now()
			visitors.Range(func(key, value any) bool {
				v := value.(*clientVisitor)
				if now.Sub(v.lastSeen) > time.Minute {
					visitors.Delete(key)
				}
				return true
			})
		}
	}()

	return func(c *gin.Context) {
		ip := c.ClientIP()
		now := time.Now()

		val, loaded := visitors.LoadOrStore(ip, &clientVisitor{
			lastSeen: now,
			count:    1,
		})

		if loaded {
			visitor := val.(*clientVisitor)
			if now.Sub(visitor.lastSeen) > time.Minute {
				visitor.count = 1
				visitor.lastSeen = now
			} else {
				visitor.count++
				if visitor.count > requestsPerMinute {
					response.TooManyRequests(c, "terlalu banyak permintaan, silakan coba beberapa saat lagi")
					c.Abort()
					return
				}
			}
		}

		c.Next()
	}
}
