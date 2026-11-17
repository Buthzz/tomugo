# Dokumentasi & Koleksi REST API TOMUGO (Toko Muttoyah Go)

Direktori ini memuat spesifikasi kontrak OpenAPI 3.1 dan koleksi pengujian interaktif REST API untuk aplikasi **TOMUGO (Toko Muttoyah Go)**.

- **Status Siklus Proyek**: **Sprint 1 & Sprint 2 TELAH SELESAI (100% Done & Closed)**
- **Domain API Produksi**: `https://api-tomugo.zenx.my.id`
- **Domain Cloudflare R2**: `https://r2-tomugo.zenx.my.id`

---

## 📑 Dokumentasi API Interaktif: Scalar & Prioritas Latest OpenAPI 3.1

Dokumentasi API resmi TOMUGO menggunakan **[Scalar API Reference](https://github.com/scalar/scalar)** yang menyajikan spesifikasi kontrak **OpenAPI 3.1** termutakhir secara interaktif:

- **Antarmuka Interaktif Scalar UI**:
  - Lokal: `GET http://localhost:8080/docs` atau `GET http://localhost:8080/scalar`
  - Produksi: `GET https://api-tomugo.zenx.my.id/docs`
- **Spesifikasi Kontrak OpenAPI 3.1 Termutakhir**:
  - `GET /openapi.yaml`
  - `GET /api/v1/openapi.yaml`
  - `GET /docs/openapi.yaml`
- **Berkas Spesifikasi di Repositori**: [`docs/openapi.yaml`](../openapi.yaml) dan [`docs/api/openapi.yaml`](./openapi.yaml) (OpenAPI 3.1.0 standard).

---

## 🚀 Koleksi Pengujian API: Bruno (Menggantikan Postman)

Tim pengembang TOMUGO **resmi menggunakan [Bruno](https://www.usebruno.com/)** sebagai REST API Client resmi berbasis Bru Markup Language (`.bru`) standar industri:

### Keunggulan Bruno untuk Monorepo TOMUGO
1. **Penyimpanan Terintegrasi Git**: Seluruh endpoint tersimpan sebagai berkas teks deklaratif (`.bru`) yang di-version control langsung di Git.
2. **Offline-First & Privasi Terjaga**: Bebas biaya, tidak mewajibkan login akun cloud eksternal, dan aman dari kebocoran data rahasia.
3. **Review Perubahan via Pull Request**: Penambahan atau perubahan parameter endpoint dapat di-review secara transparan dalam diff PR GitHub.

### Struktur Koleksi Bruno Lengkap (`docs/api/bruno/`)

```text
docs/api/bruno/
├── bruno.json                                  # Konfigurasi root koleksi (TOMUGO)
├── environments/
│   ├── Local.bru                               # Variabel lokal: baseUrl http://localhost:8080
│   └── Production.bru                          # Variabel produksi: baseUrl https://api-tomugo.zenx.my.id
├── Health/
│   └── Health Check.bru                        # GET /health
├── Docs/
│   ├── 01 - Get Scalar Docs.bru                # GET /docs (Scalar API Reference)
│   └── 02 - Get OpenAPI Spec.bru               # GET /openapi.yaml
├── Auth (Only Google OAuth)/
│   ├── Google Login.bru                        # POST /api/v1/auth/google
│   ├── Refresh Token.bru                       # POST /api/v1/auth/refresh
│   └── Logout.bru                              # POST /api/v1/auth/logout
├── Users/
│   ├── Get Profile (Me).bru                    # GET /api/v1/users/me
│   └── Update Profile.bru                      # PATCH /api/v1/users/me
├── Store/
│   ├── 01 - Get Store Info.bru                 # GET /api/v1/store (Profil Toko Muttoyah Go)
│   ├── 02 - Update Store Info.bru              # PUT /api/v1/store (Khusus Owner)
│   └── 03 - Upload Store Logo.bru              # POST /api/v1/store/logo (Upload ke Cloudflare R2)
├── Cashiers/
│   ├── 01 - List Cashiers.bru                  # GET /api/v1/cashiers (Khusus Owner)
│   ├── 02 - Create Cashier.bru                 # POST /api/v1/cashiers (Khusus Owner)
│   ├── 03 - Update Cashier.bru                 # PUT /api/v1/cashiers/:id (Khusus Owner)
│   ├── 04 - Toggle Cashier Status.bru          # PATCH /api/v1/cashiers/:id/status (Khusus Owner)
│   └── 05 - Delete Cashier.bru                 # DELETE /api/v1/cashiers/:id (Khusus Owner)
├── Products/
│   ├── List Products (Semua Peran).bru         # GET /api/v1/products
│   ├── Get Product by ID (Semua Peran).bru     # GET /api/v1/products/:id
│   ├── Create Product (Khusus Owner).bru       # POST /api/v1/products
│   ├── Update Product (Khusus Owner).bru       # PUT /api/v1/products/:id
│   └── Delete Product (Khusus Owner).bru       # DELETE /api/v1/products/:id
├── Stock/
│   ├── 01 - Add Stock (Restock Owner).bru      # POST /api/v1/stocks/add
│   ├── 02 - Deduct Stock (Kasir POS).bru       # POST /api/v1/stocks/deduct
│   ├── 03 - Deduct Stock Overselling.bru       # POST /api/v1/stocks/deduct (Test 400 Ditolak)
│   ├── 04 - Adjust Stock Opname.bru            # POST /api/v1/stocks/adjust (Owner)
│   ├── 05 - Adjust Stock Kasir Forbidden.bru   # POST /api/v1/stocks/adjust (Test 403)
│   ├── 06 - Get Product Stock Movements.bru    # GET /api/v1/products/:id/movements
│   └── 07 - Concurrent Deduct Simulation.bru   # POST /api/v1/stocks/deduct (Race Condition Test)
└── Payment (Duitku Sandbox)/                   # Spike TMG-111 / ADR-006 (Testing Sandbox)
    ├── 01 - Duitku Inquiry First Call.bru      # POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry
    ├── 02 - Duitku Webhook Callback Sim.bru    # POST /api/v1/payments/duitku/callback
    └── 03 - Duitku Check Payment Status.bru    # POST https://sandbox.duitku.com/webapi/api/merchant/transactionStatus
```

---

## 🛠️ Panduan Penggunaan Bruno

1. **Buka Aplikasi Bruno**:
   ```bash
   flatpak run com.usebruno.Bruno
   ```
2. **Buka Koleksi**:
   - Klik **Open Collection** dan arahkan ke folder repositori: `docs/api/bruno`.
3. **Pilih Lingkungan (Environment)**:
   - Pilih **Local** (`baseUrl: http://localhost:8080`) atau **Production** (`baseUrl: https://api-tomugo.zenx.my.id`).
4. **Alur Uji Cepat**:
   - Jalankan `Health / Health Check` (harus HTTP 200).
   - Jalankan `Auth / Google Login` untuk memperoleh `accessToken` dan `refreshToken`.
   - Token otomatis tersimpan atau dapat disalin ke environment variable `accessToken`.
   - Uji endpoint terproteksi (`Users / Get Profile (Me)`, `Store / 01 - Get Store Info`, `Cashiers / 01 - List Cashiers`).
