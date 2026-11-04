// Integration test endpoint pengguna
package integration

import (
	"os"
	"testing"
)

func TestUserIntegration_SkippedWithoutDB(t *testing.T) {
	if os.Getenv("TEST_INTEGRATION_DB") == "" {
		t.Skip("melewati integration test user karena TEST_INTEGRATION_DB tidak diset")
	}
}
