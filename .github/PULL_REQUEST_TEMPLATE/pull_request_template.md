### Tiket Jira Terkait
- Tiket: `TMG-`

### Tipe Perubahan
- [ ] `feat`: Penambahan fitur baru
- [ ] `fix`: Perbaikan bug
- [ ] `refactor`: Refaktorisasi kode tanpa mengubah logika
- [ ] `test`: Penambahan atau perbaikan unit/integration test
- [ ] `docs`: Pembaruan dokumentasi
- [ ] `chore`: Pembaruan konfigurasi atau dependensi

### Ringkasan Perubahan
Jelaskan perubahan kode apa saja yang dilakukan dalam PR ini:
- 

### Checklist Definition of Done (DoD - 4 Poin)
- [ ] **1. Kriteria Penerimaan Terpenuhi**: Fitur sesuai *Acceptance Criteria* tiket Jira dan RBAC tervalidasi.
- [ ] **2. QA Mandiri & Linter Bersih**:
  - [ ] Go: `go test -v ./...` lulus dan `go vet ./...` bersih (0 issues).
  - [ ] Flutter: `flutter test` lulus dan `flutter analyze` bersih (no issues).
  - [ ] Keamanan & Anti-OSINT: `./scripts/ci/osint-guard.sh` lulus, tidak ada secret/API key/PII/email pribadi ter-commit (memakai `.env` & email `@users.noreply.github.com`), serta tidak memuat metadata sensitif di deskripsi/komentar PR.
- [ ] **3. Review & Approval**: Siap ditinjau oleh minimal 2 *reviewer* sesuai `.github/CODEOWNERS` dan bebas merge conflict.
- [ ] **4. CI/CD & Keterlacakan Jira**: Seluruh pipeline GitHub Actions hijau dan branch kerja siap di-merge (*squash merge* ke `develop`).

### Bukti Pengujian / QA Mandiri
*(Sertakan ringkasan output pengujian terminal atau tangkapan layar antarmuka jika terdapat perubahan UI Flutter)*
