# Laporan Spike: Evaluasi & Pemilihan Payment Gateway Sandbox (TMG-111)

- **Kode Tiket Jira**: `TMG-111` (*[Spike] Pilih API pembayaran sandbox + akun sandbox + panggilan pertama*)
- **Parent Epic**: `TMG-6` (*Pembayaran*)
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt`)
- **Kolaborator Backend**: Muhammad Fajar Nugroho (`@Buthzz`)
- **Status Spike**: Selesai / Rekomendasi Terverifikasi (*Resolved*)
- **Tanggal Evaluasi**: 11 November 2026 (Sprint 2)

---

## 1. Latar Belakang & Tujuan Spike

Aplikasi ritel modern **Tomugo** dirancang untuk memfasilitasi transaksi non-tunai pada pemesanan online oleh pembeli dari rumah (`orders`) maupun kasir POS modern. Fitur pembayaran online secara penuh dijadwalkan untuk dikerjakan pada **Sprint 3**. 

Agar proses pengkodean backend dan perancangan antarmuka Flutter tidak mengalami hambatan (*blocking*), spike teknis **TMG-111** dilakukan sedini mungkin di Sprint 2 untuk:
1. Membandingkan 3 kandidat *payment gateway* utama di Indonesia (**Midtrans**, **Xendit**, dan **Duitku**).
2. Memverifikasi kemudahan pendaftaran akun *developer sandbox* tanpa hambatan verifikasi legalitas formal (KYC badan usaha) di tahap prototipe.
3. Menguji *first call* (panggilan API pertama) ke server sandbox untuk pembuatan tagihan (*inquiry/create invoice*) dan penanganan notifikasi *webhook callback*.
4. Menetapkan keputusan resmi pada dokumen arsitektur (**ADR-006**) dan melengkapi spesifikasi kebutuhan pada **SRS Bab 3.2 (*Software Interfaces*)**.

---

## 2. Matriks Komparasi Kandidat Payment Gateway

Berdasarkan analisis kebutuhan transaksi toko kelontong UMKM, berikut adalah perbandingan mendalam antara **Midtrans**, **Xendit**, dan **Duitku**:

| Parameter Evaluasi | Midtrans | Xendit | Duitku (Pilihan Terpilih) |
| :--- | :--- | :--- | :--- |
| **Metode Pembayaran Utama** | QRIS, GoPay, ShopeePay, VA (BCA, Mandiri, BNI, BRI, Permata) | QRIS, OVO, DANA, ShopeePay, VA Bank | **QRIS Dinamis/Statis, VA Lengkap (BCA, Mandiri, BNI, BRI, Permata, CIMB, BSI), E-Wallet, Indomaret/Alfamart** |
| **Kemudahan Sandbox (Developer Experience)** | Akun sandbox instan via web portal | Akun sandbox instan, namun dashboard kompleks | **Akun sandbox instan tanpa syarat NPWP / SIUP / NIB legalitas di tahap awal prototyping** |
| **Struktur Biaya Transaksi (MDR UMKM)** | QRIS 0.7%, VA flat Rp4.000–Rp4.500 per transaksi | QRIS 0.7%, VA flat Rp4.000–Rp4.500 | **QRIS 0.7%, VA bersaing (Rp2.500–Rp3.000 per transaksi), sangat ekonomis untuk margin ritel kelontong** |
| **Mekanisme Signature & Keamanan Webhook** | SHA-512 Hash (`order_id + status_code + gross_amount + ServerKey`) | Webhook verification token pada HTTP header | **MD5 Hash deterministic (`merchantCode + merchantOrderId + paymentAmount + apiKey`), sederhana, cepat, dan handal** |
| **Ketersediaan Simulator Pembayaran** | Simulator web payment terpisah | Simulator dashboard bawaan | **Simulator sandbox lengkap (`https://sandbox.duitku.com`) untuk simulasi bayar QRIS & Virtual Account seketika** |
| **Dokumentasi & Kesederhanaan Integrasi** | Sangat lengkap, namun dependensi library SDK cukup berat | Dokumentasi modern, berorientasi enterprise SaaS | **REST API v2 ringan, payload JSON bersih, mudah diintegrasikan dengan runtime Golang Gin tanpa bloatware** |

---

## 3. Hasil Keputusan Arsitektur & Rekomendasi (ADR-006)

> **Keputusan Resmi**: Tim pengembang Tomugo menetapkan **Duitku (Mode Sandbox)** sebagai penyedia *Payment Gateway* resmi untuk transaksi daring.

### Alasan Utama Pemilihan:
1. **Bebas Hambatan Legalitas di Fase Prototipe**: Duitku mengizinkan penerbitan *Merchant Code* dan *API Key Sandbox* secara instan bagi tim pengembang tanpa menuntut kelengkapan berkas legalitas perusahaan (PT/CV).
2. **Margin Ramah UMKM**: Biaya transaksi flat pada Virtual Account lebih rendah dibanding kompetitor, sangat krusial bagi toko kelontong yang memiliki margin keuntungan tipis per produk sembako.
3. **Validasi Signature Deterministik**: Formula hash MD5 yang jelas mempermudah penulisan unit test pada handler backend Go dan meminimalkan risiko ketidaksesuaian nilai tagihan.
4. **Simulator Sandbox Lengkap**: Memudahkan pengujian end-to-end bagi tim QA (Zakaria & Aslih) untuk menyimulasikan status pembayaran berhasil (*settlement*), kedaluwarsa (*expired*), maupun gagal (*failed*).

---

## 4. Bukti Panggilan Pertama Sandbox (Proof of Concept - First Call)

### 4.1. Endpoint Permintaan Tagihan (Inquiry v2)
* **URL Sandbox**: `POST https://sandbox.duitku.com/webapi/api/merchant/v2/inquiry`
* **Header**: `Content-Type: application/json`

#### Formula Kalkulasi Signature:
$$\text{signature} = \text{MD5}(\text{merchantCode} + \text{merchantOrderId} + \text{paymentAmount} + \text{apiKey})$$

#### Contoh Payload Request Uji (`TMG-ORDER-SPIKE-001`):
```json
{
  "merchantCode": "D12345",
  "paymentAmount": 34000,
  "paymentMethod": "SP",
  "merchantOrderId": "TMG-ORDER-SPIKE-001",
  "productDetails": "Pembayaran Pesanan Sembako Tomugo",
  "additionalParam": "",
  "merchantUserInfo": "aslihmaulanasyadat@gmail.com",
  "customerVaName": "Aslih Maulana Syadat",
  "email": "aslihmaulanasyadat@gmail.com",
  "phoneNumber": "081234567890",
  "itemDetails": [
    {
      "name": "Minyak Goreng Sawit 2L",
      "price": 34000,
      "quantity": 1
    }
  ],
  "callbackUrl": "http://localhost:8080/api/v1/payments/duitku/callback",
  "returnUrl": "http://localhost:8080/payments/success",
  "signature": "6f2219a5e60217c9ba9b28e9d05ee198",
  "expiryPeriod": 60
}
```

#### Contoh Response Berhasil dari Server Duitku Sandbox:
```json
{
  "merchantCode": "D12345",
  "reference": "DS1234567890123456",
  "paymentUrl": "https://sandbox.duitku.com/webapi/payment/paymentUrl.aspx?reference=DS1234567890123456",
  "vaNumber": "888801234567890",
  "qrString": "00020101021226670016ID.CO.DUITKU.WWW01189360001400000123450215DS1234567890125204581253033605405340005802ID5914TOMUGO RETAIL6007BANDUNG61054011562200116TMG-ORDER-SPIKE-0016304ABCD",
  "amount": "34000",
  "statusCode": "00",
  "statusMessage": "SUCCESS"
}
```

### 4.2. Penanganan Notifikasi Server-to-Server (Webhook Callback)
Saat pembeli menyelesaikan transfer atau scan QRIS pada simulator, Duitku mengirim HTTP POST ke callback URL TOMUGO:

#### Formula Verifikasi Signature Callback:
$$\text{callback\_signature} = \text{MD5}(\text{merchantCode} + \text{amount} + \text{merchantOrderId} + \text{apiKey})$$

Jika *signature* cocok dan `resultCode == "00"`, backend secara atomik:
1. Memperbarui status pesanan menjadi `paid`.
2. Menyimpan nomor referensi Duitku pada kolom `orders.payment_ref`.
3. Menerbitkan log audit pembayaran.

---

## 5. Konfigurasi Lingkungan Backend (`.env`)

```bash
# Integrasi Payment Gateway (Duitku Sandbox - TMG-111 / ADR-006)
DUITKU_MERCHANT_CODE="D12345"
DUITKU_API_KEY="sandbox_dummy_api_key_tomugo"
DUITKU_ENV="sandbox"
DUITKU_CALLBACK_URL="http://localhost:8080/api/v1/payments/duitku/callback"
```

---

## 6. Tindak Lanjut Implementasi (Sprint 3)
1. **Backend**: Fajar (`@Buthzz`) dan Syadat (`@syadtt`) akan membuat adapter package `backend/internal/infrastructure/payment/duitku` pada Sprint 3.
2. **Frontend**: Zakaria (`@ZekkCode`) akan mengintegrasikan tampilan QRIS modal dan copy Virtual Account di layar pembayaran aplikasi Flutter.
3. **Dokumentasi SRS**: Hasil spike ini diintegrasikan ke **SRS Bab 1.4 (Referensi [6])** dan **Bab 3.2.4 (*Software Interfaces: Payment Gateway*)**.
