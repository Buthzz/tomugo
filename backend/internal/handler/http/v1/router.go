// Pendaftaran semua route API v1 menggunakan Gin Engine
package v1

import (
	"github.com/gin-gonic/gin"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/handler/http/middleware"
)

// RouterConfig membungkus semua handler dan middleware yang diperlukan untuk routing.
type RouterConfig struct {
	AuthHandler        *AuthHandler
	UserHandler        *UserHandler
	StoreHandler       *StoreHandler
	ProductHandler     *ProductHandler
	StockHandler       *StockHandler
	TransactionHandler *TransactionHandler
	PaymentHandler     *PaymentHandler
	OrderHandler       *OrderHandler
	ShippingHandler    *ShippingHandler
	MediaHandler       *MediaHandler
	ReportHandler      *ReportHandler
	HealthHandler      *HealthHandler
	DocsHandler        *DocsHandler
	AuthMiddleware     *middleware.AuthMiddleware
}

// SetupRouter mendaftarkan seluruh rute endpoint API ke Gin Engine.
func SetupRouter(cfg RouterConfig) *gin.Engine {
	r := gin.New()

	// Global Middlewares
	r.Use(middleware.RecoveryMiddleware())
	r.Use(middleware.LoggerMiddleware())
	r.Use(middleware.CORSMiddleware())
	r.Use(middleware.RateLimiter(200)) // batas 200 request per menit per IP

	// Public Home, Legal Pages (OAuth Branding), Health Check & Scalar Docs
	r.GET("/", cfg.DocsHandler.ServeHome)
	r.GET("/privacy", cfg.DocsHandler.ServePrivacy)
	r.GET("/terms", cfg.DocsHandler.ServeTerms)
	r.GET("/health", cfg.HealthHandler.Check)
	r.GET("/healthz", cfg.HealthHandler.Check)
	r.GET("/docs", cfg.DocsHandler.ServeDocs)
	r.GET("/scalar", cfg.DocsHandler.ServeDocs)
	r.GET("/api/v1/openapi.yaml", cfg.DocsHandler.ServeOpenAPISpec)
	r.GET("/docs/openapi.yaml", cfg.DocsHandler.ServeOpenAPISpec)
	r.GET("/openapi.yaml", cfg.DocsHandler.ServeOpenAPISpec)

	// API v1 Group
	v1 := r.Group("/api/v1")
	{
		// Authentication Routes (Only Google OAuth)
		authGroup := v1.Group("/auth")
		{
			authGroup.POST("/google", cfg.AuthHandler.GoogleLogin)
			authGroup.POST("/refresh", cfg.AuthHandler.RefreshToken)
			authGroup.POST("/logout", cfg.AuthMiddleware.RequireAuth(), cfg.AuthHandler.Logout)
		}

		// User Profile & Owner Account Management Routes
		userGroup := v1.Group("/users")
		userGroup.Use(cfg.AuthMiddleware.RequireAuth())
		{
			userGroup.GET("/me", cfg.UserHandler.GetProfile)
			userGroup.PATCH("/me", cfg.UserHandler.UpdateProfile)
			userGroup.PUT("/me", cfg.UserHandler.UpdateProfile)
			userGroup.POST("/me/avatar", cfg.UserHandler.UploadAvatar)

			ownerUsers := userGroup.Group("")
			ownerUsers.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
			{
				ownerUsers.GET("", cfg.UserHandler.ListUsers)
				ownerUsers.PATCH("/:id/role", cfg.UserHandler.UpdateUserRole)
			}
		}

		// Store Information Routes (Informasi Toko CRUD)
		if cfg.StoreHandler != nil {
			storeGroup := v1.Group("/store")
			{
				storeGroup.GET("", cfg.StoreHandler.GetStore)

				// Khusus Pemilik Toko
				ownerStore := storeGroup.Group("")
				ownerStore.Use(cfg.AuthMiddleware.RequireAuth())
				ownerStore.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
				{
					ownerStore.PUT("", cfg.StoreHandler.UpdateStore)
					ownerStore.POST("/logo", cfg.StoreHandler.UploadLogo)
				}
			}
		}

		// Cashier Management Routes (Owner Only)
		cashierGroup := v1.Group("/cashiers")
		cashierGroup.Use(cfg.AuthMiddleware.RequireAuth())
		cashierGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
		{
			cashierGroup.GET("", cfg.UserHandler.ListCashiers)
			cashierGroup.POST("", cfg.UserHandler.CreateCashier)
			cashierGroup.PUT("/:id", cfg.UserHandler.UpdateCashier)
			cashierGroup.PATCH("/:id/status", cfg.UserHandler.SetCashierStatus)
			cashierGroup.DELETE("/:id", cfg.UserHandler.DeleteCashier)
		}

		// Catalog Online Routes (TMG-45 / TMG-44 / TMG-45)
		catalogGroup := v1.Group("/catalog")
		{
			// Katalog online publik tanpa autentikasi (nama, harga jual, foto, kategori, status stok)
			catalogGroup.GET("", cfg.ProductHandler.ListCatalog)
			catalogGroup.GET("/:id", cfg.ProductHandler.GetCatalogProduct)
		}

		// Product Management Routes (TMG-23, TMG-37)
		productGroup := v1.Group("/products")
		{
			// Peringatan stok menipis untuk dashboard Owner (TMG-37 / TMG-36, TMG-37)
			productGroup.GET("/low-stock", cfg.AuthMiddleware.RequireAuth(), cfg.AuthMiddleware.RequireRoles(entity.RoleOwner), cfg.ProductHandler.GetLowStockAlerts)

			// Manajemen internal produk hanya boleh diakses oleh Owner & Kasir (TMG-87)
			productGroup.GET("", cfg.AuthMiddleware.RequireAuth(), cfg.AuthMiddleware.RequireRoles(entity.RoleOwner, entity.RoleCashier), cfg.ProductHandler.ListProducts)
			productGroup.GET("/:id", cfg.AuthMiddleware.RequireAuth(), cfg.AuthMiddleware.RequireRoles(entity.RoleOwner, entity.RoleCashier), cfg.ProductHandler.GetProduct)

			// Operasi modifikasi hanya boleh dilakukan Owner (TMG-23 / TMG-15)
			ownerOnly := productGroup.Group("")
			ownerOnly.Use(cfg.AuthMiddleware.RequireAuth())
			ownerOnly.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
			{
				ownerOnly.POST("", cfg.ProductHandler.CreateProduct)
				ownerOnly.POST("/upload-image", cfg.ProductHandler.UploadImage)
				ownerOnly.PUT("/:id", cfg.ProductHandler.UpdateProduct)
				ownerOnly.DELETE("/:id", cfg.ProductHandler.DeleteProduct)
			}

			// Riwayat mutasi stok produk (TMG-33, TMG-33 / TMG-33)
			if cfg.StockHandler != nil {
				productGroup.GET("/:id/movements", cfg.AuthMiddleware.RequireAuth(), cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner), cfg.StockHandler.GetMovements)
			}
		}

		// Stock Management Routes (TMG-33, TMG-33 / TMG-33)
		if cfg.StockHandler != nil {
			stockGroup := v1.Group("/stocks")
			stockGroup.Use(cfg.AuthMiddleware.RequireAuth())
			{
				// Tambah stok / restock barang masuk (TMG-33) - Khusus Owner
				stockGroup.POST("/add", cfg.AuthMiddleware.RequireRoles(entity.RoleOwner), cfg.StockHandler.AddStock)

				// Pengurangan stok manual / POS (TMG-33) - Kasir & Owner
				stockGroup.POST("/deduct", cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner), cfg.StockHandler.DeductStock)

				// Penyesuaian stok opname / barang rusak - Khusus Owner
				stockGroup.POST("/adjust", cfg.AuthMiddleware.RequireRoles(entity.RoleOwner), cfg.StockHandler.AdjustStock)

				// Riwayat mutasi stok berdasarkan ID produk - Kasir & Owner
				stockGroup.GET("/movements/:id", cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner), cfg.StockHandler.GetMovements)
			}
		}

		// Cashier POS Transaction Routes (TMG-38, TMG-39, TMG-43 / TMG-38, TMG-39)
		if cfg.TransactionHandler != nil {
			txGroup := v1.Group("/transactions")
			txGroup.Use(cfg.AuthMiddleware.RequireAuth())
			txGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner))
			{
				// Buat transaksi kasir dengan perhitungan total & kembalian otomatis (TMG-38, TMG-39)
				txGroup.POST("", cfg.TransactionHandler.CreateTransaction)

				// Riwayat transaksi kasir
				txGroup.GET("", cfg.TransactionHandler.ListTransactions)

				// Cari transaksi berdasarkan kode unik nota (TMG-43 / TMG-43)
				txGroup.GET("/code/:code", cfg.TransactionHandler.GetTransactionByCode)

				// Detail nota transaksi kasir berdasarkan ID (TMG-43 / TMG-43)
				txGroup.GET("/:id", cfg.TransactionHandler.GetTransaction)
			}
		}

		// Duitku Payment Gateway Routes (TMG-64, TMG-64, TMG-120 / TMG-64, TMG-120)
		if cfg.PaymentHandler != nil {
			registerPaymentRoutes := func(group *gin.RouterGroup) {
				// Webhook Callback Publik dari Server Duitku (Verifikasi MD5 Signature)
				group.POST("/callback", cfg.PaymentHandler.Callback)

				// Saluran metode pembayaran yang tersedia
				group.GET("/methods", cfg.PaymentHandler.GetPaymentMethods)

				// Operasi pembayaran terautentikasi (Pembeli / Kasir)
				authPayment := group.Group("")
				authPayment.Use(cfg.AuthMiddleware.RequireAuth())
				{
					// Buat tagihan / invoice Duitku (Inquiry v2)
					authPayment.POST("/inquiry", cfg.PaymentHandler.CreateInvoice)

					// Cek status transaksi pembayaran aktual
					authPayment.GET("/status/:orderId", cfg.PaymentHandler.CheckStatus)
				}
			}

			registerPaymentRoutes(v1.Group("/payments/duitku"))
			registerPaymentRoutes(v1.Group("/payments"))
		}

		// Online Orders Routes (TMG-58, TMG-59)
		if cfg.OrderHandler != nil {
			orderGroup := v1.Group("/orders")
			orderGroup.Use(cfg.AuthMiddleware.RequireAuth())
			{
				// Rute khusus kasir/owner didaftarkan sebelum wildcard /:id
				storeGroup := orderGroup.Group("/store")
				storeGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner))
				{
					// Daftar pesanan masuk toko & filter khusus daftar "Perlu Diantar" desa (TMG-59)
					storeGroup.GET("", cfg.OrderHandler.ListStoreOrders)

					// Kasir/Owner mengubah status pesanan (Diproses, Siap Diantar, Selesai) (TMG-59)
					storeGroup.PATCH("/:id/status", cfg.OrderHandler.UpdateOrderStatus)

					// Kasir/Owner mencatat atau memperbarui nomor resi manual pada pesanan kurir (TMG-78)
					if cfg.ShippingHandler != nil {
						storeGroup.PATCH("/:id/waybill", cfg.ShippingHandler.UpdateOrderWaybill)
					}
				}

				// Rute pemesanan dan riwayat belanja milik pembeli (TMG-58, TMG-59)
				orderGroup.POST("", cfg.OrderHandler.CreateOrder)
				orderGroup.GET("", cfg.OrderHandler.ListBuyerOrders)
				orderGroup.GET("/:id", cfg.OrderHandler.GetOrderDetail)

				// Verifikasi fallback status pembayaran order langsung ke Duitku (ENGINEERING_STANDARDS §4.3)
				if cfg.PaymentHandler != nil {
					orderGroup.POST("/:id/verify-payment", cfg.PaymentHandler.VerifyOrderPayment)
				}

				// Booking resi kurir Biteship hanya boleh setelah pembayaran lunas/diproses oleh Kasir/Owner (TMG-74)
				if cfg.ShippingHandler != nil {
					bookCourierGroup := orderGroup.Group("")
					bookCourierGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleCashier, entity.RoleOwner))
					{
						bookCourierGroup.POST("/:id/book-courier", cfg.ShippingHandler.BookCourier)
					}
				}
			}
		}

		// Shipping & Biteship Agregator Kurir Routes (TMG-73, TMG-74)
		if cfg.ShippingHandler != nil {
			shippingGroup := v1.Group("/shipping")
			{
				// Webhook notifikasi Biteship (diverifikasi via HMAC-SHA256 pada service)
				shippingGroup.POST("/biteship/webhook", cfg.ShippingHandler.HandleWebhook)

				// Kalkulasi opsi pengiriman & tarif ongkir (memerlukan login)
				shippingAuth := shippingGroup.Group("")
				shippingAuth.Use(cfg.AuthMiddleware.RequireAuth())
				{
					shippingAuth.POST("/rates", cfg.ShippingHandler.CalculateRates)
				}
			}
		}

		// Owner Reports & Analytics Routes (TMG-83, TMG-84)
		if cfg.ReportHandler != nil {
			reportGroup := v1.Group("/reports")
			reportGroup.Use(cfg.AuthMiddleware.RequireAuth())
			reportGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
			{
				reportGroup.GET("/top-products", cfg.ReportHandler.GetTopProducts)
				reportGroup.GET("/sales", cfg.ReportHandler.GetSalesReport)
			}
		}

		// Cloudflare R2 Direct Presigned Media Upload & Orphan Cleanup (TMG-134)
		if cfg.MediaHandler != nil {
			mediaGroup := v1.Group("/media")
			mediaGroup.Use(cfg.AuthMiddleware.RequireAuth())
			{
				mediaGroup.POST("/presign-upload", cfg.MediaHandler.PresignUpload)
				mediaGroup.GET("/presign-download", cfg.MediaHandler.PresignDownload)
				mediaGroup.POST("/attach", cfg.MediaHandler.AttachUpload)

				ownerMediaGroup := mediaGroup.Group("")
				ownerMediaGroup.Use(cfg.AuthMiddleware.RequireRoles(entity.RoleOwner))
				{
					ownerMediaGroup.POST("/cleanup-orphans", cfg.MediaHandler.CleanupOrphans)
				}
			}
		}
	}

	return r
}
