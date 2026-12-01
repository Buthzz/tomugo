// Kontrak interface repository pesanan belanja online (TMG-58, TMG-59)
package repository

import (
	"context"

	"github.com/google/uuid"
	"tomugo/backend/internal/domain/entity"
	"tomugo/backend/internal/dto/request"
)

// OrderRepository mendefinisikan operasi persistensi pesanan online dan itemnya ke basis data.
type OrderRepository interface {
	// Create menyimpan data header pesanan beserta seluruh item barangnya.
	Create(ctx context.Context, order *entity.Order) error

	// FindByID mengambil satu data pesanan berdasarkan UUID beserta seluruh item barang dan profil pembelinya.
	FindByID(ctx context.Context, id uuid.UUID) (*entity.Order, error)

	// FindByOrderNumber mengambil satu data pesanan berdasarkan nomor kode pesanan unik (contoh: ORD-20261117-0001).
	FindByOrderNumber(ctx context.Context, orderNumber string) (*entity.Order, error)

	// FindAllByBuyer mengambil riwayat pesanan milik pembeli tertentu, terurut dari yang terbaru (PPL-14, PPL-15).
	FindAllByBuyer(ctx context.Context, buyerID uuid.UUID, filter request.OrderFilter) ([]entity.Order, int64, error)

	// FindAllForStore mengambil daftar pesanan masuk untuk operasional Kasir dan pengantar toko desa (PPL-16, PPL-17).
	FindAllForStore(ctx context.Context, filter request.StoreOrderFilter) ([]entity.Order, int64, error)

	// UpdateStatus memperbarui status siklus hidup pesanan beserta catatan audit transisi.
	UpdateStatus(ctx context.Context, id uuid.UUID, status entity.OrderStatus, notes string) error

	// UpdatePaymentInfo memperbarui metode pembayaran dan referensi invoice Duitku setelah inisiasi tagihan.
	UpdatePaymentInfo(ctx context.Context, id uuid.UUID, paymentMethod, paymentRef string) error

	// FindByBiteshipOrderID mencari pesanan berdasarkan ID pesanan di agregator kurir Biteship.
	FindByBiteshipOrderID(ctx context.Context, biteshipOrderID string) (*entity.Order, error)

	// UpdateShippingBooking menyimpan hasil booking resi Biteship ke pesanan.
	UpdateShippingBooking(ctx context.Context, id uuid.UUID, biteshipOrderID, waybillNumber, shippingStatus string, statusWeight int) error

	// UpdateShippingWebhook memperbarui status & penyesuaian biaya pengiriman dari webhook Biteship secara monoton.
	UpdateShippingWebhook(ctx context.Context, id uuid.UUID, shippingStatus string, statusWeight int, waybillNumber string, actualCost, costDiff int64) error

	// UpdateManualWaybill mencatat atau memperbarui nomor resi & kurir secara manual oleh Kasir dan memutakhirkan status pesanan (TMG-78).
	UpdateManualWaybill(ctx context.Context, id uuid.UUID, courierCode, courierName, waybillNumber string, newStatus entity.OrderStatus, notes string) error
}
