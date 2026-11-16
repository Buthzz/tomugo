# Laporan Spike: Evaluasi & Pemilihan API Ongkos Kirim Sandbox (TMG-112)

- **Kode Tiket Jira**: `TMG-112` (*[Spike] Pilih API ongkos kirim sandbox + akun sandbox*)
- **Parent Epic**: `TMG-7` (*Pengiriman*)
- **Penanggung Jawab (System Analyst / Product Owner)**: Aslih Maulana Syadat (`@syadtt`)
- **Kolaborator Backend**: Muhammad Fajar Nugroho (`@hexfjr`)
- **Status Spike**: Selesai / Rekomendasi Terverifikasi (*Resolved*)
- **Tanggal Evaluasi**: 13 November 2026 (Sprint 2 / Persiapan Sprint 4)

---

## 1. Latar Belakang & Tujuan Spike

Aplikasi ritel **Tomugo** melayani pemesanan sembako daring oleh pembeli dari rumah (`delivery order`). Fitur pengiriman secara penuh dijadwalkan untuk dikerjakan pada **Sprint 4** (`TMG-121` s/d `TMG-25`).

Berdasarkan hasil wawancara pemilik toko (**SRS Appendix C - Pertanyaan Q20**):
1. **Pengantaran dalam satu desa**: Dilakukan secara gratis (*free delivery*) langsung oleh kurir/karyawan toko kelontong.
2. **Pengantaran di luar desa / luar kecamatan**: Menggunakan jasa ekspedisi profesional (J&T, SiCepat, JNE, atau kurir instan) dengan ongkos kirim ditanggung oleh pembeli.

Spike teknis **TMG-112** dilakukan sedini mungkin agar tim dapat:
1. Membandingkan 3 kandidat penyedia API ongkir di Indonesia (**RajaOngkir/Komerce**, **Biteship**, dan **KiriminAja**).
2. Memverifikasi ketersediaan mode Sandbox / Testing yang mudah diakses tanpa kendala deposit saldo awal untuk pengujian tarif.
3. Melakukan *proof of concept* (panggilan API pertama) ke server sandbox untuk perhitungan tarif ongkir multi-kurir.
4. Menyelaraskan keputusan arsitektur (**ADR-007**) dan melengkapi spesifikasi kebutuhan pada **SRS Bab 3.2.5 (*Software Interfaces*)**.

---

## 2. Matriks Komparasi Kandidat API Logistik & Ongkir

| Parameter Evaluasi | RajaOngkir / Komerce | KiriminAja | Biteship (Pilihan Terpilih) |
| :--- | :--- | :--- | :--- |
| **Model Integrasi** | Cek ongkir saja (perlu integrasi manual untuk booking pickup) | Agregator kurir & ongkir | **Agregator kurir all-in-one (Cek tarif, auto booking pickup, dan pelacakan resi terpusat)** |
| **Ketersediaan Mode Sandbox** | Akun Starter gratis (hanya 3 kurir, data sering throttle) | Memerlukan aktivasi manual CS / deposit saldo | **Testing Mode instan langsung dari dashboard (`biteship_test.`), tanpa deposit wajib di awal** |
| **Pilihan Kurir & Ekspedisi** | JNE, POS, TIKI (paket Starter) | J&T, SiCepat, JNE, Ninja | **Lengkap: Reguler (J&T, SiCepat, JNE, Anteraja) + Instant/SameDay (GrabExpress, GoSend) dalam 1 kontrak API** |
| **Metode Pencarian Alamat** | Berbasis Sub-district / ID Kecamatan internal | Berbasis Kecamatan / Kelurahan | **Sangat fleksibel: Berbasis Kode Pos (Postal Code), Koordinat Geografis (Latitude/Longitude), maupun Area ID** |
| **Format Autentikasi** | Custom Header `key: <api_key>` | Bearer Token | **Standar industri RFC 6750: `Authorization: Bearer biteship_test.<token>`** |
| **Dokumentasi & Developer Tools** | Dokumentasi statis klasik | Dokumentasi API cukup baik | **Dokumentasi interaktif modern, lengkap dengan cURL, Postman/Bruno, dan panduan kode Go/Node/Python** |

---

## 3. Hasil Keputusan Arsitektur & Rekomendasi (ADR-007)

> **Keputusan Resmi**: Tim pengembang Tomugo menetapkan **Biteship (Testing Mode / Sandbox)** sebagai agregator kurir logistik dan mesin kalkulasi ongkos kirim resmi TOMUGO.

### Alasan Utama Pemilihan:
1. **Developer Experience & Mode Sandbox Instan**: Biteship menyediakan *Testing Mode* yang dapat diaktifkan seketika dengan API Key berawalan `biteship_test.`. Pengembang dapat menyimulasikan tarif dan order kurir tanpa memotong saldo nyata.
2. **Kalkulasi Fleksibel Berbasis Kode Pos**: Toko Tomugo berlokasi di Bangkalan (Kode Pos Origin `69112`). API Biteship dapat menghitung tarif secara akurat hanya dengan memasukkan kode pos asal dan kode pos tujuan pembeli.
3. **Mendukung Alur Bisnis Hibrida (Satu Desa vs Luar Desa)**:
   - Jika alamat pembeli berada di kode pos toko (`69112`) dan jarak terdeteksi dalam desa: Sistem menandai tarif ongkir sebagai **Rp 0 (Antar Gratis Desa)**.
   - Jika alamat pembeli berada di luar desa: Sistem memanggil API Biteship `POST /v1/rates/couriers` untuk menampilkan opsi tarif ekspedisi (J&T, SiCepat, JNE).
4. **Siap untuk Fitur Booking & Pelacakan Resi di Sprint 4**: Biteship menyediakan endpoint pembuatan pesanan penjemputan (`POST /v1/orders`) dan notifikasi status resi otomatis melalui Webhook, sehingga tim tidak perlu membuat integrasi terpisah saat masuk ke Sprint 4.

---

## 4. Bukti Panggilan Pertama Sandbox (Proof of Concept - First Call)

### 4.1. Endpoint Kalkulasi Tarif Kurir
- **URL**: `POST https://api.biteship.com/v1/rates/couriers`
- **Header**:
  - `Authorization: Bearer biteship_test.eyJhbGciOi...`
  - `Content-Type: application/json`

### 4.2. Contoh Payload Permintaan (Request)
Kalkulasi pengiriman sembako berat total 1.500 gram dari Toko Tomugo (Bangkalan `69112`) ke alamat pembeli di Surabaya (`60111`):

```json
{
  "origin_postal_code": 69112,
  "destination_postal_code": 60111,
  "couriers": "jne,sicepat,jnt",
  "items": [
    {
      "name": "Beras Premium 5kg",
      "description": "Beras kemasan pulen",
      "value": 75000,
      "quantity": 1,
      "weight": 1000
    },
    {
      "name": "Gula Pasir 1kg",
      "description": "Gula pasir putih",
      "value": 17500,
      "quantity": 1,
      "weight": 500
    }
  ]
}
```

### 4.3. Contoh Respons Berhasil (Response 200 OK)

```json
{
  "success": true,
  "message": "Success get rates",
  "object": "courier_rates",
  "pricing": [
    {
      "available_for_cash_on_delivery": true,
      "available_for_proof_of_delivery": false,
      "available_collection_method": ["pickup", "drop_off"],
      "company": "jne",
      "courier_name": "JNE",
      "courier_service_name": "Reguler",
      "courier_service_code": "reg",
      "description": "Layanan reguler JNE",
      "duration": "1 - 2 Hari",
      "shipment_duration_range": "1 - 2",
      "shipment_duration_unit": "days",
      "service_type": "standard",
      "shipping_type": "parcel",
      "price": 10000,
      "type": "reg"
    },
    {
      "available_for_cash_on_delivery": true,
      "available_for_proof_of_delivery": false,
      "available_collection_method": ["pickup", "drop_off"],
      "company": "sicepat",
      "courier_name": "SiCepat",
      "courier_service_name": "SIUNTUNG",
      "courier_service_code": "siuntung",
      "description": "Layanan standar SiCepat",
      "duration": "1 Hari",
      "shipment_duration_range": "1",
      "shipment_duration_unit": "days",
      "service_type": "standard",
      "shipping_type": "parcel",
      "price": 9500,
      "type": "siuntung"
    },
    {
      "available_for_cash_on_delivery": true,
      "available_for_proof_of_delivery": false,
      "available_collection_method": ["pickup", "drop_off"],
      "company": "jnt",
      "courier_name": "J&T",
      "courier_service_name": "EZ",
      "courier_service_code": "ez",
      "description": "Layanan reguler J&T Express",
      "duration": "1 - 2 Hari",
      "shipment_duration_range": "1 - 2",
      "shipment_duration_unit": "days",
      "service_type": "standard",
      "shipping_type": "parcel",
      "price": 11000,
      "type": "ez"
    }
  ]
}
```

---

## 5. Konfigurasi Lingkungan Backend & Arcane

Variabel lingkungan berikut telah diselaraskan pada `.env.example` repositori dan siap diinjeksikan pada container backend:

```env
# Shipping & Logistics (Biteship Testing Mode / Sandbox)
BITESHIP_API_KEY=biteship_test.your-biteship-test-api-key
BITESHIP_ENV=sandbox
BITESHIP_ORIGIN_POSTAL_CODE=69112
```

Langkah integrasi lanjutan pada Sprint 4:
1. Pembuatan endpoint backend `POST /api/v1/shipping/rates` untuk melayani panggilan perhitungan ongkir dari aplikasi pembeli.
2. Integrasi pilihan metode pengiriman pada checkout keranjang belanja di antarmuka Flutter.
