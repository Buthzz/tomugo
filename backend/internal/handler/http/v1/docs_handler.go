// Handler serving dokumentasi API Scalar via CDN dan OpenAPI 3.1 spec menggunakan Gin
package v1

import (
	"html"
	"net/http"
	"os"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
)

func supportEmail() string {
	if val := strings.TrimSpace(os.Getenv("SUPPORT_EMAIL")); val != "" {
		return val
	}
	return "support@tomugo.com"
}

// DocsHandler melayani spesifikasi OpenAPI dan tampilan Scalar API Reference.
type DocsHandler struct{}

// NewDocsHandler membuat instance DocsHandler baru.
func NewDocsHandler() *DocsHandler {
	return &DocsHandler{}
}

func renderPublicHTML(c *gin.Context, title, subtitle, bodyHTML string) {
	html := `<!doctype html>
<html lang="id">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>` + title + ` - TOMUGO</title>
    <style>
      body { font-family: system-ui, -apple-system, sans-serif; line-height: 1.6; max-width: 760px; margin: 40px auto; padding: 0 20px; color: #0f172a; background: #f8fafc; }
      .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 14px; padding: 28px; }
      h1 { color: #019fde; margin: 0 0 6px; font-size: 24px; }
      .sub { color: #64748b; margin: 0 0 20px; font-size: 14px; }
      h2 { font-size: 16px; margin-top: 20px; }
      a { color: #0077a8; }
    </style>
  </head>
  <body>
    <div class="card">
      <h1>` + title + `</h1>
      <p class="sub">` + subtitle + `</p>
      ` + bodyHTML + `
      <hr style="border:none;border-top:1px solid #e2e8f0;margin:24px 0" />
      <p style="font-size:13px;color:#64748b;">
        <a href="/">Beranda TOMUGO</a> ·
        <a href="/privacy">Kebijakan Privasi</a> ·
        <a href="/terms">Ketentuan Layanan</a> ·
        <a href="/docs">Dokumentasi API</a>
      </p>
    </div>
  </body>
</html>`
	c.Header("Content-Type", "text/html; charset=utf-8")
	c.String(http.StatusOK, html)
}

// ServeHome melayani halaman beranda resmi aplikasi TOMUGO untuk OAuth Branding & verifikasi publik.
func (h *DocsHandler) ServeHome(c *gin.Context) {
	renderPublicHTML(
		c,
		"TOMUGO (Toko Muttoyah Go)",
		"Aplikasi Kasir POS, Inventaris Stok, dan Belanja Online UMKM Toko Muttoyah",
		`<p>TOMUGO membantu pengelolaan inventaris toko, transaksi kasir POS dengan nota digital/thermal, pemesanan online warga desa &amp; ekspedisi, serta laporan penjualan real-time.</p>
		<h2>Layanan Resmi</h2>
		<ul>
			<li>API Server Produksi: <code>https://api-tomugo.zenx.my.id</code></li>
			<li>Dokumentasi Interaktif API: <a href="/docs">/docs</a></li>
			<li>Kontak Dukungan: <a href="mailto:`+html.EscapeString(supportEmail())+`">`+html.EscapeString(supportEmail())+`</a></li>
		</ul>`,
	)
}

// ServePrivacy melayani halaman Kebijakan Privasi resmi TOMUGO untuk Google OAuth Consent Screen.
func (h *DocsHandler) ServePrivacy(c *gin.Context) {
	renderPublicHTML(
		c,
		"Kebijakan Privasi TOMUGO",
		"Perlindungan Data Pengguna Aplikasi TOMUGO (Toko Muttoyah Go)",
		`<p>TOMUGO hanya meminta akses informasi dasar akun Google (<strong>nama</strong>, <strong>alamat email</strong>, dan <strong>foto profil</strong>) untuk autentikasi akun menggunakan Google Sign-In.</p>
		<h2>Penggunaan Data</h2>
		<ul>
			<li>Identifikasi peran pengguna (Pemilik Toko, Kasir, Pembeli).</li>
			<li>Pemrosesan pesanan belanja, alamat pengiriman, serta notifikasi pembayaran.</li>
			<li>TOMUGO tidak menjual atau membagikan data pribadi pengguna kepada pihak ketiga di luar mitra pembayaran (Duitku) dan pengiriman (Biteship) yang diperlukan saat transaksi.</li>
		</ul>
		<h2>Permintaan Hapus Data</h2>
		<p>Hubungi pengelola di <a href="mailto:`+html.EscapeString(supportEmail())+`">`+html.EscapeString(supportEmail())+`</a>.</p>`,
	)
}

// ServeTerms melayani halaman Ketentuan Layanan resmi TOMUGO.
func (h *DocsHandler) ServeTerms(c *gin.Context) {
	renderPublicHTML(
		c,
		"Ketentuan Layanan TOMUGO",
		"Syarat &amp; Ketentuan Penggunaan Aplikasi TOMUGO (Toko Muttoyah Go)",
		`<p>Dengan masuk dan menggunakan aplikasi TOMUGO, pengguna setuju menggunakan akun Google pribadi yang sah untuk aktivitas belanja online, kasir POS, atau pengelolaan toko sesuai hak akses peran masing-masing.</p>
		<p>Harga produk, ketersediaan stok, ongkos kirim, serta status pembayaran mengacu pada data aktual sistem Toko Muttoyah.</p>`,
	)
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
