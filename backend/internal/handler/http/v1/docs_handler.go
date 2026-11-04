// Handler serving dokumentasi API Scalar via CDN dan OpenAPI 3.1 spec menggunakan Gin
package v1

import (
	"net/http"
	"os"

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
    <title>Tomugo API Documentation</title>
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

// ServeOpenAPISpec melayani berkas openapi.yaml.
func (h *DocsHandler) ServeOpenAPISpec(c *gin.Context) {
	paths := []string{"docs/openapi.yaml", "backend/docs/openapi.yaml"}
	for _, p := range paths {
		if _, err := os.Stat(p); err == nil {
			c.File(p)
			return
		}
	}
	c.JSON(http.StatusNotFound, gin.H{"error": "spesifikasi OpenAPI belum tersedia"})
}
