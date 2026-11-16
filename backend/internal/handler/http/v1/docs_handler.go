// Handler serving dokumentasi API Scalar via CDN dan OpenAPI 3.1 spec menggunakan Gin
package v1

import (
	"net/http"
	"os"
	"time"

	"github.com/gin-gonic/gin"
)

// DocsHandler melayani spesifikasi OpenAPI dan tampilan Scalar API Reference.
type DocsHandler struct{}

// NewDocsHandler membuat instance DocsHandler baru.
func NewDocsHandler() *DocsHandler {
	return &DocsHandler{}
}

// ServeDocs melayani halaman HTML dokumentasi interaktif Scalar.
func (h *DocsHandler) ServeDocs(c *gin.Context) {
	scalarHTML := `<!doctype html>
<html>
  <head>
    <title>TOMUGO (Toko Muttoyah Go) - Scalar API Reference</title>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <style>body { margin: 0; }</style>
  </head>
  <body>
    <script id="api-reference" data-url="/api/v1/openapi.yaml"></script>
    <script src="https://cdn.jsdelivr.net/npm/@scalar/api-reference"></script>
  </body>
</html>`
	c.Header("Content-Type", "text/html; charset=utf-8")
	c.String(http.StatusOK, scalarHTML)
}

// ServeOpenAPISpec melayani berkas openapi.yaml dengan prioritas berkas termutakhir (latest openapi).
func (h *DocsHandler) ServeOpenAPISpec(c *gin.Context) {
	candidatePaths := []string{
		"docs/api/openapi.yaml",
		"docs/openapi.yaml",
		"backend/docs/openapi.yaml",
		"../docs/api/openapi.yaml",
		"../docs/openapi.yaml",
		"../backend/docs/openapi.yaml",
	}

	var latestPath string
	var latestModTime time.Time

	for _, p := range candidatePaths {
		if fi, err := os.Stat(p); err == nil && !fi.IsDir() {
			if latestPath == "" || fi.ModTime().After(latestModTime) {
				latestPath = p
				latestModTime = fi.ModTime()
			}
		}
	}

	if latestPath != "" {
		c.Header("Content-Type", "application/yaml; charset=utf-8")
		c.File(latestPath)
		return
	}

	c.JSON(http.StatusNotFound, gin.H{"error": "spesifikasi OpenAPI belum tersedia"})
}
