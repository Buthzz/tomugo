// Integration test endpoint autentikasi
package integration

import (
	"os"
	"testing"
)

func TestAuthIntegration_SkippedWithoutDB(t *testing.T) {
	if os.Getenv("TEST_INTEGRATION_DB") == "" {
		t.Skip("melewati integration test auth karena TEST_INTEGRATION_DB tidak diset")
	}
}
