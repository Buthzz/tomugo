# Spesifikasi UI/UX & Kontrak Data — Grafik Laporan Penjualan Owner

**Developer:** Zakaria Mujur Prasetyo (`@ZekkCode`)  
**Scope:** `frontend/tomugo_app` (`OwnerReportPage`, `SalesReportController`, `SalesReportRepository`)  
**Status Tiket Jira:** Menunggu nomor tiket resmi dari tim/Product Owner (tidak menggunakan tiket `TMG-18` dan tidak membuat nomor tiket secara otomatis)

## 1. Tujuan & Perubahan Utama

Product Owner meminta agar halaman Laporan Penjualan Owner dilengkapi visualisasi grafik supaya tren pendapatan, jumlah transaksi, dan produk terlaris mudah dipahami secara sekilas.

Perubahan utama pada `OwnerReportPage`:
1. **Penghapusan Data Contoh Statis:** Menghapus seluruh angka dummy (`Rp530.000`, `Rp440.000`, `Rp90.000`, `10 transaksi selesai`, `1 Juni 2026`, keterangan *"Semua angka adalah data contoh"*).
2. **Filter Periode Interaktif:**
   - Preset cepat (`Hari ini`, `7 hari`, `30 hari`).
   - Pemilih rentang tanggal kustom (`showDateRangePicker`) bertema biru TOMUGO `#019FDE`.
   - Tombol **Tampilkan laporan** dan gesture pull-to-refresh untuk memuat ulang data nyata dari backend.
3. **Visualisasi Grafik (`fl_chart: ^1.3.1`):**
   - **Tren Pendapatan Penjualan (`LineChart`):** Menunjukkan omzet harian (`Rp`) dengan garis `#019FDE`, area gradasi lembut, sumbu Y Rupiah ringkas (`Rp0`, `Rp50rb`, `Rp1,5jt`), sumbu X tanggal adaptif, serta tooltip gelap kontras tinggi.
   - **Jumlah Transaksi per Tanggal (`BarChart`):** Menunjukkan volume transaksi selesai (POS + pesanan online dibayar/diproses/dikirim/selesai) per hari dengan sumbu Y bilangan bulat dan tooltip tanggal + jumlah transaksi.
   - **Produk Terlaris (Horizontal Bar Chart):** Menampilkan 5 besar produk terjual beserta jumlah unit terjual dan kontribusi omzet.
4. **Konsistensi Tunggal (`SalesReportSummary`):** Kartu ringkasan (`Pendapatan penjualan`, `Modal barang terjual`, `Laba kotor`) dan ketiga grafik membaca objek `SalesReportSummary` yang sama sehingga penjumlahan harian pada grafik selalu identik dengan angka kartu ringkasan.

## 2. State Halaman & Proteksi RBAC

| State | Perilaku UI |
| :--- | :--- |
| **Loading** | Menampilkan indikator progres `owner_report_loading` saat mengambil data dari backend. |
| **Empty** | Menampilkan kartu kosong `owner_report_empty` sesuai periode terpilih tanpa grafik palsu. |
| **Error** | Menampilkan kartu error `owner_report_error` beserta pesan server/jaringan dan tombol **Coba lagi**. |
| **Success** | Menampilkan 3 kartu KPI ringkasan dan 3 kartu grafik interaktif yang responsif (`360dp–430dp`). |
| **Access Denied (RBAC)** | Kasir, Pembeli, dan pengguna tidak terautentikasi langsung diarahkan ke `AccessDeniedPage`; repositori tidak pernah dipanggil dan data `buy_price`/HPP tidak pernah dihitung atau dirender. |

## 3. Mapping Kontrak API Backend

Hasil audit `backend/internal/handler/http/v1/router.go` menunjukkan belum tersedia endpoint agregasi khusus `/api/v1/reports`. Oleh karena itu, `SalesReportRepositoryImpl` mengambil data nyata dari endpoint resmi yang tersedia:

| Data | Endpoint Backend Resmi | Role | Catatan |
| :--- | :--- | :--- | :--- |
| Transaksi Kasir POS | `GET /api/v1/transactions?page=1&limit=100` | Owner / Cashier | Menyertakan `total_amount`, `created_at`, dan daftar `items`. |
| Pesanan Online Toko | `GET /api/v1/orders/store?page=1&limit=100` | Owner / Cashier | Hanya status `paid`, `processing`, `shipped`, `delivered` yang diakui (`pending_payment` dan `cancelled` dikecualikan). |
| Rincian Item Pesanan | `GET /api/v1/orders/:id` | Owner / Cashier | Dipanggil terbatas untuk pesanan dalam periode saat ringkasan tidak menyertakan `items`. |
| Harga Beli (HPP) | `GET /api/v1/products?page=1&limit=150` | Owner | Digunakan khusus peran Owner untuk menghitung `Modal barang terjual` dan `Laba kotor`. |

> **Catatan Rekomendasi Backend:** Untuk skala data jangka panjang (ribuan transaksi per bulan), disarankan tim backend menambahkan endpoint agregasi terdedikasi `GET /api/v1/reports/sales?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD` (khusus Owner) sehingga agregasi berjalan langsung di PostgreSQL.
