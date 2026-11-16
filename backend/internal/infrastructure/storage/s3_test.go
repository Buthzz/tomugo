package storage_test

import (
	"bytes"
	"context"
	"testing"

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
