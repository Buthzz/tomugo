# Panduan Kontribusi Tomugo

Dokumen ini berisi standar konvensi commit, alur percabangan (branching), dan aturan Pull Request untuk seluruh tim pengembang Tomugo.

## Konvensi Pesan Commit (Conventional Commits)

Format standar pesan commit:

```
<type>(<scope>): <deskripsi singkat>

[penjelasan detail / alasan jika diperlukan]

[referensi tiket / issue jika ada]
```

### Aturan Penulisan
- `type` dan `scope` selalu menggunakan huruf kecil (lowercase).
- Gunakan kalimat imperatif pada deskripsi (contoh: "tambah fitur", "perbaiki validasi", bukan "menambahkan" atau "sudah diperbaiki").
- Jangan akhiri baris judul dengan tanda titik.
- Panjang baris judul maksimal 72 karakter.

### Daftar Type yang Digunakan

| Type | Kapan Digunakan | Contoh |
| --- | --- | --- |
| feat | Penambahan fitur baru | feat(auth): tambah endpoint refresh token JWT |
| fix | Perbaikan bug atau error | fix(login): tangani error pointer null saat email kosong |
| docs | Perubahan dokumentasi saja | docs(api): perbarui spesifikasi OpenAPI |
| style | Format kode, spasi, titik koma (tanpa ubah logika) | style(button): rapikan indentasi widget |
| refactor | Refaktorisasi kode tanpa ubah fitur maupun fix | refactor(user): pisahkan validasi email ke helper |
| test | Tambah atau perbaiki unit / integration test | test(auth): tambah pengujian unit usecase login |
| chore | Pembaruan build, dependency, atau konfigurasi | chore(deps): perbarui dependensi gin ke versi terbaru |
| perf | Peningkatan performa kode atau query | perf(db): tambah indeks pada kolom email pengguna |
| ci | Konfigurasi CI/CD atau automation | ci: perbarui workflow testing GitHub Actions |
| build | Perubahan pada sistem build atau Docker | build(docker): optimasi Dockerfile multi-stage |

### Scope yang Berlaku di Proyek Tomugo

| Scope | Area Terkait |
| --- | --- |
| auth | Modul autentikasi dan otorisasi |
| user | Modul profil dan manajemen pengguna |
| home | Halaman atau modul beranda |
| onboarding | Alur onboarding pengguna baru |
| profile | Halaman profil akun |
| api | Lapisan handler HTTP dan routing backend |
| db | Migrasi skema database dan koneksi PostgreSQL |
| ui | Komponen antarmuka atau widget reusable |
| router | Routing dan navigasi aplikasi |
| theme | Desain sistem warna, tipografi, dan tema |
| config | Pengaturan environment dan konfigurasi aplikasi |
| infra | Konfigurasi Docker, Kubernetes, dan Terraform |
| ci | Pipeline GitHub Actions dan otomasi |
| docs | Berkas dokumentasi proyek |

## Strategi Percabangan (Branching Strategy)

Proyek ini terintegrasi dengan Jira (Project Key: `TGMU`). Setiap pembuatan branch wajib menyertakan kode tiket Jira agar otomatisasi status board berjalan.

```
main                          <- branch produksi (terlindungi, hanya via PR)
develop                       <- branch integrasi (terlindungi, hanya via PR)
feature/TGMU-<id>-<deskripsi> <- branch pengembangan fitur baru
fix/TGMU-<id>-<deskripsi>     <- branch perbaikan bug
refactor/TGMU-<id>-<deskripsi><- branch refaktorisasi
docs/TGMU-<id>-<deskripsi>    <- branch dokumentasi
```

### Contoh Penamaan Branch
- `feature/TGMU-10-halaman-login-flutter`
- `feature/TGMU-11-endpoint-register-gin`
- `fix/TGMU-25-koneksi-db-timeout`
- `refactor/TGMU-30-repositori-pengguna`

## Otomasi GitHub, Jira, dan Slack

Setiap aksi pada Pull Request akan memicu otomatisasi:

| Event GitHub | Status di Jira | Notifikasi Slack |
| --- | --- | --- |
| PR dibuat (opened) | In Progress -> In Review | Kanal #dev-prs |
| Permintaan review | Tetap In Review | Kanal #dev-prs (tag reviewer) |
| PR di-merge ke develop | In Review -> In Testing | Kanal #dev-prs |
| PR di-merge ke main | In Testing -> Done | Kanal #dev-deploy |
| PR ditutup tanpa merge | Kembali ke In Progress | - |
| CI gagal pada PR | - | Kanal #dev-alerts |

## Aturan Pull Request (PR)

1. Minimal satu anggota tim menyetujui (approve) sebelum PR dapat di-merge.
2. Seluruh status check CI (pengujian Flutter dan Go) wajib berhasil (hijau).
3. Judul PR mengikuti konvensi commit yang sama.
4. Gunakan squash merge untuk menggabungkan feature branch ke develop.
5. Gunakan merge commit saat menggabungkan develop ke main untuk rilis.
