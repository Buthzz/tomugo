# Tautan Desain Figma Tomugo

Dokumentasi tautan desain Figma resmi untuk antarmuka aplikasi mobile Tomugo (**HAJJAH MUTTOYAH UMKM**).

- **Tautan Berkas Desain Figma**: [HAJJAH MUTTOYAH UMKM (Figma Dev Mode)](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM)
- **PIC UI/UX Designer**: Zakaria Mujur Prasetyo (`@ZekkCode`)

---

## 1. Modul Owner / Pemilik (`04 | Owner`) - Tiket PPL-05
Pemilik dapat mengelola inventaris produk, harga jual, harga beli, dan akun kasir toko:

| No | Nama Layar / Frame | Node ID Figma | Tautan Langsung |
| --- | --- | --- | --- |
| 1 | `04 — Barang & Stok mobile` | `node-id=50-331` | [Buka Frame 50-331](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-331&m=dev) |
| 2 | `04 — Barang & Stok seluler` | `node-id=50-575` | [Buka Frame 50-575](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-575&m=dev) |
| 3 | `04 — Barang & Stok tablet` | `node-id=50-779` | [Buka Frame 50-779](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-779&m=dev) |
| 4 | `04 — Tambah barang` | `node-id=50-303` | [Buka Frame 50-303](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-303&m=dev) |
| 5 | `04 — Ubah barang (Mobile)` | `node-id=50-269` | [Buka Frame 50-269](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-269&m=dev) |
| 6 | `04 — Keadaan barang dan akun kasir` | `node-id=50-167` | [Buka Frame 50-167](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-167&m=dev) |
| 7 | `04 — Ringkasan pemilik` | `node-id=50-196` | [Buka Frame 50-196](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-196&m=dev) |
| 8 | `04 — Laporan pemilik` | `node-id=50-215` | [Buka Frame 50-215](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-215&m=dev) |
| 9 | `04 — Pengaturan akun kasir` | `node-id=50-242` | [Buka Frame 50-242](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-242&m=dev) |
| 10 | `04 — Buat akun kasir` | `node-id=50-257` | [Buka Frame 50-257](https://www.figma.com/design/EuWpTE16codojwXlThUwHK/HAJJAH-MUTTOYAH-UMKM?node-id=50-257&m=dev) |

---

## 2. Modul Autentikasi (`03 | Autentikasi`) - Tiket TMG-16 & TMG-18
- `03 | Entrace Terang`: Splash screen dan sambutan
- `03 | Onboarding Toko Terang` & `Onboarding Belanja Terang`: Layar edukasi pengguna
- `03 | Masuk seluler`: Formulir masuk nomor ponsel
- `03 | Daftar pembeli`: Formulir pendaftaran akun pembeli
- `03 — Keadaan autentikasi`: State validasi kode OTP dan kesalahan kredensial

---

## 3. Modul Pemesanan Online, Keranjang & Checkout (`05 | Pemesanan Online`) - Tiket TMG-118 & TMG-54
Desain mobile-first untuk alur pemesanan online konsumen, integrasi pembayaran Duitku, dan kurir toko:

| No | Nama Layar / Frame | Dokumen Spesifikasi | Cakupan Desain | Status |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `05 — 01 Katalog ke Keranjang` | [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-01-05--01-katalog-ke-keranjang-buyer-home) | Card produk, tombol `+ Keranjang`, cart count badge | **Live / Siap** |
| 2 | `05 — 02 Keranjang Terisi` | [specs-tmg-118-cart-checkout.md](specs-tmg-118-cart-checkout.md#32-frame-02-keranjang-terisi-cart-populated-state) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-02-05--02-keranjang-terisi-cart-populated) | Foto WebP, stepper qty, batas stok, bar alamat, total belanja | **Desain Siap** |
| 3 | `05 — 03 Keranjang Kosong` | [specs-tmg-118-cart-checkout.md](specs-tmg-118-cart-checkout.md#31-frame-01-keranjang-kosong-cart-empty-state) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-03-05--03-keranjang-kosong-cart-empty-state) | Ilustrasi keranjang kosong, CTA 'Mulai Belanja Sekarang' | **Desain Siap** |
| 4 | `05 — 04 Checkout & Ringkasan` | [specs-tmg-118-cart-checkout.md](specs-tmg-118-cart-checkout.md#33-frame-03-ringkasan-checkout-checkout-page) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-04-05--04-checkout--ringkasan-pesanan) | Detail penerima, cara penerimaan, rincian biaya, metode bayar | **Desain Siap** |
| 5 | `05 — 05 Metode Pembayaran` | [specs-tmg-118-payment-method.md](specs-tmg-118-payment-method.md) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-05-05--05-metode-pembayaran-qris--va-duitku-sandbox) | QRIS Dinamis & Virtual Account (Duitku Sandbox), instruksi bayar, state transaksi | **Desain Siap** |
| 6 | `05 — 06 Status & Lacak Pesanan` | [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-06-05--06-status--pelacakan-pesanan-order-tracking) | State machine pelacakan pesanan, estimasi waktu | **Desain Siap** |
| 7 | `05 — 07 Riwayat Pesanan` | [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-07-05--07-riwayat-pesanan-pembeli-order-history) | Tab filter status pesanan, kartu ringkasan | **Desain Siap** |
| 8 | `05 — 08 Cara Menerima & Alamat` | [specs-tmg-118-delivery-address.md](specs-tmg-118-delivery-address.md) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-08-05--08-opsi-pengiriman--jangkauan-desa-q20) | Tab Diantar & Ambil di Toko, Daftar Alamat, Tambah/Ubah Alamat, Toko Muttoyah | **Desain Siap** |
| 9 | `05 — 09 Daftar Perlu Diantar` | [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-09-05--09-daftar-perlu-diantar-kasirpengantar-toko) | Antarmuka Kasir/Pengantar Toko (SRS Q20) | **Desain Siap** |
| 10 | `05 — 10 Keadaan Khusus (Edge)` | [specs-tmg-118-delivery-address.md](specs-tmg-118-delivery-address.md#35-frame-05-05--08e-keadaan-khusus--galat-edge-states) / [specs-tmg-118-online-ordering.md](specs-tmg-118-online-ordering.md#frame-10-05--10-keadaan-khusus--galat-edge-states) | Empty state alamat, error memuat, shimmer loading | **Desain Siap** |
