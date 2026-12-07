# Aturan Standar Keamanan, Anti-OSINT, & CI/CD Guardrails

Dokumen ini menjadi aturan wajib bagi seluruh kontributor TOMUGO agar repositori tetap bebas dari kebocoran kredensial, data pribadi (PII), maupun jejak OSINT.

---

## 1. Konfigurasi Git Wajib di Mesin Lokal (Sekali Setup)

Sebelum membuat commit pertama pada mesin baru atau workspace baru, pastikan konfigurasi email Git memakai alamat *noreply* GitHub:

```bash
git config --global user.name "<github-username>"
git config --global user.email "<github-id>+<github-username>@users.noreply.github.com"
```

Selain itu, aktifkan di pengaturan akun GitHub (`Settings -> Emails`):
- **Keep my email addresses private**
- **Block command line pushes that expose my email**

---

## 2. Aturan Kode, Konfigurasi, Seed, & Dokumentasi

| Kategori | Dilarang Di-commit | Standar yang Wajib Dipakai |
| :--- | :--- | :--- |
| **Rahasia & Kredensial** | File `.env`, `.history/`, `*.key`, `*.pem`, `*.jks`, `*.keystore`, token Telegram/Discord/OpenRouter/API key, password database nyata | Gunakan environment variable (`os.Getenv`), `.env` lokal ter-ignore, dan placeholder generik di `.env.example` |
| **Email & Identitas** | Email pribadi (`@gmail.com` pribadi), email kampus (`@student.*`), NIM, nomor HP pribadi, tautan lintas-akun pribadi | Data mock/seed/test generik (`owner@tomugo.com`, `kasir@tomugo.com`, `support@tomugo.com`, `0812-3456-7890`) |
| **Infrastruktur & Debug** | Cloudflare Account ID nyata, SHA-1 debug keystore pribadi, URL/SSH user server internal, path home OS (`/home/<user>/`, `C:\Users\<user>\`) | Placeholder `<cloudflare-account-id>`, `<debug-keystore-sha1>`, endpoint terkonfigurasi via env |
| **PR, Issue, & Komentar** | Menulis email asli, password sementara, log token, nomor telepon asli, atau tangkapan layar berkredensial | Sensor kredensial dan pakai placeholder deskriptif (`<owner-email>`) |

---

## 3. Verifikasi Lokal Wajib Sebelum Push (`Shift-Left Security`)

Sebelum mendorong branch atau membuat Pull Request ke `develop`, pengembang wajib menjalankan seluruh gerbang lokal berikut dari root repositori:

```bash
# 1. Pemeriksaan OSINT, PII, berkas terlarang, & privasi email commit
chmod +x ./scripts/ci/osint-guard.sh
./scripts/ci/osint-guard.sh

# 2. Linter & analisis statis (Go Vet + Flutter Analyze)
./scripts/ci/lint.sh

# 3. Pengujian otomatis penuh (Backend Go + Frontend Flutter)
./scripts/ci/test.sh

# 4. Pemindai secret ganda (jika terpasang secara lokal)
gitleaks git --verbose
trufflehog --no-update git "file://$(pwd)" --only-verified --fail
```

---

## 4. Penegakan Otomatis di Pipeline CI/CD

Aturan di atas ditegakkan secara otomatis dan bersifat *fail-fast* pada GitHub Actions:

1. **Workflow `Security` (`.github/workflows/security.yml`)** berjalan pada setiap `push` dan `pull_request` ke `develop` dan `main`, serta terjadwal mingguan:
   - `osint-and-privacy-guard`: menjalankan `./scripts/ci/osint-guard.sh`.
   - `secret-scan`: menjalankan `gitleaks git --verbose` dan `trufflehog --no-update git ... --only-verified --fail`.
   - `backend-vulnerability`: menjalankan `govulncheck ./...`.
2. **Workflow `CD` (`.github/workflows/cd.yml`)** pada branch `main`:
   - `security-precheck` menjadi syarat mutlak (`needs: security-precheck`) sebelum `build-and-package` mengompilasi binary backend dan membangun Docker image produksi.

---

## 5. Penanganan False Positive vs True Positive

- **False Positive** (misalnya string uji dummy berentropi sedang atau placeholder dokumentasi): evaluasi terlebih dahulu; jika dipastikan bukan kredensial nyata dan tidak memicu kebocoran PII, catat fingerprint spesifik pada `.gitleaksignore` disertai komentar alasan yang jelas tanpa menonaktifkan rule global.
- **True Positive** (kredensial/secret nyata sempat ter-commit):
  1. **Rotasi segera** kunci/token/password di dashboard penyedia terkait.
  2. Hapus jejak dari seluruh riwayat Git dengan `git-filter-repo` dan lakukan pembaruan paksa (`force-push`) pada branch dan tag terkait setelah koordinasi tim.
  3. Verifikasi ulang seluruh repositori dengan `osint-guard.sh`, `gitleaks`, dan `trufflehog`.
