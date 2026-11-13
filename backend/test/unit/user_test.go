// Unit test use case pengguna dan helper
package unit

import (
	"testing"

	"tomugo/backend/internal/domain/entity"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

func TestCalculatePagination(t *testing.T) {
	testCases := []struct {
		name          string
		page          int
		limit         int
		totalItems    int64
		expectedPages int
	}{
		{"Normal 25 items limit 10", 1, 10, 25, 3},
		{"Exact page limit", 1, 10, 30, 3},
		{"Empty items", 1, 10, 0, 1},
		{"Zero page or limit fallback", 0, 0, 5, 1},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			meta := pkgResponse.CalculatePagination(tc.page, tc.limit, tc.totalItems)
			if meta.TotalPages != tc.expectedPages {
				t.Errorf("TotalPages tidak sesuai: expected %d, got %d", tc.expectedPages, meta.TotalPages)
			}
		})
	}
}

func TestUserRoles(t *testing.T) {
	roles := []entity.UserRole{entity.RolePemilik, entity.RoleKasir, entity.RolePembeli, entity.RoleOwner, entity.RoleBuyer}
	for _, r := range roles {
		if string(r) == "" {
			t.Errorf("role tidak boleh string kosong")
		}
	}
}
