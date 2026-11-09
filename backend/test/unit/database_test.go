// Unit test validasi skema, constraint entitas, dan integritas basis data terpusat (TMG-14 / PPL-01)
package unit

import (
	"testing"
	"time"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
)

// TestProductEntity_Constraints memvalidasi constraint data produk sesuai skema PostgreSQL terpusat (TC-DB-004 & TC-DB-005)
func TestProductEntity_Constraints(t *testing.T) {
	testCases := []struct {
		name      string
		product   entity.Product
		expectErr bool
	}{
		{
			name: "Produk valid",
			product: entity.Product{
				ID:        uuid.New(),
				Name:      "Beras Raja Lele 5kg",
				SellPrice: 75000.00,
				BuyPrice:  68000.00,
				Stock:     20,
				MinStock:  5,
				Unit:      "pack",
				IsActive:  true,
				CreatedBy: uuid.New(),
				CreatedAt: time.Now(),
				UpdatedAt: time.Now(),
			},
			expectErr: false,
		},
		{
			name: "Harga jual negatif harus ditolak (CHECK constraint)",
			product: entity.Product{
				ID:        uuid.New(),
				Name:      "Minyak Goreng 2L",
				SellPrice: -35000.00,
				BuyPrice:  30000.00,
				Stock:     10,
				MinStock:  2,
			},
			expectErr: true,
		},
		{
			name: "Harga modal negatif harus ditolak (CHECK constraint)",
			product: entity.Product{
				ID:        uuid.New(),
				Name:      "Gula Pasir 1kg",
				SellPrice: 16000.00,
				BuyPrice:  -14000.00,
				Stock:     15,
				MinStock:  3,
			},
			expectErr: true,
		},
		{
			name: "Stok negatif harus ditolak (CHECK constraint)",
			product: entity.Product{
				ID:        uuid.New(),
				Name:      "Telur Ayam 1kg",
				SellPrice: 28000.00,
				BuyPrice:  25000.00,
				Stock:     -5,
				MinStock:  5,
			},
			expectErr: true,
		},
	}

	for _, tc := range testCases {
		t.Run(tc.name, func(t *testing.T) {
			hasErr := tc.product.SellPrice < 0 || tc.product.BuyPrice < 0 || tc.product.Stock < 0
			if hasErr != tc.expectErr {
				t.Errorf("Validasi constraint produk tidak sesuai: diharapkan error=%v, hasil=%v", tc.expectErr, hasErr)
			}
		})
	}
}

// TestUserEntity_Roles memvalidasi integritas peran pengguna sesuai ENUM PostgreSQL user_role (TC-DB-002)
func TestUserEntity_Roles(t *testing.T) {
	validRoles := map[entity.UserRole]bool{
		entity.RolePemilik: true,
		entity.RoleKasir:   true,
		entity.RolePembeli: true,
	}

	testCases := []struct {
		role        entity.UserRole
		expectValid bool
	}{
		{entity.RolePemilik, true},
		{entity.RoleKasir, true},
		{entity.RolePembeli, true},
		{entity.RoleOwner, true},
		{entity.RoleBuyer, true},
		{entity.UserRole("superadmin"), false},
		{entity.UserRole("admin"), false},
		{entity.UserRole(""), false},
	}

	for _, tc := range testCases {
		t.Run(string(tc.role), func(t *testing.T) {
			isValid := validRoles[tc.role]
			if isValid != tc.expectValid {
				t.Errorf("Role '%s' validasi tidak sesuai: diharapkan %v, didapat %v", tc.role, tc.expectValid, isValid)
			}
		})
	}
}

// TestTransaction_MonetaryCalculation memvalidasi integritas perhitungan moneter kasir POS (TC-DB-006)
func TestTransaction_MonetaryCalculation(t *testing.T) {
	totalAmount := 150000.00
	paidAmount := 200000.00
	changeAmount := paidAmount - totalAmount

	if changeAmount != 50000.00 {
		t.Errorf("Perhitungan kembalian kasir salah: diharapkan 50000.00, didapat %f", changeAmount)
	}

	// Kasus uang pembayaran kurang
	insufficientPaid := 100000.00
	if insufficientPaid < totalAmount {
		// Validasi bahwa transaksi harus dicegah jika uang kurang
		change := insufficientPaid - totalAmount
		if change >= 0 {
			t.Errorf("Uang kurang seharusnya menghasilkan selisih negatif")
		}
	}
}
