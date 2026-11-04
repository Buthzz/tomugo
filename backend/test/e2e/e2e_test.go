// End-to-end test alur utama aplikasi
package e2e

import (
	"os"
	"testing"
)

func TestE2E_SkippedWithoutServer(t *testing.T) {
	if os.Getenv("TEST_E2E_SERVER") == "" {
		t.Skip("melewati e2e test karena server uji belum dijalankan")
	}
}
