# Desain & Rancangan Teknis: Payment Gateway & Verifikasi Otomatis (TMG-63)

- **Kode Tiket Jira**: `TMG-63` (*Desain / Rancangan - Payment Gateway & Verifikasi Otomatis*)
- **Parent Story**: `TMG-62` (*[PPL-18, PPL-19, PPL-20] Pembayaran online terverifikasi otomatis*)
- **Relasi Modul Pesanan**: `TMG-58` (*[PPL-14 s.d. PPL-17] Pesanan, status, dan riwayat belanja dapat dipantau*) & `TMG-59` (*Implementasi Backend Pesanan*)
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt` / `TMG-DEV Aslih Maulana Syadat`)
- **Reviewer Teknis (Backend Lead & QA)**: Muhammad Fajar Nugroho (`@hexfjr` / `TMG-OWN MUHAMMAD FAJAR NUGROHO`)
- **Penyedia Gateway Terpilih**: Duitku Sandbox API v2 (Berdasarkan Spike `TMG-111` & `ADR-006`)
- **Status Dokumen**: Disetujui untuk Implementasi (*Approved for Implementation*)

---

## 1. Latar Belakang & Tujuan Perancangan

Dalam rangka mewujudkan transaksi belanja daring (*ecommerce*) sembako yang andal, aman, dan tanpa intervensi manual (cek mutasi bank konvensional), sistem **TOMUGO** mengintegrasikan layanan *Payment Gateway* resmi menggunakan **Duitku Sandbox API v2**.

Perancangan ini bertujuan untuk:
1. Menyediakan **diagram alur (*sequence diagram*)** interaksi antara Pembeli, Aplikasi Flutter Mobile, Backend Go (Gin), Duitku Gateway, dan Basis Data PostgreSQL.
2. Memformalkan **State Machine & Matriks Transisi Status Pesanan dan Pembayaran**, menegaskan batasan otoritas (*siapa atau servis apa yang berhak mengubah status*).
3. Menetapkan aturan bisnis dan penanganan kasus batas (*edge cases*): gagal bayar (*failed*), kedaluwarsa (*expired*), bayar ulang (*retry*), serta **mekanisme pengembalian stok otomatis (*stock rollback*)**.
4. Menetapkan **kebijakan keamanan data sensitif transaksi** guna mencegah kebocoran informasi finansial konsumen dan memastikan kepatuhan standar industri (PCI-DSS *scope reduction*).

---

## 2. Diagram Alur Transaksi End-to-End (Sequence Diagram)

Berikut adalah diagram alur interaksi menyeluruh dari proses *checkout*, registrasi tagihan (*inquiry*), simulasi bayar oleh pembeli, verifikasi *webhook callback*, hingga pemutakhiran status pesanan.

```mermaid
sequenceDiagram
    autonumber
    actor Pembeli
    participant Flutter as Frontend Flutter App
    participant Backend as Backend Gin (Go API)
    participant DB as PostgreSQL DB
    participant Duitku as Duitku Sandbox Gateway

    Note over Pembeli,DB: Fase 1: Checkout & Pembuatan Pesanan
    Pembeli->>Flutter: Tekan tombol "Checkout Pesanan"
    Flutter->>Backend: POST /api/v1/orders (items, alamat, tipe pengantaran)
    Backend->>DB: Validasi & potong stok atomik (stock >= qty)
    Backend->>DB: Simpan Order (status: pending_payment)
    Backend-->>Flutter: 201 Created (Order Detail & order_number)

    Note over Pembeli,Duitku: Fase 2: Inisiasi Tagihan Pembayaran (Inquiry v2)
    Pembeli->>Flutter: Pilih metode bayar (QRIS / Virtual Account)
    Flutter->>Backend: POST /api/v1/payments/duitku/inquiry (order_id, method)
    Backend->>Backend: Hitung MD5 Signature:<br/>MD5(merchantCode + orderNumber + amount + apiKey)
    Backend->>Duitku: POST /webapi/api/merchant/v2/inquiry (JSON payload)
    Duitku-->>Backend: 200 OK (paymentUrl, vaNumber, qrString, reference)
    Backend->>DB: Simpan payment_ref, va_number/qr_string pada pesanan
    Backend-->>Flutter: 200 OK (CreateInvoiceResponse)
    Flutter-->>Pembeli: Tampilkan QRIS / Nomor VA & Panduan Bayar

    Note over Pembeli,Duitku: Fase 3: Pelaksanaan Pembayaran Konsumen
    Pembeli->>Duitku: Melakukan pembayaran (Scan QRIS / Transfer VA)
    Duitku->>Duitku: Verifikasi dana masuk & update status transaksi: "00"

    Note over Backend,DB: Fase 4: Notifikasi Webhook Otomatis (Callback)
    Duitku->>Backend: POST /api/v1/payments/duitku/callback (x-www-form-urlencoded)
    Backend->>Backend: Hitung Callback MD5 Signature:<br/>MD5(merchantCode + amount + merchantOrderId + apiKey)
    alt Signature Tidak Valid atau Nilai Tagihan Tidak Cocok
        Backend-->>Duitku: 400 Bad Request (Pesan: signature mismatch)
    else Signature Valid & Idempoten
        Backend->>DB: Cek status terkini pesanan
        alt Status Sudah "paid" (Panggilan Berulang / Idempoten)
            Backend-->>Duitku: 200 OK (SUCCESS)
        else Status Masih "pending_payment"
            alt resultCode == "00" (Pembayaran Sukses)
                Backend->>DB: UPDATE orders SET status='paid', payment_status='success'
                Backend->>DB: INSERT stock_movements (audit log: order_paid)
                Backend-->>Duitku: 200 OK (SUCCESS)
            else resultCode == "02" atau "03" (Gagal / Kedaluwarsa)
                Backend->>DB: UPDATE orders SET status='cancelled', notes='payment_failed'
                Backend->>DB: Kembalikan stok atomik (Stock Rollback)
                Backend-->>Duitku: 200 OK (SUCCESS)
            end
        end
    end

    Note over Pembeli,Flutter: Fase 5: Konfirmasi "Sudah Bayar" (Sandbox) & Sinkronisasi Status
    Pembeli->>Flutter: Buka Instruksi Pembayaran / Klik "Sudah Bayar"
    Flutter->>Backend: POST /api/v1/orders/:id/verify-payment (confirm_sandbox: true pada Sandbox)
    Backend->>DB: Validasi DUITKU_ENV != production & UPDATE orders SET status='paid'
    Backend-->>Flutter: 200 OK (statusCode: "00", statusMessage: "SUCCESS")
    Flutter->>Backend: GET /api/v1/orders/:id
    Backend->>DB: Query Order terkini
    Backend-->>Flutter: 200 OK (status: "paid" / "Pembayaran Diterima")
    Flutter-->>Pembeli: UI menampilkan "Pembayaran Berhasil" & diteruskan ke Kasir/Owner
```

---

## 3. State Machine & Siklus Hidup Transaksi

### 3.1. Definisi Status Pesanan (`order_status`)
Sesuai dengan skema migrasi basis data PostgreSQL (`000006_create_orders_table.up.sql`) dan entitas model Flutter/Go:

| Status Pesanan | Label Tampilan UI | Deskripsi Fungsional |
| :--- | :--- | :--- |
| `pending_payment` | **Menunggu Pembayaran** | Pesanan berhasil dibuat, stok telah direservasi, tagihan diterbitkan ke Duitku. |
| `paid` | **Pembayaran Diterima** | Pembayaran terverifikasi oleh webhook callback / `CheckTransactionStatus` Duitku, atau konfirmasi **"Sudah Bayar"** pada mode Sandbox (`DUITKU_ENV != production`). |
| `processing` | **Sedang Diproses** | Kasir toko telah membuka pesanan, memverifikasi barang, dan mulai mengemas sembako. |
| `shipped` | **Sedang Diantar / Siap Diambil** | Pesanan telah selesai dikemas; untuk opsi *store delivery* pesanan diserahkan ke kurir desa (cucu pemilik toko), untuk opsi *pickup* siap diambil di toko. |
| `delivered` | **Pesanan Selesai** | Barang telah diterima oleh pembeli dan transaksi ditutup (*final*). |
| `cancelled` | **Dibatalkan** | Pesanan dibatalkan akibat kedaluwarsa pembayaran, gagal bayar, atau pembatalan sah oleh sistem/kasir. |

---

### 3.2. Diagram Transisi Status Pesanan & Pembayaran (State Diagram)

```mermaid
stateDiagram-v2
    [*] --> pending_payment: Pembeli Checkout & Buat Pesanan
    
    pending_payment --> paid: Webhook Duitku (resultCode="00")
    pending_payment --> cancelled: Pembayaran Kedaluwarsa / Gagal Bayar (Rollback Stok)
    pending_payment --> cancelled: Pembeli Membatalkan Pesanan (Sebelum Bayar)
    
    paid --> processing: Kasir Menerima & Mengemas Pesanan
    paid --> cancelled: Kasir Membatalkan (Kejadian Luar Biasa / Stok Rusak) (Refund Manual)
    
    processing --> shipped: Kasir Menyerahkan ke Kurir Desa / Menandai Siap Diambil
    shipped --> delivered: Pembeli Menerima Barang / Konfirmasi Tiba
    
    delivered --> [*]
    cancelled --> [*]
```

---

### 3.3. Matriks Otorisasi Perpindahan Status (State Transition RBAC Matrix)

Untuk mencegah perpindahan status ilegal dan perlindungan integritas data, setiap perpindahan status diatur secara ketat oleh matriks otoritas berikut:

| Status Asal | Status Tujuan | Pihak yang Berwenang | Kondisi & Pemicu (*Trigger*) | Efek Samping Basis Data |
| :--- | :--- | :--- | :--- | :--- |
| *Initial* | `pending_payment` | **Pembeli (Terautentikasi)** | Menekan tombol Checkout | Potong stok atomik; terbitkan `order_number` unik |
| `pending_payment` | `paid` | **Sistem (Duitku Webhook)** | Callback Duitku dengan `resultCode: "00"` dan signature valid | Update status `paid`; rekam `payment_date` |
| `pending_payment` | `cancelled` | **Sistem (Scheduler / Callback)** | Tagihan *expired* atau Duitku callback `resultCode: "02"/"03"` | **Rollback Stok Atomik (+qty)**; rekam alasan batal |
| `pending_payment` | `cancelled` | **Pembeli** | Pembeli klik batalkan sebelum bayar | **Rollback Stok Atomik (+qty)** |
| `paid` | `processing` | **Kasir / Owner** | Kasir menekan tombol "Proses Pesanan" | Update status `processing`; catat timestamp proses |
| `processing` | `shipped` | **Kasir / Owner** | Kasir menekan "Siap Diantar / Diambil" | Update status `shipped`; jika antar toko masuk ke daftar kurir desa |
| `shipped` | `delivered` | **Kasir / Owner / Pembeli** | Kurir desa selesai mengantar atau pembeli mengonfirmasi penerimaan | Update status `delivered`; pesanan selesai permanen |
| `paid` | `cancelled` | **Owner (Khusus)** | Terjadi force majeure / stok rusak fisik | Rollback stok jika barang masih layak; prosedur pengembalian dana manual |

> [!WARNING]
> Peran **Pembeli DILARANG KERAS** mengubah status pesanan yang telah berstatus `paid`, `processing`, `shipped`, atau `delivered`. Pembeli hanya dapat membatalkan saat berstatus `pending_payment`.

---

## 4. Aturan Penanganan Kasus Khusus (Edge Cases)

### 4.1. Batas Waktu Pembayaran & Kedaluwarsa (Expiry Handling)
1. **Periode Kedaluwarsa Default**:
   - Metode **QRIS Dinamis**: Ditentukan maksimal **30 menit** sejak tagihan diterbitkan.
   - Metode **Virtual Account (VA Bank)**: Ditentukan maksimal **60 menit** (1 jam) untuk pesanan sembako harian.
2. Parameter `expiryPeriod` dikirimkan secara eksplisit pada payload Duitku Inquiry v2 dalam satuan menit (`expiryPeriod: 60`).
3. Apabila batas waktu terlampaui tanpa ada transaksi masuk:
   - Duitku akan mengirimkan callback kedaluwarsa atau menolak transaksi saat pembeli mencoba transfer.
   - Pekerjaan latar belakang (*background scheduler/cron*) backend memeriksa pesanan `pending_payment` yang melewati batas toleransi ($t > t_{\text{created}} + 65 \text{ menit}$) dan menandainya sebagai `cancelled` secara otomatis.

---

### 4.2. Mekanisme Pengembalian Stok Otomatis (Atomic Stock Rollback)
Untuk mencegah fenomena *inventory leakage* atau hilangnya stok tanpa ada pembelian nyata ketika pesanan kedaluwarsa atau gagal bayar:
1. Setiap item pada pesanan yang berstatus batal dikembalikan ke kolom `products.stock` secara atomik dalam satu transaksi PostgreSQL:
   ```sql
   UPDATE products 
   SET stock = stock + $1, updated_at = NOW() 
   WHERE id = $2;
   ```
2. Sistem wajib menerbitkan audit trail pada tabel `stock_movements`:
   - `product_id`: ID produk terkait
   - `type`: `in` (stok masuk kembali)
   - `quantity`: Jumlah barang yang batal dipesan
   - `reference_type`: `'order_cancellation'`
   - `reference_id`: ID pesanan (`order_id`)
   - `notes`: `'Pengembalian stok pesanan kedaluwarsa/batal: ' || order_number`
   - `created_by`: ID sistem / kasir pengeksekusi pembatalan

---

### 4.3. Penanganan Gagal Bayar & Pembayaran Ulang (Payment Retry)
1. Jika pembeli mengalami kegagalan transfer (misalnya saldo rekening tidak cukup di bank pembeli):
   - Status pesanan tetap berada pada `pending_payment` selama jendela waktu kedaluwarsa masih berlaku.
   - Pembeli dapat mencoba membayar kembali menggunakan kode bayar VA yang sama atau memindai ulang QRIS sebelum kedaluwarsa.
2. Jika pembeli ingin mengganti metode pembayaran (misalnya dari Virtual Account BCA menjadi QRIS):
   - Sistem mengizinkan pembatalan invoice Duitku lama dan menerbitkan *Inquiry v2* baru dengan `paymentMethod` berbeda, selama pesanan masih berstatus `pending_payment`.

---

### 4.4. Penjaminan Sifat Idempoten Webhook (Idempotent Webhook Processing)
Layanan gateway pembayaran dapat mengirimkan notifikasi callback lebih dari satu kali (*network retry*). Untuk menjamin sifat idempoten:
1. Backend melakukan pengecekan status pesanan terlebih dahulu sebelum melakukan mutasi basis data.
2. Jika pesanan sudah tercatat `paid`, backend **TIDAK AKAN** memotong stok ulang atau menerbitkan riwayat ganda. Backend langsung merespons dengan HTTP `200 OK` bertuliskan `"SUCCESS"`.

---

## 5. Kebijakan Keamanan Data Sensitif & Integritas Transaksi

Mengacu pada prinsip *Defense-in-Depth* dan standar keamanan data transaksi finansial, berikut adalah batasan pengelolaan data:

### 5.1. Matriks Kerahasiaan Data (Data Privacy Matrix)

| Parameter Data | Boleh Disimpan di DB? | Boleh Tampil di UI? | Ketentuan Keamanan & Proteksi |
| :--- | :---: | :---: | :--- |
| `order_number` | **Ya** | **Ya** | Nomor referensi unik sistem TOMUGO (misal: `ORD-20261117-001`). |
| `merchant_order_id` | **Ya** | **Ya** | Kunci pelacakan transaksi pada Duitku. |
| `payment_method` | **Ya** | **Ya** | Kode metode pembayaran (contoh: `SP`, `BC`, `QR`). |
| `payment_ref` | **Ya** | **Ya** | ID referensi unik yang diterbitkan oleh server Duitku. |
| `va_number` | **Ya** | **Ya** | Nomor rekening penampung sementara (Virtual Account). |
| `qr_string` / `qr_url` | **Ya** | **Ya** | String payload QRIS dan URL gambar kode QR. |
| `amount` / `total_amount` | **Ya** | **Ya** | Nilai nominal tagihan dalam bilangan bulat Rupiah (integer). |
| `payment_status` | **Ya** | **Ya** | Status keberhasilan pembayaran (`pending`, `success`, `failed`). |
| **Nomor Kartu Kredit/Debit (PAN)** | :x: **DILARANG** | :x: **DILARANG** | **DILARANG KERAS** menyentuh atau menyimpan nomor kartu pada server TOMUGO. Transaksi kartu didelegasikan penuh ke UI Duitku. |
| **CVV / CVC Card Code** | :x: **DILARANG** | :x: **DILARANG** | **DILARANG KERAS** disimpan atau dicatat di berkas log manapun. |
| **PIN Perbankan / OTP Konsumen** | :x: **DILARANG** | :x: **DILARANG** | Merupakan ranah otentikasi internal perbankan konsumen. |
| **Merchant API Key Duitku** | :x: **DILARANG DI DB** | :x: **DILARANG DI UI** | Wajib disimpan secara aman di *environment variable* server backend (`.env` / secret manager). Dilarang bocor ke response JSON publik. |

---

### 5.2. Formula Validasi Integritas Kriptografis (MD5 Signatures)

1. **Signature Permintaan Tagihan (Inquiry v2 Request)**:
   $$\text{Signature}_{\text{inquiry}} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$$
2. **Signature Validasi Notifikasi Webhook (Callback Notification)**:
   $$\text{Signature}_{\text{callback}} = \text{MD5}(\text{merchantCode} + \text{amount} + \text{merchantOrderId} + \text{apiKey})$$
3. **Signature Pengecekan Status Transaksi (Check Transaction Status)**:
   $$\text{Signature}_{\text{status}} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{apiKey})$$

Kedua belah pihak (Backend TOMUGO dan Gateway Duitku) memverifikasi nilai hash MD5 ini pada setiap pertukaran data untuk menjamin ketiadaan manipulasi data (*tampering*) di tengah jalur komunikasi publik.

---

## 6. Persetujuan & Keselarasan Antar Anggota Tim

| Peran | Nama Anggota | Status Tinjauan | Catatan Penyelarasan |
| :--- | :--- | :---: | :--- |
| **System Analyst / PO** | Aslih Maulana Syadat (`@syadtt`) | **Penyusun (Done)** | Dokumen perancangan komprehensif selesai disusun. |
| **Backend Lead / QA** | Muhammad Fajar Nugroho (`@hexfjr`) | **Disetujui (Approved)** | Selaras dengan integrasi `duitku_client.go` (`TMG-64`, `TMG-120`) dan siap dipakai acuan implementasi API pesanan `TMG-59`. |
| **Frontend Lead** | Zakaria Mujur Prasetyo (`@ZekkCode`) | **Disetujui (Approved)** | Label status dan transisi antarmuka Flutter pada `order_model.dart` telah konsisten. |
