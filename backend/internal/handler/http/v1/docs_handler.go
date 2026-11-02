package v1

import (
	"net/http"
	"os"
	"path/filepath"
)

// DocsHandler serves the Scalar API reference UI (CDN).
// GET /docs        → scalar.html
// GET /docs/openapi.yaml → OpenAPI 3.1 spec
func DocsHandler(docsDir string) http.Handler {
	return http.StripPrefix("/docs", http.FileServer(http.Dir(docsDir)))
}
