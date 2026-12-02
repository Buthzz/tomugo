// Unit test use case pengguna dan helper
package unit

import (
	"context"
	"testing"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	pkgResponse "tomugo/backend/internal/pkg/response"
	"tomugo/backend/internal/service"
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

type mockUserRepoForUserTest struct {
	users map[uuid.UUID]*entity.User
}

func (m *mockUserRepoForUserTest) FindByID(ctx context.Context, id uuid.UUID) (*entity.User, error) {
	if u, ok := m.users[id]; ok {
		return u, nil
	}
	return nil, nil
}

func (m *mockUserRepoForUserTest) FindByEmail(ctx context.Context, email string) (*entity.User, error) {
	for _, u := range m.users {
		if u.Email == email {
			return u, nil
		}
	}
	return nil, nil
}

func (m *mockUserRepoForUserTest) FindByGoogleID(ctx context.Context, googleID string) (*entity.User, error) {
	return nil, nil
}

func (m *mockUserRepoForUserTest) UpsertFromGoogle(ctx context.Context, user *entity.User) (*entity.User, error) {
	m.users[user.ID] = user
	return user, nil
}

func (m *mockUserRepoForUserTest) Update(ctx context.Context, user *entity.User) error {
	m.users[user.ID] = user
	return nil
}

func (m *mockUserRepoForUserTest) FindCashiers(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		if u.Role == entity.RoleKasir {
			list = append(list, u)
		}
	}
	return list, nil
}

func (m *mockUserRepoForUserTest) CreateCashier(ctx context.Context, cashier *entity.User) (*entity.User, error) {
	if cashier.ID == uuid.Nil {
		cashier.ID = uuid.New()
	}
	cashier.Role = entity.RoleKasir
	cashier.IsActive = true
	m.users[cashier.ID] = cashier
	return cashier, nil
}

func (m *mockUserRepoForUserTest) UpdateCashier(ctx context.Context, cashier *entity.User) error {
	m.users[cashier.ID] = cashier
	return nil
}

func (m *mockUserRepoForUserTest) SetCashierStatus(ctx context.Context, id uuid.UUID, isActive bool) error {
	if u, ok := m.users[id]; ok {
		u.IsActive = isActive
	}
	return nil
}

func (m *mockUserRepoForUserTest) DeleteCashier(ctx context.Context, id uuid.UUID) error {
	delete(m.users, id)
	return nil
}

func (m *mockUserRepoForUserTest) FindAll(ctx context.Context) ([]*entity.User, error) {
	var list []*entity.User
	for _, u := range m.users {
		list = append(list, u)
	}
	return list, nil
}

func (m *mockUserRepoForUserTest) UpdateRoleAndStatus(ctx context.Context, id uuid.UUID, role entity.UserRole, isActive bool) (*entity.User, error) {
	if u, exists := m.users[id]; exists {
		u.Role = role
		u.IsActive = isActive
		return u, nil
	}
	return nil, nil
}

func TestUserService_UpdateProfilePhone(t *testing.T) {
	repo := &mockUserRepoForUserTest{users: make(map[uuid.UUID]*entity.User)}
	userID := uuid.New()
	repo.users[userID] = &entity.User{
		ID:    userID,
		Name:  "Muhammad Fajar",
		Phone: "081234567890",
		Role:  entity.RolePemilik,
	}

	userService := service.NewUserService(repo)
	newPhone := "089988776655"
	resp, err := userService.UpdateProfile(context.Background(), userID, request.UpdateProfileRequest{
		Phone: newPhone,
	})
	if err != nil {
		t.Fatalf("UpdateProfile gagal: %v", err)
	}
	if resp.Phone != newPhone {
		t.Errorf("Nomor HP tidak terupdate: expected %s, got %s", newPhone, resp.Phone)
	}
}

func TestUserService_CashierCRUD(t *testing.T) {
	repo := &mockUserRepoForUserTest{users: make(map[uuid.UUID]*entity.User)}
	userService := service.NewUserService(repo)
	ctx := context.Background()

	// 1. Create Cashier
	createReq := request.CreateCashierRequest{
		Name:  "Dewi Kasir",
		Email: "dewi.kasir@tomugo.com",
		Phone: "081311112222",
	}
	created, err := userService.CreateCashier(ctx, createReq)
	if err != nil {
		t.Fatalf("CreateCashier gagal: %v", err)
	}
	if created.Role != "kasir" {
		t.Errorf("Role harus kasir, got %s", created.Role)
	}

	// 2. List Cashiers
	list, err := userService.ListCashiers(ctx)
	if err != nil || len(list) != 1 {
		t.Fatalf("ListCashiers gagal atau panjang salah: %d", len(list))
	}

	// 3. Update Cashier
	updateReq := request.UpdateCashierRequest{
		Name:  "Dewi Kasir Toko",
		Email: "dewi.toko@tomugo.com",
		Phone: "081399998888",
	}
	updated, err := userService.UpdateCashier(ctx, created.ID, updateReq)
	if err != nil || updated.Name != "Dewi Kasir Toko" {
		t.Fatalf("UpdateCashier gagal: %v", err)
	}

	// 4. Set Status Deactivated
	deactive := false
	statusResp, err := userService.SetCashierStatus(ctx, created.ID, request.SetCashierStatusRequest{
		IsActive: &deactive,
	})
	if err != nil || statusResp.IsActive {
		t.Fatalf("SetCashierStatus false gagal")
	}

	// 5. Delete Cashier
	err = userService.DeleteCashier(ctx, created.ID)
	if err != nil {
		t.Fatalf("DeleteCashier gagal: %v", err)
	}
	afterDelete, _ := userService.ListCashiers(ctx)
	if afterDelete == nil || len(afterDelete) != 0 {
		t.Errorf("Kasir harus slice kosong non-nil setelah dihapus, dapat: %#v", afterDelete)
	}

	// 6. Anti-demote Owner & duplikasi email Kasir (BE-02, BE-04)
	ownerID := uuid.New()
	repo.users[ownerID] = &entity.User{
		ID:       ownerID,
		Email:    "mfajarninforutm@gmail.com",
		Name:     "Fajar Owner",
		Role:     entity.RolePemilik,
		IsActive: true,
	}
	if _, err := userService.CreateCashier(ctx, request.CreateCashierRequest{
		Name:  "Coba Demote Owner",
		Email: "mfajarninforutm@gmail.com",
		Phone: "081234567890",
	}); err == nil {
		t.Fatalf("CreateCashier seharusnya menolak email milik Pemilik Toko")
	}

	c1, err := userService.CreateCashier(ctx, request.CreateCashierRequest{
		Name:  "Kasir Satu",
		Email: "kasir1@tomugo.com",
		Phone: "081211110001",
	})
	if err != nil {
		t.Fatalf("gagal membuat kasir 1: %v", err)
	}
	if _, err := userService.CreateCashier(ctx, request.CreateCashierRequest{
		Name:  "Kasir Dua",
		Email: "kasir2@tomugo.com",
		Phone: "081211110002",
	}); err != nil {
		t.Fatalf("gagal membuat kasir 2: %v", err)
	}
	if _, err := userService.UpdateCashier(ctx, c1.ID, request.UpdateCashierRequest{
		Name:  "Kasir Satu",
		Email: "kasir2@tomugo.com",
		Phone: "081211110001",
	}); err == nil {
		t.Fatalf("UpdateCashier seharusnya menolak duplikasi email akun lain")
	}
}

func TestUserService_ListUsersAndUpdateRole(t *testing.T) {
	repo := &mockUserRepoForUserTest{users: make(map[uuid.UUID]*entity.User)}
	userService := service.NewUserService(repo)
	ctx := context.Background()

	ownerID := uuid.New()
	buyerID := uuid.New()
	repo.users[ownerID] = &entity.User{
		ID:       ownerID,
		Email:    "owner@tomugo.com",
		Name:     "Pemilik Utama",
		Role:     entity.RolePemilik,
		IsActive: true,
	}
	repo.users[buyerID] = &entity.User{
		ID:       buyerID,
		Email:    "warga@gmail.com",
		Name:     "Warga Desa",
		Role:     entity.RolePembeli,
		IsActive: true,
	}

	allUsers, err := userService.ListUsers(ctx)
	if err != nil || len(allUsers) != 2 {
		t.Fatalf("ListUsers gagal: err=%v len=%d", err, len(allUsers))
	}

	// Validasi role tidak dikenal ditolak
	if _, err := userService.UpdateUserRole(ctx, ownerID, buyerID, request.UpdateUserRoleRequest{
		Role: "superadmin",
	}); err == nil {
		t.Fatalf("UpdateUserRole seharusnya menolak role yang tidak valid")
	}

	// Cegah self-demotion dan self-deactivation pemilik yang sedang login
	if _, err := userService.UpdateUserRole(ctx, ownerID, ownerID, request.UpdateUserRoleRequest{
		Role: "pembeli",
	}); err == nil {
		t.Fatalf("UpdateUserRole seharusnya menolak self-demotion")
	}
	deact := false
	if _, err := userService.UpdateUserRole(ctx, ownerID, ownerID, request.UpdateUserRoleRequest{
		Role:     "pemilik",
		IsActive: &deact,
	}); err == nil {
		t.Fatalf("UpdateUserRole seharusnya menolak self-deactivation")
	}

	// Assign warga menjadi kasir lalu pemilik dengan normalisasi alias
	promoted, err := userService.UpdateUserRole(ctx, ownerID, buyerID, request.UpdateUserRoleRequest{
		Role: "cashier",
	})
	if err != nil || promoted.Role != entity.RoleKasir || !promoted.IsActive {
		t.Fatalf("UpdateUserRole ke kasir gagal: err=%v res=%+v", err, promoted)
	}
	promotedOwner, err := userService.UpdateUserRole(ctx, ownerID, buyerID, request.UpdateUserRoleRequest{
		Role:     "pemilik",
		IsActive: &deact,
	})
	if err != nil || promotedOwner.Role != entity.RolePemilik || promotedOwner.IsActive {
		t.Fatalf("UpdateUserRole ke pemilik + nonaktif gagal: err=%v res=%+v", err, promotedOwner)
	}
}
