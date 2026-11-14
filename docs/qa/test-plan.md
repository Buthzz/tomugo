# Rencana Pengujian Basis Data Terpusat (Test Plan) - Tomugo

- **Kode Tiket Jira**: `TMG-14` (Unit & Integration Testing - Basis Data Terpusat Toko)
- **User Story Induk**: `TMG-10` ([PPL-01] Data toko tersimpan terpusat dalam satu basis data)
- **Penanggung Jawab (PIC / QA System Analyst)**: Aslih Maulana Syadat (`@syadtt`)
- **Status Siklus Sprint**: Sprint 1 (Fondasi Sistem)
- **Target Basis Data**: PostgreSQL v18 (Driver `github.com/jackc/pgx/v5`)

---

## 1. Pendahuluan & Tujuan Pengujian

Pengujian basis data terpusat bertujuan untuk memastikan seluruh data toko (katalog produk, riwayat mutasi stok, transaksi kasir POS, dan pesanan online) tersimpan secara handal, aman, terpusat, dan konsisten dalam PostgreSQL v18. Pengujian memvalidasi bahwa sistem terbebas dari kehilangan data (*data loss*), integritas referensial terjaga (*referential integrity*), serta transaksi memenuhi kaidah **ACID** (*Atomicity, Consistency, Isolation, Durability*).

---

## 2. Lingkup Pengujian (Scope)

### 2.1. Termasuk dalam Pengujian (In-Scope)
1. **Pengujian Skema & Constraint (Unit Testing)**:
   - Validasi keberadaan tabel: `users`, `sessions`, `products`, `stock_movements`, `transactions`, `transaction_items`, `orders`, `order_items`.
   - Validasi constraint integritas: `PRIMARY KEY (UUID)`, `FOREIGN KEY`, `UNIQUE (google_id, email, code, order_number)`.
   - Validasi batasan nilai: `CHECK (sell_price >= 0)`, `CHECK (stock >= 0)`, `CHECK (quantity > 0)`.
   - Validasi enum PostgreSQL: `user_role`, `stock_movement_type`, `payment_method`, `transaction_status`, `order_status`.
2. **Pengujian Transaksional & Integrasi (Integration Testing)**:
   - Validasi *connection pool* `pgxpool.Pool` (akuisisi koneksi, konkurensi, idle connection, timeout handling).
   - Validasi atomisitas transaksi kasir: pembuatan struk transaksi + pemotongan stok barang + pencatatan kartu mutasi stok dalam satu blok transaksi database.
   - Validasi rollback transaksi jika terjadi galat (misal saldo tidak cukup atau stok tidak mencukupi) agar tidak timbul data parsial (*orphan records*).
   - Validasi persistensi data setelah container di-restart (kriteria penerimaan PPL-01 #2).
   - Validasi isolasi data multi-peran (Owner, Kasir, Pembeli) mengakses relasi yang sama (kriteria penerimaan PPL-01 #3).

### 2.2. Tidak Termasuk dalam Pengujian (Out-of-Scope)
- Pengujian antarmuka grafis Flutter (diuji tersendiri pada tiket `TMG-18` dan `TMG-23`).
- Pengujian live production gateway Duitku dan kurir Biteship (menggunakan mode Sandbox / Mode Testing).

---

## 3. Strategi & Pendekatan Pengujian

```mermaid
flowchart TD
    A["1. Unit Test Skema & Entity Model"] --> B["2. Integration Test pgx Connection Pool"]
    B --> C["3. Migration & Seeding Verification"]
    C --> D["4. Transaksional ACID & Mutasi Stok"]
    D --> E["5. Pengujian Persistensi & Restart"]
```

1. **Automated Unit Testing**:
   - Dijalankan via test suite Golang `testing` package pada lapisan entity model dan validator skema.
2. **Automated Integration Testing**:
   - Menjalankan koneksi langsung ke PostgreSQL instance terisolasi (`TEST_INTEGRATION_DB`), mengeksekusi operasi DML, mengecek assert, dan melakukan rollback / cleanup data uji.
3. **Continuous Integration (CI)**:
   - Terintegrasi dalam GitHub Actions workflow `.github/workflows/ci.yml` pada setiap pembuatan Pull Request ke branch `develop` dan `main`.

---

## 4. Lingkungan Pengujian (Test Environment)

| Komponen | Spesifikasi Lingkungan Uji | Keterangan |
| :--- | :--- | :--- |
| **Database Server** | PostgreSQL v18 (Alpine Container) | Port 5432, UTF-8 charset |
| **Driver Koneksi** | `jackc/pgx/v5` + `jackc/puddle/v2` | Driver native PostgreSQL berkinerja tinggi |
| **Database Uji** | `tomugo_test` | Terpisah dari database pengembangan (`tomugo_dev`) |
| **Tool Migrasi** | `golang-migrate` / Script SQL up/down | 000001 s.d. 000006 |
| **Runner Test** | Go 1.23+ runtime via GitHub Actions | `go test -v ./...` |

---

## 5. Kriteria Penerimaan & Definition of Done (DoD) Pengujian

1. **Kelulusan Eksekusi**: Seluruh skenario pengujian kritis (`PPL-01`) berstatus **Pass** (100%).
2. **Zero Inconsistency**: Tidak ada data stok negatif (`stock < 0`) yang berhasil tersimpan di tabel `products`.
3. **Atomic Consistency**: Jika pembuatan transaksi kasir gagal di tengah jalan, mutasi stok dan item transaksi wajib di-rollback secara utuh.
4. **Referential Safety**: Penghapusan data induk yang memiliki relasi aktif ditolak (`ON DELETE RESTRICT`) atau dibersihkan sesuai desain (`ON DELETE CASCADE` untuk sesi).
5. **CI Pipeline Hijau**: Seluruh test case terkompilasi dan lulus dalam pipeline GitHub Actions tanpa kegagalan.


---

## 6. Rencana Pengujian Modul Manajemen & Mutasi Stok (`TMG-35` / `PPL-06, PPL-07`)

### 6.1. Deskripsi & Tujuan
Pengujian modul manajemen stok bertujuan memastikan akurasi dan integritas data fisik barang dagangan toko kelontong Tomugo. Pengujian memvalidasi bahwa transaksi kasir memotong stok secara real-time dan otomatis (PPL-06), penambahan stok tercatat transparan (PPL-07), invariant stok non-negatif terlindungi dari race condition (bersama TMG-119), dan pembatasan hak akses berbasis peran (RBAC) diterapkan secara ketat.

### 6.2. Komponen Pengujian & Artefak
1. **Automated Unit Testing (`backend/test/unit/stock_test.go`)**:
   - Memvalidasi logika domain (`product.DeductStock`, `product.AddStock`, `product.HasSufficientStock`).
   - Memvalidasi skenario usecase service:
     - Mutasi barang masuk (restock) menambah stok.
     - Penjualan kasir POS mengurangi stok.
     - Penolakan transaksi saat kuantitas diminta melebihi sisa stok (`INSUFFICIENT_STOCK`).
     - Penolakan angka minus pada stok opname (`NEGATIVE_STOCK_DISALLOWED`).
     - Simulasi konkurensi pemotongan stok serentak dengan *mutex locking*.
2. **Automated Integration Testing (`backend/test/integration/stock_integration_test.go`)**:
   - Memvalidasi transaksi atomik pada PostgreSQL v18 (tabel `products` dan `stock_movements`).
   - Memverifikasi eksekusi rollback bila salah satu operasi mutasi gagal.
3. **Koleksi Pengujian API Bruno (`docs/api/bruno/Stock/`)**:
   - Menggunakan format `.bru` resmi (ADR-004) git-native menggantikan Postman JSON.
   - **Endpoint Teruji**:
     - `POST /api/v1/stocks/add`: Uji penambahan stok barang masuk oleh Owner.
     - `POST /api/v1/stocks/deduct`: Uji pemotongan stok transaksi POS oleh Kasir.
     - `POST /api/v1/stocks/deduct` (Overselling): Uji penolakan pemotongan berlebih (HTTP 400).
     - `GET /api/v1/products/:id/movements`: Verifikasi kronologi riwayat mutasi barang (Audit Trail).
     - `POST /api/v1/stocks/adjust` (RBAC): Uji penolakan akses Kasir pada fitur stok opname (HTTP 403).
     - `POST /api/v1/stocks/deduct` (Simulasi Konkurensi): Uji dua permintaan serentak untuk stok terakhir (bersama TMG-119).

### 6.3. Kriteria Selesai (Definition of Done) Tiket TMG-35
- [x] Koleksi Bruno tersimpan pada direktori resmi `docs/api/bruno/Stock/` sesuai ADR-004.
- [x] Rincian kasus uji tercatat lengkap di `docs/qa/test-cases.md` (TC-STK-001 s/d TC-STK-008).
- [x] Unit test dan integration test terkompilasi dan lulus tanpa regresi.
- [x] Penolakan stok negatif terbukti efektif pada level entitas domain, service, dan skema database.

---

## 7. Rencana Pengujian Gateway Pembayaran Online Duitku (`TMG-64`, `TMG-120` / `PPL-18, PPL-19, PPL-20`)

### 7.1. Deskripsi & Tujuan
Pengujian modul pembayaran daring bertujuan untuk memastikan transaksi non-tunai (QRIS dinamis & Virtual Account bank nasional) terhubung dengan andal ke Duitku Sandbox, tagihan dapat dibuat dengan data akurat (PPL-18), dan status pembayaran pesanan otomatis terverifikasi via notifikasi webhook aman (PPL-20 / TMG-120) tanpa kerentanan spoofing.

### 7.2. Komponen Pengujian & Artefak
1. **Automated Unit Testing (`backend/test/unit/payment_duitku_test.go`)**:
   - Memvalidasi formula kalkulasi MD5 Signature untuk pembuatan invoice Inquiry v2: `MD5(merchantCode + merchantOrderId + paymentAmount + apiKey)`.
   - Memvalidasi verifikasi MD5 Signature notifikasi webhook callback: `MD5(merchantCode + amount + merchantOrderId + apiKey)`.
   - Memvalidasi formula status transaksi: `MD5(merchantCode + merchantOrderId + apiKey)`.
   - Pengujian keamanan anti-tampering (menolak webhook dengan signature palsu atau merchant code tidak sah).
   - Pengujian idempotensi pemrosesan callback berulang.
2. **Koleksi Pengujian API Bruno (`docs/api/bruno/Payment (Duitku Sandbox)/`)**:
   - `01 - Duitku Inquiry First Call (Create Payment Sandbox).bru`
   - `02 - Duitku Webhook Callback Simulation.bru`
   - `03 - Duitku Check Payment Status.bru`
   - `04 - Backend Create Invoice (Inquiry API).bru`
   - `05 - Backend Check Payment Status.bru`
   - `06 - Backend Get Payment Methods.bru`
3. **Matriks Kasus Uji QA (`docs/qa/test-cases.md`)**:
   - `TC-PAY-001` s/d `TC-PAY-005` seluruhnya berstatus **Pass**.

### 7.3. Kriteria Selesai (Definition of Done) Tiket TMG-64 & TMG-120
- [x] Klien API Duitku v2 dan handler endpoint callback terintegrasi di backend Gin.
- [x] Signature MD5 terbukti deterministik dan divalidasi ketat pada setiap notifikasi webhook.
- [x] Endpoint callback merespons `HTTP 200 "OK"` sesuai kontrak resmi Duitku.
- [x] Kunci rahasia API Key hanya dikelola via environment variable dan tidak pernah di-commit ke repositori.
- [x] Seluruh unit test pembayaran lulus 100% pada Go test suite.

---

## 8. Multi-Layer Quality Assurance (QA) Suite & CI/CD Pipeline

Untuk menjamin kualitas perangkat lunak kelas industri (*industry best practices*) tanpa *overengineering*, seluruh lapisan pengujian backend dijalankan secara otomatis:

```mermaid
flowchart LR
    A["Unit Tests\n(27 Suites)"] --> B["Integration Tests\n(End-to-End)"]
    B --> C["Race Detector\n(-race Concurrency)"]
    C --> D["Vulnerability Scan\n(govulncheck: 0 Vuln)"]
    D --> E["CI Automation\n(GitHub Actions)"]
```

### 8.1. Lapisan Pengujian Terotomasi
1. **Unit Testing (`backend/test/unit/...`)**:
   - 27 unit test suite mencakup Autentikasi Google OAuth, JWT Claims, RBAC Middleware, Peringatan Stok Menipis Rule-Based, POS Transaksi Kasir, Mutasi Kartu Stok, dan Duitku MD5 Signature.
2. **Integration Testing (`backend/test/integration/...`)**:
   - `payment_integration_test.go`: Menguji alur lengkap penerbitan invoice Duitku, penolakan akses unauthenticated, verifikasi webhook signature MD5, penanganan idempotensi callback ganda, penolakan transaksi dengan nominal dipalsukan (*tampered amount*), verifikasi status transaksi, dan enumerasi metode pembayaran.
   - `transaction_integration_test.go`: Menguji alur transaksi kasir POS, isolasi RBAC (penolakan role pembeli), pengurangan stok otomatis atomik, pencetakan struk nota berdasarkan kode unik transaksi (`TRX-YYYYMMDD-XXXXXX`), penolakan pembayaran kurang, dan penolakan overselling (stok tidak mencukupi).
3. **Concurrency & Data Race Detection (`go test -race`)**:
   - Dijalankan di seluruh suite unit & integrasi untuk mendeteksi race condition pada memori dan mutasi stok konkuren. Seluruh pengujian lulus dengan 0 data race.
4. **Vulnerability Audit (`govulncheck`)**:
   - Pemindaian kerentanan pustaka pihak ketiga (`pgx/v5`, `x/net`, `x/text`). Semua modul diperbarui ke versi aman terkini dengan hasil `0 vulnerabilities found`.
5. **CI/CD Continuous Verification (`.github/workflows/ci.yml`)**:
   - Otomasi GitHub Actions menjalankan `go test -v -race ./...` dan `go vet ./...` pada setiap push dan Pull Request menuju branch `develop`.

---

## 9. Rencana Pengujian Modul Keranjang Belanja & Checkout Online (`TMG-57` / `PPL-13` / `TMG-54`)

### 9.1. Deskripsi & Tujuan
Pengujian modul keranjang dan checkout daring bertujuan untuk memastikan transaksi konsumen pada Sprint 3 berjalan dengan benar, akurat, dan aman dari sisi bisnis maupun keamanan informasi. Pengujian memvalidasi bahwa pembeli dapat mengelola keranjang belanja (tambah, kurangi, hapus item), total belanja dan ongkos kirim dihitung secara otomatis berbasis integer Rupiah (PPL-13 #2), pesanan berhasil diterbitkan dengan status resmi **"Menunggu Pembayaran"** (`pending_payment` / PPL-13 #3), manipulasi harga dari client ditolak secara tegas, serta isolasi data transaksi antar-pembeli terjamin (PPL-03).

### 9.2. Komponen Pengujian & Artefak
1. **Automated Unit Testing Flutter (`frontend/tomugo_app/test/unit/cart_controller_test.dart`)**:
   - 17 unit test suite headless yang menguji state management in-memory keranjang:
     - Inisialisasi keranjang kosong dan reset total.
     - Penambahan produk baru dan akumulasi kuantitas produk yang sama.
     - Penolakan penambahan produk dengan stok 0 dan pembatasan kuantitas tidak melebihi stok fisik.
     - Pengurangan kuantitas item dan pembersihan otomatis saat kuantitas 0.
     - Perhitungan subtotal dan total presisi integer Rupiah tanpa pecahan desimal.
     - Validasi ongkos kirim: Ambil Mandiri (Rp0), Kurir Toko dalam desa $\le$ 3 km (Rp0 / Gratis Ongkir Desa), dan Kurir Reguler luar desa (flat Rp10.000).
     - Penolakan checkout dengan keranjang kosong.
     - Checkout menghasilkan objek pesanan dengan status `pending_payment` ("Menunggu Pembayaran").
     - Isolasi data keranjang saat pergantian sesi pengguna.
2. **Automated Widget Testing Flutter (`frontend/tomugo_app/test/widget/buyer_cart_checkout_test.dart`)**:
   - 4 widget test suite yang menguji antarmuka visual pembeli:
     - Tampilan *empty state* informatif saat keranjang kosong dengan tombol aksi "Mulai Belanja".
     - Render kartu item keranjang, thumbnail produk, nama, harga satuan, dan total terformat Rupiah.
     - Interaktivitas tombol counter kuantitas yang memperbarui ringkasan belanja secara reaktif.
     - Alur dialog konfirmasi checkout yang menampilkan nomor pesanan resmi dan arahan pembayaran.
3. **Koleksi Pengujian API Bruno (`docs/api/bruno/Orders/`)**:
   - 14 skenario request `.bru` git-native resmi sesuai ADR-004:
     - `01` - Tambah item ke keranjang (`POST /api/v1/cart`)
     - `02` - Ambil daftar item keranjang (`GET /api/v1/cart`)
     - `03` - Ubah kuantitas item keranjang (`PUT /api/v1/cart/items/:id`)
     - `04` - Hapus item dari keranjang (`DELETE /api/v1/cart/items/:id`)
     - `05` - Kosongkan keranjang belanja (`DELETE /api/v1/cart`)
     - `06` - Buat pesanan checkout valid (Ambil Mandiri / Pickup) (`POST /api/v1/orders`)
     - `07` - Buat pesanan checkout valid (Kurir Toko dalam desa Rp0) (`POST /api/v1/orders`)
     - `08` - Checkout tanpa autentikasi (Wajib HTTP 401)
     - `09` - Checkout keranjang kosong (Wajib HTTP 400)
     - `10` - Checkout melebihi stok fisik (Wajib HTTP 400 Insufficient Stock)
     - `11` - Manipulasi harga oleh client (Server wajib menghitung ulang harga dari database)
     - `12` - Checkout duplikat / idempotent key guard
     - `13` - Ambil daftar pesanan pembeli terautentikasi (`GET /api/v1/orders`)
     - `14` - Isolasi pesanan antar-pengguna / cross-tenant check (Wajib HTTP 403)
4. **Koleksi Ekspor Postman v2.1.0 (`docs/api/postman/tomugo-orders-checkout.postman_collection.json`)**:
   - Menyediakan format portabel standar Postman v2.1.0 dengan script asersi JavaScript (`pm.test`, `pm.response.to.have.status`), variabel environment dinamis aman (`baseUrl`, `accessTokenBuyerA`, `accessTokenBuyerB`, `productIdInStock`, `productIdOutOfStock`), serta pre-request scripts.
5. **Matriks Kasus Uji QA (`docs/qa/test-cases.md`)**:
   - `TC-ORD-001` s/d `TC-ORD-024` mencakup pengujian API Bruno, Postman, serta Unit/Widget tests Flutter.

### 9.3. Kriteria Selesai (Definition of Done) Tiket TMG-57
- [x] Koleksi API Bruno tersimpan pada `docs/api/bruno/Orders/` (14 file `.bru`) sesuai ADR-004.
- [x] Koleksi Postman v2.1.0 tersimpan pada `docs/api/postman/tomugo-orders-checkout.postman_collection.json`.
- [x] Suite pengujian unit dan widget Flutter terkompilasi dan lulus 100% tanpa regresi (168/168 tests).
- [x] Matriks pengujian lengkap terdokumentasi pada `docs/qa/test-cases.md` (24 kasus uji TC-ORD-001 s/d TC-ORD-024).
- [x] Status ketergantungan backend dicatat secara transparan sebagai **BLOCKED** menunggu penyelesaian implementasi endpoint handler HTTP `POST /api/v1/orders` dan `/api/v1/cart` pada tiket backend `TMG-55` (`@Buthzz`).
