# Alur Data Sistem (Data Flow Diagram) - TOMUGO (Toko Muttoyah Go)

Dokumen ini memuat rancangan Alur Data (**Data Flow Diagram / DFD**) untuk aplikasi **TOMUGO (Toko Muttoyah Go)** yang memetakan pertukaran data antara entitas eksternal, proses bisnis, dan penyimpanan data terpusat PostgreSQL v18.

- **Penanggung Jawab (System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Backend & Database Engineer**: Muhammad Fajar Nugroho (`@mfajarninforutm`)
- **Status Siklus Sprint**: **Sprint 1 & Sprint 2 TELAH SELESAI (100% Done & Closed)**

---

## 1. DFD Level 0: Diagram Konteks (Context Diagram)

Diagram Konteks menggambarkan batasan sistem TOMUGO secara global dengan entitas eksternal: **Pemilik Toko**, **Kasir POS**, **Pembeli Online**, dan layanan eksternal **Google OAuth Server**, **Duitku Sandbox**, serta **Cloudflare R2 Object Storage**.

```mermaid
flowchart TD
    subgraph Eksternal ["Entitas Eksternal"]
        OWNER["Pemilik Toko (Pemilik)"]
        KASIR["Kasir Toko (Kasir)"]
        PEMBELI["Pelanggan (Pembeli)"]
        GOOGLE["Google OAuth 2.0 Server"]
        R2["Cloudflare R2 Storage (r2-tomugo.zenx.my.id)"]
        DUITKU["Duitku Payment Gateway Sandbox"]
    end

    SYS(("Sistem Terpusat TOMUGO\n(Backend Go Fiber & DB PostgreSQL)"))

    %% Alur Pemilik
    OWNER -->|Google ID Token, Data Produk, Profil Toko, Akun Kasir| SYS
    SYS -->|Profil Akun, Laporan Transaksi, Peringatan Stok Rendah| OWNER

    %% Alur Kasir
    KASIR -->|Google ID Token, Input Belanja Kasir, Nominal Bayar| SYS
    SYS -->|Struk Belanja POS, Hitungan Kembalian Otomatis| KASIR

    %% Alur Pembeli
    PEMBELI -->|Google ID Token, Keranjang Checkout, Alamat Kirim| SYS
    SYS -->|Katalog Produk Aktif, Tagihan Bayar, Riwayat Pesanan| PEMBELI

    %% External
    SYS -->|Verifikasi Token ID Google| GOOGLE
    GOOGLE -->|Klaim Pengguna (Email, Nama, Foto)| SYS

    SYS -->|Upload Gambar Produk WebP & Logo Toko| R2
    R2 -->|URL Gambar CDN Publik| SYS

    SYS -->|Request Inquiry Tagihan v2| DUITKU
    DUITKU -->|Webhook Notifikasi Status Bayar MD5| SYS
```

---

## 2. DFD Level 1: Dekomposisi Proses Bisnis

```mermaid
flowchart TD
    %% Entitas
    OWNER["Pemilik"]
    KASIR["Kasir"]
    PEMBELI["Pembeli"]

    %% Data Stores
    D1[("D1: store_settings")]
    D2[("D2: users")]
    D3[("D3: sessions")]
    D4[("D4: products")]
    D5[("D5: stock_movements")]
    D6[("D6: transactions & items")]
    D7[("D7: orders & items")]

    %% Proses 1: Auth
    subgraph P1 ["1.0 Autentikasi & Otorisasi RBAC"]
        P1_AUTH["1.1 Verifikasi Google OAuth\n& Terbitan JWT"]
    end
    OWNER -->|Google ID Token| P1_AUTH
    KASIR -->|Google ID Token| P1_AUTH
    PEMBELI -->|Google ID Token| P1_AUTH
    P1_AUTH <-->|Simpan/Baca Data Pengguna| D2
    P1_AUTH <-->|Simpan Refresh Token Sesi| D3
    P1_AUTH -->|JWT Access & Refresh Token| OWNER
    P1_AUTH -->|JWT Access & Refresh Token| KASIR
    P1_AUTH -->|JWT Access & Refresh Token| PEMBELI

    %% Proses 2: Toko & Master Produk
    subgraph P2 ["2.0 Manajemen Toko, Katalog & Inventaris"]
        P2_STORE["2.1 Pengaturan Profil Toko"]
        P2_PROD["2.2 Kelola Barang & WebP R2"]
        P2_ALERT["2.3 Peringatan Stok Rule-Based"]
    end
    OWNER -->|Nama Toko, Alamat, Logo| P2_STORE
    P2_STORE <-->|Simpan Pengaturan Toko| D1
    OWNER -->|Input/Edit/Hapus Barang| P2_PROD
    P2_PROD <-->|Pencatatan Master Barang| D4
    P2_PROD -->|Catat Mutasi Penyesuaian| D5
    D4 -->|Evaluasi Sisa Stok| P2_ALERT
    P2_ALERT -->|Notifikasi Restock| OWNER

    %% Proses 3: Kasir POS
    subgraph P3 ["3.0 Transaksi Kasir POS"]
        P3_POS["3.1 Proses Belanja Kasir & Kembalian Integer Rupiah"]
    end
    KASIR -->|Pilih Barang & Nominal Uang| P3_POS
    P3_POS <-->|Baca Harga Satuan & Cek Stok| D4
    P3_POS -->|Simpan Struk Transaksi & Item| D6
    P3_POS -->|Potong Stok Fisik Atomik & Catat Mutasi Out| D5
    P3_POS -->|Cetak Struk Bluetooth & Kembalian| KASIR

    %% Proses 4: Pemesanan Online
    subgraph P4 ["4.0 Pemesanan & Checkout Online"]
        P4_CATALOG["4.1 Etalase Katalog Publik"]
        P4_ORDER["4.2 Keranjang & Checkout Pesanan"]
        P4_PAY["4.3 Gateway Pembayaran Duitku"]
    end
    PEMBELI -->|Jelajah Katalog Tanpa Login| P4_CATALOG
    P4_CATALOG <-->|Baca Produk Aktif & Stok| D4
    PEMBELI -->|Checkout Belanja Online| P4_ORDER
    P4_ORDER -->|Simpan Data Pesanan & Item| D7
    P4_ORDER -->|Minta Tagihan VA/QRIS| P4_PAY
    P4_PAY <-->|Simpan Ref Transaksi & Status Lunas| D7
    P4_ORDER -->|Nomor Pesanan & Status| PEMBELI
```
