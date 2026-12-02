# Naskah Uji Penerimaan Pengguna (UAT) & Lembar Observasi — TOMUGO

- **Kode Tiket Jira**: `TMG-116` (Persiapan sesi UAT `TMG-86`)
- **Penanggung Jawab (Product Owner & System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Target Pengguna Uji**: Pemilik Toko Muttoyah & Perwakilan Kasir
- **Lingkungan Uji**: Aplikasi Android TOMUGO (terhubung ke server produksi `https://api-tomugo.zenx.my.id` & Duitku Sandbox)
- **Bahasa Naskah**: Bahasa Indonesia sederhana agar mudah dipraktikkan langsung oleh pemilik toko (mengacu pada hasil wawancara `Q22` dan prioritas alur `Q23`).

---

## 1. Tujuan & Aturan Pelaksanaan UAT

1. Memastikan seluruh fitur utama (`TMG-10` s.d. `TMG-84`) berjalan sesuai kebutuhan nyata operasional **Toko Muttoyah**.
2. Memverifikasi bahwa **Pemilik Toko dapat menjalankan transaksi dan pengelolaan toko secara mandiri** tanpa kebingungan istilah teknis (`TMG-20`).
3. Sebelum dibawa ke pemilik toko (30 Nov – 1 Des), seluruh skenario pada naskah ini **wajib dicoba sekali oleh tim internal** (*dry-run*).
4. Selama sesi bersama pemilik toko:
   - Tim **tidak membantu menekan tombol** terlebih dahulu; biarkan pemilik toko mencoba membaca dan menekan menu sendiri.
   - Catat setiap kendala, salah tekan, atau komentar pemilik toko pada **Lembar Observasi** di Bagian 4.

---

## 2. Persiapan Akun & Data Uji

Siapkan perangkat dan akun berikut sebelum sesi dimulai:

| Peran | Perangkat | Akun Login (Google Sign-In) | Data Uji yang Disiapkan |
| :--- | :--- | :--- | :--- |
| **Pemilik (Owner)** | Tablet / HP Android Toko | Akun Google Pemilik (terdaftar role `pemilik`) | • 10+ produk sembako nyata toko (beras, minyak, gula, mi instan, telur)<br>• 1 produk dengan stok di bawah batas minimum (untuk cek peringatan restock) |
| **Kasir** | Tablet Kasir + Printer Bluetooth Thermal | Akun Google Kasir (terdaftar role `kasir`) | • Kertas thermal 58mm/80mm terpasang & Bluetooth aktif<br>• Uang tunai simulasi (misal Rp 50.000 / Rp 100.000) |
| **Pembeli** | HP Android Penguji | Akun Google Pembeli (terdaftar role `pembeli`) | • Alamat uji dalam desa yang sama ($\le$ 3 km dari toko)<br>• Aplikasi simulator/QRIS Duitku Sandbox siap pakai |

*(Catatan: Tidak ada kredensial atau kata sandi rahasia yang ditulis di dokumen ini; akun uji menggunakan akun Google aktif masing-masing peserta.)*

---

## 3. Skenario Uji Penerimaan (Disusun Berdasarkan Prioritas Pemilik — Q23)

### Bagian A: Alur Kasir POS & Cetak Nota *(Prioritas 1 — `TMG-38` s.d. `TMG-43`)*

| ID Skenario | Acuan Story | Langkah Sederhana untuk Pengguna | Hasil yang Diharapkan (Kriteria Lulus) |
| :--- | :---: | :--- | :--- |
| **UAT-01** | `TMG-38`<br>`TMG-39` | **Transaksi Kasir & Kembalian Otomatis**<br>1. Buka menu **Kasir**.<br>2. Pilih 2 jenis barang (misal Beras 1 pcs & Minyak Goreng 1 pcs).<br>3. Masukkan nominal uang diterima pembeli (misal pilih tombol cepat **Rp 100.000**).<br>4. Tekan tombol **Bayar / Selesai**. | • Total belanja dan uang kembalian muncul otomatis dengan tepat (tanpa salah hitung desimal).<br>• Jika uang kurang dari total, sistem menolak transaksi dengan pesan jelas dalam Bahasa Indonesia. |
| **UAT-02** | `TMG-42` | **Cetak Nota Struk Belanja**<br>1. Setelah transaksi `UAT-01` selesai, lihat tampilan nota di layar.<br>2. Tekan **Cetak Struk** ke printer Bluetooth (atau **Simpan PDF**). | • Nota menampilkan nama toko **"TOKO MUTTOYAH"**, daftar barang, total, bayar, dan kembalian.<br>• Struk tercetak rapi di printer thermal atau tersimpan sebagai PDF. |

---

### Bagian B: Alur Barang, Stok Atomik & Peringatan Restock *(Prioritas 2 — `TMG-23`, `TMG-32`, `TMG-33`, `TMG-36`)*

| ID Skenario | Acuan Story | Langkah Sederhana untuk Pengguna | Hasil yang Diharapkan (Kriteria Lulus) |
| :--- | :---: | :--- | :--- |
| **UAT-03** | `TMG-23` | **Tambah & Ubah Barang Toko**<br>1. Masuk sebagai **Pemilik**, buka menu **Barang & Stok**.<br>2. Tekan **Tambah Barang**, isi nama barang uji, harga beli, harga jual, stok awal, batas minimum stok, dan foto barang.<br>3. Simpan, lalu coba ubah harga jual barang tersebut. | • Barang baru tampil di daftar barang beserta fotonya.<br>• Perubahan harga langsung tersimpan dan muncul di kasir maupun katalog pembeli. |
| **UAT-04** | `TMG-32`<br>`TMG-33` | **Stok Berkurang Otomatis & Anti-Minus**<br>1. Cek sisa stok barang yang baru saja dibeli pada `UAT-01`.<br>2. Coba lakukan transaksi kasir dengan jumlah melebihi sisa stok yang ada.<br>3. Lakukan penambahan stok masuk (*restock*) untuk barang tersebut. | • Sisa stok otomatis berkurang sesuai jumlah yang terjual dan tercatat di **Riwayat Mutasi**.<br>• Sistem menolak penjualan jika stok tidak mencukupi (stok tidak pernah menjadi minus).<br>• Penambahan stok masuk menambah jumlah stok dan tercatat di riwayat. |
| **UAT-05** | `TMG-36` | **Peringatan Stok Hampir Habis**<br>1. Buka halaman utama **Ringkasan Pemilik**.<br>2. Lihat bagian peringatan stok menipis (*Segera Restock*). | • Barang yang stoknya $\le$ batas minimum langsung muncul di daftar peringatan agar pemilik tahu barang apa yang harus segera dibeli ulang. |

---

### Bagian C: Alur Pemesanan Online, Pengiriman & Pembayaran *(Prioritas 3 & 4 — `TMG-44` s.d. `TMG-77`)*

| ID Skenario | Acuan Story | Langkah Sederhana untuk Pengguna | Hasil yang Diharapkan (Kriteria Lulus) |
| :--- | :---: | :--- | :--- |
| **UAT-06** | `TMG-44` | **Melihat Katalog Barang dari Rumah**<br>1. Buka aplikasi sebagai **Pembeli** (sebelum/tanpa login).<br>2. Cari nama barang sembako di kolom pencarian. | • Harga jual dan status ketersediaan barang (*Tersedia* / *Habis*) terlihat jelas tanpa harus login dulu.<br>• Harga modal toko tidak ditampilkan ke pembeli. |
| **UAT-07** | `TMG-54`, `TMG-58`<br>`TMG-59` | **Keranjang Belanja & Checkout**<br>1. Login dengan akun Google Pembeli.<br>2. Masukkan 2 barang ke **Keranjang**, atur jumlahnya, lalu tekan **Pesan / Checkout**. | • Pembeli dapat membuat pesanan dan melihat daftar pesanan serta statusnya (*Menunggu Pembayaran*, *Diproses*, *Dikirim*, *Selesai*). |
| **UAT-08** | `TMG-59` s.d.<br>`TMG-63` | **Pembayaran Online Terverifikasi Otomatis**<br>1. Pada halaman pembayaran pesanan `UAT-07`, pilih metode **QRIS** atau **Virtual Account** (Duitku Sandbox).<br>2. Selesaikan pembayaran simulasi sandbox. | • Kode QRIS / nomor Virtual Account muncul.<br>• Setelah dibayar, status pesanan otomatis berubah menjadi **Sudah Dibayar** tanpa perlu konfirmasi manual kasir. |
| **UAT-09** | `TMG-73` s.d.<br>`TMG-77` | **Pengiriman Desa Gratis & Nomor Resi**<br>1. Saat checkout, coba pilih **Ambil di Toko** dan **Antar ke Rumah (Kurir Desa $\le$ 3 km)**.<br>2. Dari sisi Kasir/Pemilik, buka daftar pesanan online, proses pesanan, lalu masukkan status kirim/resi. | • Pengantaran kurir desa ($\le$ 3 km) dan ambil di toko bertarif **Rp 0**.<br>• Kasir dapat memproses pengiriman dan nomor resi/status pengantaran dapat dilihat oleh pembeli. |

---

### Bagian D: Login, Peran & Kemudahan Penggunaan *(Pondasi — `TMG-10` s.d. `TMG-20`)*

| ID Skenario | Acuan Story | Langkah Sederhana untuk Pengguna | Hasil yang Diharapkan (Kriteria Lulus) |
| :--- | :---: | :--- | :--- |
| **UAT-10** | `TMG-10`, `TMG-15`<br>`TMG-20`, `TMG-52` | **Masuk Sesuai Peran & Tampilan Sederhana**<br>1. Coba masuk menggunakan **Masuk dengan Google** sebagai Pemilik, Kasir, dan Pembeli.<br>2. Amati menu utama pada tampilan Pemilik dan Kasir. | • Data barang yang diubah Pemilik langsung sama dan sinkron di perangkat Kasir & Pembeli (`TMG-10`).<br>• Kasir tidak bisa membuka menu pengaturan Pemilik (`TMG-15`, `TMG-18`).<br>• Seluruh teks berbahasa Indonesia, tombol besar, menu utama ringkas ($\le$ 6 pilihan), dan Pemilik dapat menyelesaikan transaksi uji mandiri (`TMG-20`). |

---

### Bagian E: Laporan Penjualan, Laba & Produk Terlaris *(Analitik — `TMG-80` s.d. `TMG-84`)*

| ID Skenario | Acuan Story | Langkah Sederhana untuk Pengguna | Hasil yang Diharapkan (Kriteria Lulus) |
| :--- | :---: | :--- | :--- |
| **UAT-11** | `TMG-80`<br>`TMG-82` | **Laporan Penjualan & Laba**<br>1. Masuk sebagai **Pemilik**, buka menu **Laporan**.<br>2. Pilih periode **Harian**, **Mingguan**, dan **Bulanan**. | • Jumlah transaksi, total penjualan (kasir + online), dan laba kotor (penjualan minus modal) tampil sesuai transaksi uji yang baru dilakukan.<br>• Produk tanpa harga beli ditandai agar pemilik dapat melengkapinya. |
| **UAT-12** | `TMG-84` | **Daftar 5 Produk Terlaris**<br>1. Pada halaman Laporan/Ringkasan Pemilik, lihat bagian **Produk Terlaris**.<br>2. Ganti filter periode mingguan/bulanan. | • Menampilkan maksimal 5 produk dengan jumlah terjual terbanyak sesuai data transaksi. |

---

## 4. Lembar Observasi Uji Penerimaan (UAT)

**Tanggal Pelaksanaan**: `____ / ____ / 2026`  
**Nama Penguji (Mitra Toko)**: `___________________________`  
**Pendamping Tim**: `___________________________`

### 4.1. Tabel Hasil Skenario Uji

| ID Skenario | Nama Skenario | Status (Berhasil / Gagal) | Waktu / Kendala yang Ditemukan | Komentar Pemilik Toko |
| :---: | :--- | :---: | :--- | :--- |
| **UAT-01** | Transaksi Kasir & Kembalian | ☐ Berhasil / ☐ Gagal | | |
| **UAT-02** | Cetak Nota Struk Belanja | ☐ Berhasil / ☐ Gagal | | |
| **UAT-03** | Tambah & Ubah Barang Toko | ☐ Berhasil / ☐ Gagal | | |
| **UAT-04** | Stok Otomatis & Anti-Minus | ☐ Berhasil / ☐ Gagal | | |
| **UAT-05** | Peringatan Stok Hampir Habis | ☐ Berhasil / ☐ Gagal | | |
| **UAT-06** | Katalog Publik Pembeli | ☐ Berhasil / ☐ Gagal | | |
| **UAT-07** | Keranjang & Checkout Online | ☐ Berhasil / ☐ Gagal | | |
| **UAT-08** | Pembayaran Online Otomatis | ☐ Berhasil / ☐ Gagal | | |
| **UAT-09** | Pengiriman Desa & Resi | ☐ Berhasil / ☐ Gagal | | |
| **UAT-10** | Login Google, RBAC & Kemudahan | ☐ Berhasil / ☐ Gagal | | |
| **UAT-11** | Laporan Penjualan & Laba | ☐ Berhasil / ☐ Gagal | | |
| **UAT-12** | Daftar 5 Produk Terlaris | ☐ Berhasil / ☐ Gagal | | |

### 4.2. Catatan Triase Temuan (Bug vs Permintaan Baru)
- **Bug / Perbaikan Prioritas** *(dikerjakan tim dev sebelum rilis final `v1.0.0`)*:
  1. `...`
- **Permintaan di Luar Lingkup v1.0** *(dicatat ke backlog pasca-rilis)*:
  1. `...`

### 4.3. Persetujuan Hasil UAT (Untuk Lampiran SRS Appendix B/D)
- **Status Penerimaan Pemilik Toko**: ☐ Diterima Penuh / ☐ Diterima dengan Catatan Perbaikan / ☐ Ditolak
- **Nama & Persetujuan Pemilik Toko Muttoyah**: `___________________________`
- **Tanggal**: `____ / ____ / 2026`
