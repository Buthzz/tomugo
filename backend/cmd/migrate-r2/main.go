// Utilitas migrasi satu kali untuk mengunggah aset gambar produk lokal (.webp/.png/.jpg) ke Cloudflare R2
// serta menyimpan path relatif object_key ke kolom image_path pada tabel products PostgreSQL (TMG-134).
package main

import (
	"bytes"
	"context"
	"flag"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/joho/godotenv"
	"tomugo/backend/internal/config"
	"tomugo/backend/internal/infrastructure/database"
	"tomugo/backend/internal/infrastructure/storage"
	"tomugo/backend/internal/pkg/imageutil"
	"tomugo/backend/internal/pkg/logger"
)

func main() {
	assetsDir := flag.String("assets-dir", "../frontend/tomugo_app/assets/images/products", "Direktori aset gambar produk lokal")
	dryRun := flag.Bool("dry-run", false, "Simulasi migrasi tanpa upload ke R2 atau menulis ke PostgreSQL")
	prefix := flag.String("prefix", "products/catalog", "Prefix relatif object_key di bucket R2")
	flag.Parse()

	_ = godotenv.Load()
	_ = godotenv.Load("../../.env")

	cfg := config.Load()
	logger.Init(cfg.App.Env)

	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Minute)
	defer cancel()

	storageSvc := storage.NewR2Storage(&cfg.R2)

	var db *database.PostgresDB
	if !*dryRun {
		var err error
		db, err = database.NewPostgresDB(ctx, &cfg.Database)
		if err != nil {
			logger.Error("gagal terhubung ke PostgreSQL untuk migrasi aset", "error", err)
			os.Exit(1)
		}
		defer db.Close()
	}

	uploaded := 0
	updatedRows := int64(0)

	walkErr := filepath.WalkDir(*assetsDir, func(path string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			return nil
		}
		ext := strings.ToLower(filepath.Ext(d.Name()))
		if ext != ".webp" && ext != ".png" && ext != ".jpg" && ext != ".jpeg" {
			return nil
		}

		baseName := strings.TrimSuffix(d.Name(), ext)
		objectKey := fmt.Sprintf("%s/%s.webp", strings.Trim(*prefix, "/"), baseName)

		if *dryRun {
			logger.Info("[DRY-RUN] siap migrasi aset", "file", path, "object_key", objectKey, "url", storageSvc.GetURL(objectKey))
			uploaded++
			return nil
		}

		rawBytes, readErr := os.ReadFile(path)
		if readErr != nil {
			return fmt.Errorf("gagal membaca berkas %s: %w", path, readErr)
		}

		webpBytes, convErr := imageutil.ConvertToWebP(rawBytes)
		if convErr != nil {
			webpBytes = rawBytes
		}

		publicURL, upErr := storageSvc.Upload(ctx, objectKey, bytes.NewReader(webpBytes), "image/webp")
		if upErr != nil {
			return fmt.Errorf("gagal unggah %s ke R2: %w", objectKey, upErr)
		}
		uploaded++

		// Mutakhirkan image_path relatif (dan image_url fallback kompatibilitas) untuk produk terkait
		if db != nil && db.GetPool() != nil {
			pattern := "%" + baseName + "%"
			tag, execErr := db.GetPool().Exec(ctx, `
				UPDATE products
				SET image_path = $1,
				    image_url = $2,
				    updated_at = NOW()
				WHERE (image_path IS NULL OR image_path = '')
				  AND (LOWER(name) ILIKE LOWER($3) OR COALESCE(image_url, '') ILIKE $3)
			`, objectKey, publicURL, pattern)
			if execErr != nil {
				logger.Warn("gagal memutakhirkan produk untuk aset", "object_key", objectKey, "error", execErr)
			} else {
				updatedRows += tag.RowsAffected()
			}
		}

		return nil
	})

	if walkErr != nil {
		logger.Error("migrasi aset R2 terhenti karena error", "error", walkErr)
		os.Exit(1)
	}

	logger.Info("migrasi aset lokal ke Cloudflare R2 selesai",
		"dry_run", *dryRun,
		"uploaded_assets", uploaded,
		"updated_product_rows", updatedRows,
	)
}
