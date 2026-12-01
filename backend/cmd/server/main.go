// Titik masuk aplikasi backend menggunakan framework Gin
package main

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/joho/godotenv"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/handler/http/middleware"
	v1 "tomugo/backend/internal/handler/http/v1"
	"tomugo/backend/internal/infrastructure/cache"
	"tomugo/backend/internal/infrastructure/database"
	repositoryimpl "tomugo/backend/internal/infrastructure/database/repository_impl"
	"tomugo/backend/internal/infrastructure/payment"
	"tomugo/backend/internal/infrastructure/shipping"
	"tomugo/backend/internal/infrastructure/storage"
	"tomugo/backend/internal/pkg/logger"
	"tomugo/backend/internal/service"
)

func main() {
	// 1. Muat environment variable dari file .env jika ada
	_ = godotenv.Load()
	_ = godotenv.Load("../../.env")

	// 2. Muat konfigurasi
	cfg := config.Load()

	// 3. Inisialisasi structured logger
	logger.Init(cfg.App.Env)
	logger.Info("memulai layanan Tomugo Backend", "env", cfg.App.Env, "name", cfg.App.Name)

	// 4. Inisialisasi koneksi database PostgreSQL v18
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	db, err := database.NewPostgresDB(ctx, &cfg.Database)
	if err != nil {
		logger.Warn("peringatan: tidak dapat terhubung ke PostgreSQL pada startup awal (akan memulihkan diri secara otomatis)", "error", err)
	}
	defer db.Close()

	// Jika koneksi awal belum terhubung (misal database container masih booting),
	// jalankan background retry worker agar koneksi dipulihkan segera saat database siap.
	if db.GetPool() == nil {
		go func() {
			ticker := time.NewTicker(5 * time.Second)
			defer ticker.Stop()
			for {
				select {
				case <-ctx.Done():
					return
				case <-ticker.C:
					if reconnectErr := db.Reconnect(ctx); reconnectErr == nil {
						logger.Info("koneksi PostgreSQL berhasil dipulihkan secara otomatis (self-healing)")
						return
					}
				}
			}
		}()
	}

	// 5. Inisialisasi Repository
	var userRepo = repositoryimpl.NewUserRepository(db)
	var authRepo = repositoryimpl.NewAuthRepository(db)
	var productRepo = repositoryimpl.NewProductRepository(db)
	var stockRepo = repositoryimpl.NewStockRepository(db)
	var transactionRepo = repositoryimpl.NewTransactionRepository(db)
	var storeRepo = repositoryimpl.NewStoreRepository(db)
	var orderRepo = repositoryimpl.NewOrderRepository(db)
	var weeklySalesRepo = repositoryimpl.NewWeeklySalesRepository(db)
	var reportRepo = repositoryimpl.NewReportRepository(db)
	var mediaRepo = repositoryimpl.NewMediaRepository(db)

	// 6. Inisialisasi Service
	tokenService := service.NewTokenService(&cfg.JWT)
	authService := service.NewAuthService(userRepo, authRepo, tokenService)
	storageService := storage.NewR2Storage(&cfg.R2)
	userService := service.NewUserServiceWithMedia(userRepo, mediaRepo, storageService.PublicBaseURL())
	storeService := service.NewStoreServiceWithMedia(storeRepo, mediaRepo, storageService.PublicBaseURL())
	productService := service.NewProductServiceWithMedia(productRepo, weeklySalesRepo, mediaRepo, storageService.PublicBaseURL())
	stockService := service.NewStockService(productRepo, stockRepo)
	transactionService := service.NewTransactionService(productRepo, transactionRepo, userRepo)
	duitkuClient := payment.NewDuitkuClient(&cfg.Duitku)
	paymentService := service.NewPaymentService(duitkuClient, orderRepo, stockRepo)
	quoteStore := cache.NewRateQuoteStore()
	biteshipClient := shipping.NewBiteshipClient(&cfg.Biteship)
	shippingService := service.NewShippingService(biteshipClient, quoteStore, productRepo, orderRepo, storeRepo)
	orderService := service.NewOrderServiceWithShipping(orderRepo, productRepo, stockRepo, userRepo, shippingService)
	mediaService := service.NewMediaService(mediaRepo, storageService)
	reportService := service.NewReportService(reportRepo)

	// Background job pembersihan berkas media yatim (PENDING > 24 jam) di Cloudflare R2 (TMG-134)
	service.StartOrphanCleanupWorker(ctx, time.Hour, mediaService, func() bool {
		return db != nil && db.GetPool() != nil
	})

	// 7. Inisialisasi Middleware & Handler
	authMiddleware := middleware.NewAuthMiddleware(authService)

	healthHandler := v1.NewHealthHandler(db)
	docsHandler := v1.NewDocsHandler()
	authHandler := v1.NewAuthHandler(authService)
	userHandler := v1.NewUserHandler(userService, storageService)
	storeHandler := v1.NewStoreHandler(storeService, storageService)
	productHandler := v1.NewProductHandler(productService, storageService)
	stockHandler := v1.NewStockHandler(stockService)
	transactionHandler := v1.NewTransactionHandler(transactionService)
	paymentHandler := v1.NewPaymentHandler(paymentService)
	orderHandler := v1.NewOrderHandler(orderService)
	shippingHandler := v1.NewShippingHandler(shippingService)
	mediaHandler := v1.NewMediaHandler(mediaService)
	reportHandler := v1.NewReportHandler(reportService)

	// 8. Daftarkan router
	router := v1.SetupRouter(v1.RouterConfig{
		AuthHandler:        authHandler,
		UserHandler:        userHandler,
		StoreHandler:       storeHandler,
		ProductHandler:     productHandler,
		StockHandler:       stockHandler,
		TransactionHandler: transactionHandler,
		PaymentHandler:     paymentHandler,
		OrderHandler:       orderHandler,
		ShippingHandler:    shippingHandler,
		MediaHandler:       mediaHandler,
		ReportHandler:      reportHandler,
		HealthHandler:      healthHandler,
		DocsHandler:        docsHandler,
		AuthMiddleware:     authMiddleware,
	})

	// 9. Jalankan server dengan graceful shutdown
	serverAddr := fmt.Sprintf(":%s", cfg.Server.Port)
	srv := &http.Server{
		Addr:         serverAddr,
		Handler:      router,
		ReadTimeout:  time.Duration(cfg.Server.ReadTimeout) * time.Second,
		WriteTimeout: time.Duration(cfg.Server.WriteTimeout) * time.Second,
	}

	go func() {
		logger.Info("server HTTP siap melayani request", "port", cfg.Server.Port)
		if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			logger.Error("server HTTP berhenti dengan error", "error", err)
			os.Exit(1)
		}
	}()

	// Menunggu sinyal OS untuk graceful shutdown
	quit := make(chan os.Signal, 1)
	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)
	<-quit

	logger.Info("menerima sinyal shutdown, mematikan server secara graceful...")

	shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer shutdownCancel()

	if err := srv.Shutdown(shutdownCtx); err != nil {
		logger.Error("pemadaman server dipaksa berhenti", "error", err)
	}

	logger.Info("layanan Tomugo Backend berhasil dimatikan dengan aman")
}
