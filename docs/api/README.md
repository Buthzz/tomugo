# Dokumentasi & Koleksi REST API Tomugo

Direktori ini memuat spesifikasi kontrak OpenAPI dan koleksi pengujian interaktif REST API untuk aplikasi **Tomugo**.

---

## 📑 Dokumentasi API Interaktif: Scalar & Prioritas Latest OpenAPI 3.1

Dokumentasi API resmi Tomugo menggunakan **[Scalar API Reference](https://github.com/scalar/scalar)** yang menyajikan spesifikasi kontrak **OpenAPI 3.1** termutakhir (*latest openapi*) secara interaktif.

- **Antarmuka Interaktif Scalar UI**:
  ```text
  GET http://localhost:8080/docs
  ```
- **Spesifikasi Kontrak OpenAPI 3.1 Termutakhir (Latest OpenAPI)**:
  ```text
  GET http://localhost:8080/api/v1/openapi.yaml
  GET http://localhost:8080/docs/openapi.yaml
  GET http://localhost:8080/openapi.yaml
  ```
  *Backend secara otomatis memindai dan memprioritaskan berkas spesifikasi `openapi.yaml` termutakhir berdasarkan waktu pembaruan terakhir (latest timestamp).*
- **Berkas Spesifikasi di Repositori**: [`docs/api/openapi.yaml`](./openapi.yaml) (OpenAPI 3.1.0 standard).

---

## 🚀 Koleksi Pengujian API: Bruno (Menggantikan Postman)

Tim pengembang Tomugo **resmi menggunakan [Bruno](https://www.usebruno.com/)** sebagai REST API Client resmi dan **tidak lagi menggunakan Postman**.

### Keunggulan Bruno untuk Monorepo Tomugo
1. **Penyimpanan Terintegrasi Git**: Seluruh endpoint tersimpan sebagai berkas teks biasa (`.bru`) yang di-version control langsung di Git.
2. **Offline-First & Privasi Terjaga**: Bebas biaya, tidak mewajibkan login akun cloud eksternal, dan aman dari kebocoran data staging/rahasia.
3. **Review Perubahan via Pull Request**: Penambahan atau perubahan parameter endpoint dapat di-review secara transparan dalam diff PR GitHub.

### Struktur Koleksi Bruno (`docs/api/bruno/`)

```text
docs/api/bruno/
├── bruno.json                                  # Konfigurasi root koleksi
├── environments/
│   └── Local.bru                               # Konfigurasi variabel baseUrl & token
├── Health/
│   └── Health Check.bru                        # GET /health
├── Auth (Only Google OAuth)/
│   ├── Google Login.bru                        # POST /api/v1/auth/google
│   ├── Refresh Token.bru                       # POST /api/v1/auth/refresh
│   └── Logout.bru                              # POST /api/v1/auth/logout
├── Users/
│   ├── Get Profile (Me).bru                    # GET /api/v1/users/me
│   └── Update Profile.bru                      # PATCH /api/v1/users/me
├── Products/
│   ├── List Products (Semua Peran).bru         # GET /api/v1/products
│   ├── Get Product by ID (Semua Peran).bru     # GET /api/v1/products/:id
│   ├── Create Product (Khusus Owner).bru       # POST /api/v1/products
│   ├── Update Product (Khusus Owner).bru       # PUT /api/v1/products/:id
│   └── Delete Product (Khusus Owner).bru       # DELETE /api/v1/products/:id
├── Stock/
│   ├── 01 - Add Stock (Restock Owner).bru      # POST /api/v1/stocks/add
│   ├── 02 - Deduct Stock (Kasir POS).bru       # POST /api/v1/stocks/deduct
│   ├── 03 - Deduct Stock Overselling.bru       # POST /api/v1/stocks/deduct (Test 400)
│   ├── 04 - Adjust Stock Opname.bru            # POST /api/v1/stocks/adjust (Owner)
│   ├── 05 - Adjust Stock Kasir Forbidden.bru   # POST /api/v1/stocks/adjust (Test 403)
│   ├── 06 - Get Product Stock Movements.bru    # GET /api/v1/products/:id/movements
│   └── 07 - Concurrent Deduct Simulation.bru   # POST /api/v1/stocks/deduct (Race Condition)
└── Payment (Duitku Sandbox)/                   # Spike TMG-111 / ADR-006 (Testing Sandbox)
    ├── 01 - Duitku Inquiry First Call.bru      # POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry
    ├── 02 - Duitku Webhook Callback Simulation.bru # POST /api/v1/payments/duitku/callback
    └── 03 - Duitku Check Payment Status.bru    # POST https://sandbox.duitku.com/webapi/api/merchant/transactionStatus
```

---

## 🛠️ Panduan Penggunaan Bruno

1. **Jalankan Aplikasi Bruno**:
   - Bruno sudah terpasang di sistem (Flatpak ID: `com.usebruno.Bruno`).
   - Dapat dibuka melalui application launcher sistem atau perintah:
     ```bash
     flatpak run com.usebruno.Bruno
     ```
2. **Buka Koleksi**:
   - Di antarmuka Bruno, klik **Open Collection**.
   - Pilih direktori repositori: `docs/api/bruno`.
3. **Pilih Lingkungan (Environment)**:
   - Pilih **Local** di dropdown pojok kanan atas aplikasi (`baseUrl: http://localhost:8080`).
4. **Alur Uji Cepat**:
   - Jalankan `Health / Health Check`.
   - Jalankan `Auth / Google Login` untuk memperoleh `accessToken` dan `refreshToken`.
   - Salin token ke environment variable `accessToken` di Bruno.
   - Uji endpoint yang dilindungi otorisasi (`Users / Get Profile (Me)`, `Products / Create Product`).
