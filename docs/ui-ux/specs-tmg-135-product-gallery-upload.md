# Spesifikasi UI/UX & Integrasi — Upload Foto Produk dari Galeri Android (TMG-135)

**Developer:** Zakaria Mujur Prasetyo (`@ZekkCode`)  
**Scope:** `frontend/tomugo_app` (Form Tambah Barang & Ubah Barang Owner)  
**Terkait Tiket:** `TMG-135` (Upload & Tampilkan Foto Produk dari Cloudflare R2), `TMG-23` (Manajemen Barang Owner)

## 1. Latar Belakang & Keputusan UX

Product Owner meminta agar Pemilik Toko dapat memilih foto produk langsung dari **galeri HP Android** selain memilih dari katalog foto produk existing.

Perubahan utama pada komponen `ProductImagePickerField` di `AddProductPage` dan `EditProductPage`:
1. **Aksi Utama "Pilih dari Galeri"** (`btn_pick_gallery_image`, warna utama TOMUGO `#019FDE`) membuka Android Photo Picker melalui `image_picker` (`ImageSource.gallery`).
2. **Aksi Sekunder "Pilih foto" / "Ganti foto"** (`btn_pick_product_image`) tetap dipertahankan untuk memilih dari katalog foto produk existing (serta memuat shortcut *Pilih dari Galeri Perangkat* di bagian atas bottom sheet).
3. **Kompresi Cerdas Sisi Klien:** Foto galeri dikonfigurasi dengan `maxWidth: 1280`, `maxHeight: 1280`, dan `imageQuality: 85` untuk mengurangi ukuran berkas kamera tanpa merusak ketajaman label kemasan, sebelum dikonversi ke `.webp` oleh backend.
4. **Pratinjau Lokal Sebelum Disimpan:** Foto yang dipilih dari galeri langsung ditampilkan melalui `Image.memory` (`ProductThumbnail.previewBytes`) bersama nama file, ukuran berkas, dan badge `Galeri` agar pemilik dapat memverifikasi foto sebelum mengunggah atau menyimpan.
5. **Kontrol Ganti, Batalkan, dan Foto Awal:**
   - `Ganti dari Galeri`: mengganti foto galeri terpilih dengan foto lain.
   - `Batalkan foto` / `Hapus foto`: membatalkan foto galeri yang belum diunggah atau menghapus foto produk aktif.
   - `Foto awal` (khusus Ubah Barang): mengembalikan ke foto sebelumnya yang tersimpan di backend.

## 2. Validasi & Keamanan Berkas

Sebelum permintaan jaringan dikirim ke server, frontend memvalidasi:
- **Ekstensi berkas:** hanya `.webp`, `.png`, `.jpg`, `.jpeg`.
- **Ukuran berkas:** `> 0 byte` dan maksimal **5 MB** (`5 * 1024 * 1024` byte, selaras dengan batas `ProductHandler.UploadImage` pada backend).
- **Signature header biner (magic bytes):** memeriksa header JPEG (`FF D8 FF`), PNG (`89 50 4E 47 0D 0A 1A 0A`), atau WebP (`RIFF....WEBP`) untuk mencegah berkas palsu yang sekadar diganti ekstensinya.

## 3. Kontrak API Resmi & Penanganan Error

| Langkah | Endpoint Backend | Auth / Role | Payload / Respon |
| :--- | :--- | :--- | :--- |
| Unggah foto galeri | `POST /api/v1/products/upload-image` | Bearer JWT (`owner`) | `multipart/form-data`, field `image` → HTTP `201 { data: { image_url, key } }` |
| Simpan produk baru | `POST /api/v1/products` | Bearer JWT (`owner`) | JSON dengan `image_url` hasil upload R2 |
| Perbarui produk | `PUT /api/v1/products/:id` | Bearer JWT (`owner`) | JSON dengan `image_url` hasil upload R2 |
| Muat ulang saat buka halaman | `GET /api/v1/products/:id` | Bearer JWT (`owner`) | Mengembalikan `image_url` terbaru dari backend |

### Aturan Penanganan Error (Anti-Fake Success)
- **Progress Upload:** Menampilkan `LinearProgressIndicator` beserta persentase (`image_upload_progress`) serta menonaktifkan tombol submit selama upload berlangsung.
- **Kegagalan Server / Jaringan / Auth (`400`, `401`, `403`, `500`, offline, timeout):**
  - Tidak pernah menghasilkan URL gambar palsu atau menyimpan preview lokal sebagai URL produksi.
  - Menampilkan pesan error eksplisit dari server/jaringan (`image_upload_error`) bersama tombol **Coba unggah lagi** (`btn_retry_image_upload`).
  - Tidak menutup halaman dan tidak menampilkan notifikasi/banner sukses (`Perubahan tersimpan` / `berhasil ditambahkan`) selama upload atau simpan produk ditolak backend.
