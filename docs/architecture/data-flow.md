# Alur Data Sistem (Data Flow Diagram) - Tomugo

Dokumen ini memuat rancangan Alur Data (**Data Flow Diagram / DFD**) untuk aplikasi **Tomugo (Toko Kelontong Modern)** yang memetakan pertukaran data antara entitas eksternal, proses bisnis, dan penyimpanan data terpusat PostgreSQL v18.

- **Penanggung Jawab (System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Status Siklus Sprint**: Sprint 1 (Fondasi Sistem)

---

## 1. DFD Level 0: Diagram Konteks (Context Diagram)

Diagram Konteks menggambarkan batasan sistem Tomugo secara global dengan entitas eksternal: **Owner Toko**, **Kasir POS**, **Pembeli Online**, dan layanan eksternal **Google OAuth Server** serta **Cloudflare R2 Object Storage**.

```mermaid
flowchart TD
    subgraph Eksternal ["Entitas Eksternal"]
        OWNER["Pemilik Toko (Owner)"]
        KASIR["Kasir Toko (Kasir)"]
        PEMBELI["Pelanggan (Pembeli)"]
        GOOGLE["Google OAuth 2.0 Server"]
        R2["Cloudflare R2 Storage"]
    end

    SYS(("Sistem Terpusat Tomugo\n(Backend Go & DB PostgreSQL)"))

    %% Alur Owner
    OWNER -->|Google ID Token, Data Produk, Kebijakan Harga| SYS
    SYS -->|Profil Akun, Laporan Transaksi, Peringatan Stok Rendah| OWNER

    %% Alur Kasir
    KASIR -->|Google ID Token, Input Belanja Kasir, Nominal Bayar| SYS
    SYS -->|Struk Belanja POS, Hitungan Kembalian Otomatis| KASIR

    %% Alur Pembeli
    PEMBELI -->|Google ID Token, Keranjang Checkout, Alamat Kirim| SYS
    SYS -->|Katalog Produk Aktif, Nomor Pesanan, Riwayat Belanja| PEMBELI

    %% External
    SYS -->|Verifikasi Token ID Google| GOOGLE
    GOOGLE -->|Klaim Pengguna (Email, Nama, Foto)| SYS

    SYS -->|Upload Gambar Produk / Presigned URL| R2
    R2 -->|URL Gambar CDN| SYS
```

---

## 2. DFD Level 1: Dekomposisi Proses Bisnis

```mermaid
flowchart TD
    %% Entitas
    OWNER["Owner"]
    KASIR["Kasir"]
    PEMBELI["Pembeli"]

    %% Data Stores
    D1[("D1: users")]
    D2[("D2: sessions")]
    D3[("D3: products")]
    D4[("D4: stock_movements")]
    D5[("D5: transactions")]
    D6[("D6: orders")]

    %% Proses 1: Auth
    subgraph P1 ["1.0 Autentikasi & Otorisasi"]
        P1_AUTH["1.1 Verifikasi Google OAuth\n& Terbitan JWT"]
    end
    OWNER -->|Google ID Token| P1_AUTH
    KASIR -->|Google ID Token| P1_AUTH
    PEMBELI -->|Google ID Token| P1_AUTH
    P1_AUTH <-->|Simpan/Baca Data Pengguna| D1
    P1_AUTH <-->|Simpan Refresh Token Sesi| D2
    P1_AUTH -->|JWT Access & Refresh Token| OWNER
    P1_AUTH -->|JWT Access & Refresh Token| KASIR
    P1_AUTH -->|JWT Access & Refresh Token| PEMBELI

    %% Proses 2: Produk & Stok
    subgraph P2 ["2.0 Manajemen Katalog & Inventaris"]
        P2_PROD["2.1 Kelola Barang & Stok"]
        P2_ALERT["2.2 Peringatan Stok Minimum"]
    end
    OWNER -->|Input/Edit/Hapus Barang| P2_PROD
    P2_PROD <-->|Pencatatan Master Barang| D3
    P2_PROD -->|Catat Mutasi Penyesuaian| D4
    D3 -->|Evaluasi Sisa Stok| P2_ALERT
    P2_ALERT -->|Notifikasi Restock| OWNER

    %% Proses 3: Kasir POS
    subgraph P3 ["3.0 Transaksi Kasir POS"]
        P3_POS["3.1 Proses Belanja Kasir & Hitung Kembalian"]
    end
    KASIR -->|Scan Barang & Nominal Uang| P3_POS
    P3_POS <-->|Baca Harga Satuan & Cek Stok| D3
    P3_POS -->|Simpan Struk Transaksi & Item| D5
    P3_POS -->|Potong Stok Fisik & Catat Mutasi Out| D4
    P3_POS -->|Cetak Nota Belanja & Kembalian| KASIR

    %% Proses 4: Pemesanan Online
    subgraph P4 ["4.0 Pemesanan & Checkout Online"]
        P4_ORD["4.1 Pesan Barang & Status Pengiriman"]
    end
    PEMBELI -->|Pilih Barang & Alamat Checkout| P4_ORD
    P4_ORD <-->|Baca Katalog Produk Aktif| D3
    P4_ORD -->|Simpan Data Order & Order Items| D6
    P4_ORD -->|Reservasi / Potong Stok Pesanan| D4
    P4_ORD -->|Konfirmasi Nomor Order & Riwayat| PEMBELI
```

---

## 3. Kamus Alur Data (Data Flow Dictionary)

1. **Google ID Token**: Kredensial JWT bertanda tangan digital dari Google Identity Service yang dikirimkan aplikasi mobile untuk membuktikan keaslian akun Google pengguna.
2. **Katalog Produk Aktif**: Paket data barang (`id`, `name`, `sell_price`, `stock`, `unit`, `image_url`) yang memiliki atribut `is_active = true`.
3. **Transaksi POS**: Paket data pembayaran tunai/non-tunai di kasir (`code`, `cashier_id`, `total_amount`, `paid_amount`, `change_amount`, `items`).
4. **Mutasi Stok (Stock Movement)**: Rekaman audit perubahan kuantitas fisik (`product_id`, `type: in|out|adjustment`, `quantity`, `reference_id`).
5. **Pesanan Online**: Data checkout belanja pembeli (`order_number`, `buyer_id`, `shipping_address`, `delivery_type`, `total_amount`).
