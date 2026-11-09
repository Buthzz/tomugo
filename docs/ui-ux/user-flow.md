# Alur Pengguna (User Flow) Tomugo

Dokumentasi diagram interaksi dan alur navigasi pengguna untuk aplikasi Tomugo.

---

## 1. Alur Manajemen Data Barang Pemilik (Tiket PPL-05)

Diagram alur penambahan, perubahan, dan penghapusan produk oleh Owner toko:

```mermaid
flowchart TD
    Start([Buka Tab Barang & Stok]) --> ViewList[Lihat Daftar Produk & Stok]
    
    %% Alur Pencarian & Filter
    ViewList --> Search{Pencarian / Filter?}
    Search -->|Filter Kategori| FilterAction[Pilih Semua / Menipis ≤ 5 / Habis]
    Search -->|Cari Kata Kunci| SearchAction[Ketik Nama Barang]
    FilterAction --> DisplayFiltered[Tampilkan Produk yang Cocok]
    SearchAction --> CheckFound{Barang Ada?}
    CheckFound -->|Ya| DisplayFiltered
    CheckFound -->|Tidak| EmptyState[Tampilkan 'Barang Tidak Ditemukan' & Tombol Reset]
    EmptyState -->|Reset| ViewList

    %% Alur Tambah Barang
    ViewList --> ClickAdd[Klik Tombol '+ Tambah']
    ClickAdd --> InputForm[Isi Form: Nama, Satuan, Harga Jual, Harga Beli, Stok]
    InputForm --> ValidateAdd{Form Valid?}
    ValidateAdd -->|Tidak| ShowError[Tampilkan Pesan Validasi]
    ShowError --> InputForm
    ValidateAdd -->|Ya| SaveAdd[Simpan ke Inventaris]
    SaveAdd --> NotifySync[Sinkronisasi Otomatis ke Kasir & Katalog]
    NotifySync --> ViewList

    %% Alur Ubah Barang
    ViewList --> ClickEdit[Klik Tombol 'Ubah' pada Kartu Barang]
    ClickEdit --> EditForm[Edit Nilai Harga Jual, Harga Beli, atau Stok]
    EditForm --> SaveEdit[Klik 'Simpan Perubahan']
    SaveEdit --> BannerSaved[Tampilkan Banner 'Perubahan Tersimpan']
    BannerSaved --> NotifySync

    %% Alur Hapus Barang
    ViewList --> ClickDelete[Klik Tombol 'Hapus' pada Kartu Barang]
    ClickDelete --> ConfirmDialog[Modal: 'Hapus barang ini?']
    ConfirmDialog --> Choice{Konfirmasi Hapus?}
    Choice -->|Batal| ViewList
    Choice -->|Hapus| ExecuteDelete[Hapus dari Inventaris & Sembunyikan dari Kasir]
    ExecuteDelete --> ViewList
```

---

## 2. Alur Navigasi Utama Pemilik (Owner Navigation)

Aplikasi menyediakan 6 tab navigasi cepat untuk pemilik toko UMKM:
1. **Ringkasan:** Dashboard omzet harian, transaksi selesai, dan peringatan stok menipis.
2. **Kasir:** Point of Sale (POS) langsung terhubung dengan data produk terkini.
3. **Barang:** Pengelolaan katalog produk, harga modal, harga jual, dan stok (PPL-05).
4. **Pesanan:** Monitoring pesanan yang masuk dari pembeli.
5. **Laporan:** Analisis pendapatan, harga pokok penjualan (HPP), dan laba kotor.
6. **Pengaturan:** Manajemen akun kasir dan informasi profil toko.
