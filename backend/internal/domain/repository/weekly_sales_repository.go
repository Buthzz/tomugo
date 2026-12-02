// Kontrak interface pembacaan histori penjualan mingguan 3 periode untuk rekomendasi restock SMA-3 (TMG-121)
package repository

import (
	"context"
	"time"

	"github.com/google/uuid"
)

// WeeklySalesRepository mendefinisikan pembacaan total penjualan 3 minggu terakhir per produk.
type WeeklySalesRepository interface {
	// GetWeeklySalesLast3Weeks mengembalikan peta productID -> [week1, week2, week3]
	// di mana week1 adalah 15-21 hari lalu, week2 adalah 8-14 hari lalu, dan week3 adalah 0-7 hari terakhir.
	GetWeeklySalesLast3Weeks(ctx context.Context, productIDs []uuid.UUID, refTime time.Time) (map[uuid.UUID][3]int, error)
}
