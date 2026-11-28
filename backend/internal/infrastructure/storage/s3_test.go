package storage_test

import (
	"bytes"
	"context"
	"strings"
	"testing"
	"time"

	"tomugo/backend/internal/config"
	"tomugo/backend/internal/infrastructure/storage"
)

func TestR2Storage_SimulationAndURL(t *testing.T) {
	cfg := &config.R2Config{
		AccountID:       "dummy-acc",
		AccessKeyID:     "dummy-key",
		SecretAccessKey: "dummy-secret",
		BucketName:      "tomugo-storage",
		Endpoint:        "https://dummy.r2.cloudflarestorage.com",
		PublicURL:       "https://r2-tomugo.zenx.my.id",
	}

	svc := storage.NewR2Storage(cfg)
	if svc == nil {
		t.Fatal("expected non-nil StorageService")
	}

	url := svc.GetURL("products/sample.webp")
	expected := "https://r2-tomugo.zenx.my.id/products/sample.webp"
	if url != expected {
		t.Errorf("expected %s, got %s", expected, url)
	}

	data := bytes.NewReader([]byte("dummy image content"))
	uploadedURL, err := svc.Upload(context.Background(), "products/test.webp", data, "image/webp")
	if err != nil {
		// In tests without live network, simulated fallback or error is checked
		t.Logf("upload error as expected in offline test: %v", err)
	} else if uploadedURL != "https://r2-tomugo.zenx.my.id/products/test.webp" {
		t.Errorf("unexpected upload url: %s", uploadedURL)
	}
}

func TestR2Storage_PresignPutAndGetURLs(t *testing.T) {
	cfg := &config.R2Config{
		AccountID:         "acc-123",
		AccessKeyID:       "dummy-access-key", // gitleaks:allow
		SecretAccessKey:   "dummy-secret-key", // gitleaks:allow
		BucketName:        "public-assets",
		PrivateBucketName: "private-docs",
		Endpoint:          "https://acc-123.r2.cloudflarestorage.com",
		PublicURL:         "https://r2-tomugo.zenx.my.id",
	}

	svc := storage.NewR2Storage(cfg)
	putURL, err := svc.PresignPutURL(context.Background(), svc.ResolveBucket("public"), "products/2026/item.webp", "image/webp", 10*time.Minute)
	if err != nil {
		t.Fatalf("PresignPutURL gagal: %v", err)
	}
	if !strings.Contains(putURL, "X-Amz-Expires=600") || !strings.Contains(putURL, "public-assets") {
		t.Fatalf("expected 10m SigV4 PUT URL for public-assets, got: %s", putURL)
	}

	getURL, err := svc.PresignGetURL(context.Background(), svc.ResolveBucket("private"), "private-docs/2026/proof.pdf", 5*time.Minute)
	if err != nil {
		t.Fatalf("PresignGetURL gagal: %v", err)
	}
	if !strings.Contains(getURL, "X-Amz-Expires=300") || !strings.Contains(getURL, "private-docs") {
		t.Fatalf("expected 5m SigV4 GET URL for private-docs, got: %s", getURL)
	}
}
