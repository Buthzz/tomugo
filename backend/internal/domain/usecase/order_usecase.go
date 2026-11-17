// Kontrak use case pesanan belanja online dan riwayat belanja (TMG-58, TMG-59)
package usecase

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
	"tomugo/backend/internal/dto/response"
	pkgResponse "tomugo/backend/internal/pkg/response"
)

// OrderUsecase mendefinisikan logika bisnis pesanan ecommerce, isolasi akses peran, dan mutasi status.
type OrderUsecase interface {
	// CreateOrder memproses pembuatan pesanan baru oleh pembeli, memvalidasi stok barang, dan memotong stok secara atomik.
	CreateOrder(ctx context.Context, buyerID uuid.UUID, req request.CreateOrderRequest) (*entity.Order, error)

	// GetOrderByID mengambil detail pesanan dengan validasi isolasi hak akses (Pembeli hanya boleh melihat miliknya sendiri - PPL-14).
	GetOrderByID(ctx context.Context, id uuid.UUID, userID uuid.UUID, userRole entity.UserRole) (*entity.Order, error)

	// ListBuyerOrders menyajikan riwayat belanja pembeli terurut dari yang terbaru (PPL-14, PPL-15).
	ListBuyerOrders(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]response.OrderSummaryResponse, *pkgResponse.MetaPagination, error)

	// ListStoreOrders menyajikan daftar pesanan masuk toko untuk Kasir dan filter khusus daftar "Perlu Diantar" desa (PPL-16, PPL-17).
	ListStoreOrders(ctx context.Context, filter request.StoreOrderFilter) ([]response.StoreOrderSummaryResponse, *pkgResponse.MetaPagination, error)

	// UpdateOrderStatus memproses pembaruan status pesanan sesuai matriks otorisasi state machine TMG-63 dan rollback stok jika batal.
	UpdateOrderStatus(ctx context.Context, orderID uuid.UUID, req request.UpdateOrderStatusRequest, updatedBy uuid.UUID, userRole entity.UserRole) (*entity.Order, error)
}
