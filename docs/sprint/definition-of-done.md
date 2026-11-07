# Definition of Done (DoD) — Proyek Tomugo

Definition of Done (DoD) adalah seperangkat kriteria standar yang wajib dipenuhi oleh setiap item pekerjaan (User Story, Task, Enabler, Bugfix) sebelum dapat dianggap **selesai** (*Done*) dan digabungkan ke branch utama repositori.

Standar ini memastikan seluruh hasil kerja tim Tomugo memiliki kualitas tinggi, terdokumentasi rapi, teruji secara mandiri, dan bebas dari regresi.

---

## 4 Poin Kunci Definition of Done (DoD)

Setiap Pull Request (PR) dan tiket Jira wajib memenuhi **4 poin utama** berikut:

### 1. Kriteria Penerimaan Terpenuhi (Acceptance Criteria Verified)
- Seluruh kriteria penerimaan (*Acceptance Criteria*) yang tertera pada kartu User Story / Task di Jira telah diimplementasikan secara penuh.
- Batasan peran pengguna (RBAC: *Owner*, *Kasir*, *Pembeli*) divalidasi dan berfungsi sesuai spesifikasi kontrak (OpenAPI / SRS).
- Fitur tidak menyisakan *placeholder*, fungsi *dummy* tanpa penanganan error, atau kode sementara yang belum tuntas.

### 2. Pengujian Mandiri Lulus 100% & Analisis Statis Bersih (Automated QA & Zero Lint)
- **Backend (Golang)**:
  - Seluruh pengujian unit dan integrasi lulus 100% via `go test -v ./...`.
  - Analisis statis bersih tanpa *warning* atau *error* via `go vet ./...`.
- **Frontend (Flutter)**:
  - Seluruh pengujian widget dan unit lulus 100% via `flutter test`.
  - Analisis statis bersih tanpa *issues* via `flutter analyze`.
- **Infrastruktur & Keamanan**:
  - Tidak ada *secret*, *password*, *API key*, atau token yang di-commit ke Git (wajib memakai variabel lingkungan di `.env` yang ter-ignore).
  - Skema database tervalidasi via migrasi PostgreSQL v18.

### 3. Review & Approval Sesuai Aturan Tim (Peer Review & Branch Protection)
- PR diajukan menggunakan judul berformat *Conventional Commits* dalam Bahasa Indonesia dan menyertakan kode tiket Jira (contoh: `feat(store): kelola data barang [TMG-23]`).
- Memperoleh minimal **dua persetujuan (*approvals*)** dari anggota tim sebelum dapat di-merge.
- Mematuhi aturan kepemilikan kode di `.github/CODEOWNERS`:
  - Perubahan backend wajib di-review oleh penanggung jawab utama (Fajar) atau pendukung (Syadat).
  - Perubahan frontend wajib di-review oleh penanggung jawab utama (Zakaria) atau pendukung (Rafli).
- Bebas dari *merge conflict* dengan branch target (`develop` atau `main`). Jika terjadi konflik, diselesaikan oleh pemilik area utama.

### 4. Integrasi CI/CD Hijau & Keterlacakan Jira (CI/CD Passed & Jira Traceability)
- Seluruh tahapan otomatisasi GitHub Actions CI (`backend-test`, `frontend-test`, `lint`) berstatus **Pass** (centang hijau).
- Perubahan berhasil di-merge ke branch tujuan (`develop` dengan *squash merge*, atau `main` dengan *merge commit* pada PR rilis).
- Branch kerja sementara dihapus setelah PR berhasil di-merge.
- Tiket Jira terkait diperbarui statusnya (*In Review* / *Done*), dilengkapi ringkasan pengujian dan tautan PR/commit di kolom komentar.

---

## Kriteria Tambahan untuk Rilis Sprint ke `main` (Definition of Release)
Khusus untuk rilis sprint (contoh: rilis `v0.1.0` pada branch `main`):
1. Seluruh PR sprint telah terintegrasi di `develop`.
2. Pengujian regresi menyeluruh (*cross-QA*) di `develop` berstatus lulus 100%.
3. Nol (*zero*) bug berprioritas *High* atau *Highest* yang masih terbuka.
4. PR `develop` ke `main` disetujui minimal dua *reviewer*.
5. Git tag rilis dibuat (contoh: `v0.1.0`).
6. Deploy ke server uji publik HTTPS berhasil dan *smoke test* endpoint `/health` serta alur utama berfungsi sempurna.
