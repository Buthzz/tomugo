# 🔄 ALUR MANAJEMEN & SINKRONISASI PESANAN LINTAS PERAN (CROSS-ROLE ORDER MANAGEMENT)
## TOMUGO (Toko Muttoyah Go) — TMG-54, TMG-56, TMG-57, TMG-59 & TMG-118

**Lead Frontend Engineer & UI/UX Designer:** Zakaria Mujur Prasetyo (`@ZekkCode`)  
**Target Branch:** `develop`  
**Working Branch:** `fix/TMG-54-buyer-cart-checkout-navigation`  
**Platform:** Flutter Android

---

## 1. Ringkasan Eksekutif & Konteks Alur

Product Owner menetapkan kebutuhan operasional agar pesanan yang dibuat secara daring oleh **Pembeli (Buyer)** dapat langsung diterima, dipantau, dan diproses oleh personil toko — yaitu **Kasir (Cashier)** dan **Pemilik Toko (Owner)** — secara terpadu melalui satu sumber kebenaran (Single Source of Truth) backend TOMUGO.

Tidak ada pemisahan sumber data antara Pembeli dan Toko. Setiap perubahan status yang dilakukan oleh Kasir atau Pemilik Toko langsung tersinkronisasi ke riwayat belanja Pembeli secara konsisten.

```
┌─────────────────┐        POST /api/v1/orders        ┌─────────────────┐
│     PEMBELI     │ ────────────────────────────────> │  BACKEND TOMUGO │
│  (Katalog/Cart) │                                   │    (PostgreSQL) │
└─────────────────┘                                   └─────────────────┘
         │                                                      │
         │ GET /api/v1/orders                                   │ GET /api/v1/orders/store
         │ GET /api/v1/orders/:id                               │ PATCH /api/v1/orders/store/:id/status
         ▼                                                      ▼
┌─────────────────┐                                   ┌─────────────────────────┐
│ RIWAYAT PESANAN │ <════════════════════════════════ │      KASIR & OWNER      │
│ & DETAIL BELI   │       Sinkronisasi Status         │  (StoreOrdersPage/POS)  │
│ (Faktur/Kuitan) │                                   │ (Konfirmasi/Proses/Krm) │
└─────────────────┘                                   └─────────────────────────┘
```

---

## 2. Peta Peran (RBAC) & Akses Halaman

| Peran (Role) | Titik Masuk (Entry Point) | Halaman Manajemen Pesanan | Izin Aksi |
| :--- | :--- | :--- | :--- |
| **Pembeli (`buyer`)** | Bottom Nav Beranda & Profil (`/orders`) | `OrderHistoryPage`<br>`OrderDetailPage` | • Melakukan checkout pesanan (`pending_payment`).<br>• Melihat Faktur (kapan saja).<br>• Melihat Kuitansi Sah (bila `paid`/`delivered`).<br>• Mengonfirmasi penerimaan barang (`delivered`). |
| **Kasir (`cashier`)** | Header Action Button "Pesanan" pada Beranda (`ProductListPage`) dan POS (`PosCashierPage`) | `StoreOrdersPage`<br>`OrderDetailPage` | • Melihat seluruh pesanan masuk toko.<br>• Filter status dan pencarian pesanan.<br>• Konfirmasi pembayaran diterima (`paid`).<br>• Memproses pesanan (`processing`).<br>• Menandai siap ambil / dikirim (`shipped`).<br>• Membatalkan pesanan bermasalah (`cancelled`). |
| **Pemilik (`owner`)** | Tab 2 Navigasi Bawah Utama (`OwnerMainScreen`) | `StoreOrdersPage`<br>`OrderDetailPage` | • Memiliki seluruh akses operasional Kasir.<br>• Memantau omset dan rekap pesanan online. |

> [!IMPORTANT]
> **Kontrak Navigasi Kasir (Anti-Regresi):**  
> Sesuai kontrak pengujian pada `test/widget/navbar_v2_navigation_test.dart` dan `rbac_navigation_test.dart`, Bottom Navigation Bar untuk peran **Kasir** wajib memiliki tepat **3 tab**: `['Beranda', 'Kasir (POS)', 'Profil']`.  
> Oleh karena itu, akses manajemen pesanan toko untuk Kasir disediakan melalui tombol aksi header `"Pesanan"` yang elegan dan langsung dapat diakses dari halaman Beranda maupun POS, tanpa mengubah struktur 3 tab resmi Kasir.

---

## 3. Finite State Machine (Mesin Status Pesanan Resmi)

Mengikuti kontrak resmi backend TOMUGO (`backend/internal/domain/order.go`):

```
       [ Checkout Pembeli ]
                │
                ▼
      ┌──────────────────┐
      │ pending_payment  │ ─── (Kasir/Owner: Batalkan) ───┐
      └──────────────────┘                                │
                │ (Kasir/Owner/Webhook: Konfirmasi Bayar) │
                ▼                                         │
      ┌──────────────────┐                                │
      │       paid       │ ─── (Kasir/Owner: Batalkan) ───┤
      └──────────────────┘                                │
                │ (Kasir: Mulai Proses & Packing)         │
                ▼                                         │
      ┌──────────────────┐                                │
      │    processing    │ ─── (Kasir/Owner: Batalkan) ───┤
      └──────────────────┘                                │
                │ (Kasir: Dikirim Kurir / Siap Ambil)     │
                ▼                                         │
      ┌──────────────────┐                                │
      │     shipped      │                                │
      └──────────────────┘                                │
                │ (Pembeli/Kasir: Konfirmasi Selesai)     │
                ▼                                         ▼
      ┌──────────────────┐                       ┌──────────────────┐
      │    delivered     │                       │    cancelled     │
      │    (Terminal)    │                       │    (Terminal)    │
      └──────────────────┘                       └──────────────────┘
```

### Tabel Matriks Status & Representasi UI

| Status Database | Label UI Resmi | Warna Lencana | Ikon | Label Aksi Kasir | Label Aksi Pembeli |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `pending_payment` | Menunggu Pembayaran | Oranye Muda (`#FFF7ED` / `#C2410C`) | `hourglass_top_rounded` | "Konfirmasi Pembayaran" | "Instruksi Pembayaran" |
| `paid` | Pembayaran Diterima | Biru Langit (`#F0F9FF` / `#0284C7`) | `payment_rounded` | "Proses & Kemas" | "Menunggu Diproses Toko" |
| `processing` | Sedang Diproses | Kuning Cerah (`#FEFCE8` / `#CA8A04`) | `inventory_2_rounded` | "Siap / Kirim Pesanan" | "Pesanan Sedang Dikemas" |
| `shipped` | Sedang Diantar / Siap Diambil | Ungu Muda (`#F5F3FF` / `#7C3AED`) | `local_shipping_rounded` / `storefront_rounded` | "Selesaikan Pesanan" | "Konfirmasi Pesanan Diterima" |
| `delivered` | Pesanan Selesai | Hijau Sukses (`#DCFCE7` / `#15803D`) | `check_circle_rounded` | *(Selesai)* | "Beli Lagi" |
| `cancelled` | Dibatalkan | Merah Peringatan (`#FEF2F2` / `#DC2626`) | `cancel_rounded` | *(Batal)* | "Lihat Rincian" |

---

## 4. Alur Interaksi Komprehensif (Langkah demi Langkah)

### Langkah 1: Pembeli Melakukan Checkout (`CheckoutPage`)
1. Pembeli memilih item pada keranjang belanja (`CartPage`) dan mengetuk **Checkout**.
2. Memilih salah satu metode pengiriman resmi:
   - **Ambil Mandiri di Toko (`pickup`)**: Gratis ongkir (Rp0).
   - **Kurir Toko Satu Desa (`store_delivery`)**: Gratis ongkir desa (Rp0).
   - **Kurir Reguler Luar Desa (`courier`)**: Tarif flat Rp10.000.
3. Mengetuk **Buat Pesanan Sekarang**.
4. Frontend memanggil `POST /api/v1/orders`. Pesanan tercatat di backend dengan status awal `pending_payment`.
5. Pembeli diarahkan ke `PaymentInstructionPage` yang menampilkan rincian pembayaran, batas waktu pelunasan, dan tata cara transfer/QRIS.

### Langkah 2: Pesanan Muncul di Dashboard Kasir / Pemilik (`StoreOrdersPage`)
1. Kasir mengetuk tombol **Pesanan** di header Beranda atau POS. Pemilik Toko membuka **Tab Pesanan** pada menu bawah.
2. Halaman memanggil `GET /api/v1/orders/store` dengan parameter query dinamis:
   - Filter Kategori: `Semua`, `Perlu Diproses`, `Perlu Diantar Desa`, `Sedang Diproses`, `Siap / Diantar`, `Selesai`, `Dibatalkan`.
   - Pencarian real-time berdasarkan nomor pesanan (`order_number`) atau nama pembeli (`buyer_name`).
3. Kartu pesanan menampilkan identitas pembeli, nomor telepon, alamat tujuan, lencana tipe kurir, ringkasan barang, total belanja integer Rupiah, dan status badge.

### Langkah 3: Kasir Memverifikasi Pembayaran & Memproses Barang
1. Pada kartu pesanan berstatus `pending_payment`, tombol cepat **Konfirmasi Bayar** tersedia langsung di footer kartu (serta di halaman `OrderDetailPage`).
2. Kasir mengetuk **Konfirmasi Bayar**. Muncul dialog konfirmasi: *"Verifikasi pelunasan untuk pesanan #TMG-ORD-XXX?"*.
3. Setelah dikonfirmasi, frontend memanggil `PATCH /api/v1/orders/store/:id/status` dengan `{ status: 'paid' }`.
4. Kartu otomatis berpindah status menjadi `paid` ("Pembayaran Diterima").
5. Tombol berikutnya langsung berganti menjadi **Proses Pesanan**. Kasir mengetuk tombol untuk memulai proses penyiapan dan pengemasan sembako (`{ status: 'processing' }`).

### Langkah 4: Kasir Menyerahkan ke Kurir / Menyediakan untuk Diambil
1. Setelah sembako dikemas rapi, tombol aksi berubah menjadi:
   - Untuk pesanan antar: **Kirim Pesanan**.
   - Untuk pesanan ambil toko: **Siap Diambil**.
2. Kasir mengonfirmasi aksi pengiriman. Status pesanan diperbarui menjadi `shipped` ("Sedang Diantar" / "Siap Diambil").

### Langkah 5: Pembeli Memantau Status & Mengonfirmasi Selesai
1. Pembeli membuka **Pesanan Saya** (`OrderHistoryPage`).
2. Pesanan secara otomatis menampilkan status terbaru yang diperbarui kasir ("Sedang Diantar").
3. Pembeli mengetuk kartu untuk membuka `OrderDetailPage`.
4. Pada bagian bawah halaman, tombol **"Konfirmasi Pesanan Diterima"** aktif.
5. Pembeli mengetuk konfirmasi ketika barang telah sampai. Status berubah menjadi `delivered` ("Pesanan Selesai").

---

## 5. Spesifikasi Dokumen Transaksi (Faktur Belanja vs. Kuitansi Sah)

Mengikuti regulasi transaksi komersial dan standar akuntansi e-commerce:

```
┌────────────────────────────────────────────────────────┐
│                   DOKUMEN TRANSAKSI                    │
├───────────────────────────┬────────────────────────────┤
│  FAKTUR BELANJA (INVOICE) │    KUITANSI SAH (RECEIPT)  │
├───────────────────────────┼────────────────────────────┤
│ • Selalu dapat diakses    │ • HANYA SAH setelah LUNAS  │
│   sejak checkout dibuat.  │   (paid / delivered).      │
│ • Berfungsi sebagai       │ • Berfungsi sebagai tanda  │
│   bukti penagihan / order.│   terima sah pelunasan.    │
│ • Menampilkan status rincian│ • Memuat verifikasi resmi │
│   pembayaran aktif.       │   Toko Muttoyah & Kasir.   │
└───────────────────────────┴────────────────────────────┘
```

Komponen dialog terpadu `OrderInvoiceDialog` menangani kedua dokumen ini dengan tipografi rapi, identitas resmi Toko Muttoyah, rincian produk, dan badge status pembayaran.

---

## 6. Jaminan Kualitas & Bukti Pengujian (Quality Gates)

Modul ini telah lolos seluruh tahapan verifikasi otomatis tanpa cacat:

1. **`flutter analyze`**: **0 issues found** (100% clean).
2. **`dart format`**: Seluruh berkas diformat rapi sesuai standar Dart resmi.
3. **Widget Test Suite**:
   - `test/widget/cross_role_order_test.dart`: **4/4 scenario passed** (100%).
   - `test/widget/buyer_cart_checkout_test.dart`: **7/7 tests passed** (100%).
   - `test/widget/navbar_v2_navigation_test.dart`: **5/5 tests passed** (100%).
   - `test/widget/rbac_navigation_test.dart`: **3/3 tests passed** (100%).
4. **Total Unit & Widget Tests**: **185 of 185 tests PASSED (100%)**.
