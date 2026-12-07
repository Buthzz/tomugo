# Kebijakan Keamanan & Pencegahan OSINT (Security Policy)

## 1. Prinsip Dasar Zero-Secret & Zero-OSINT

Repositori TOMUGO menerapkan standar keamanan *12-Factor App* dan praktik terbaik industri untuk mencegah kebocoran kredensial, data pribadi (PII), maupun jejak OSINT di kode sumber, dokumentasi, koleksi API, Pull Request, Issue, serta riwayat commit Git:

1. **Dilarang Keras Memuat Secret di Kode atau Docs**:
   - Seluruh API key, token OAuth, JWT secret, DSN database, kredensial S3/Cloudflare R2, dan secret payment/shipping **wajib** disuntikkan melalui variabel lingkungan (`.env` lokal yang ter-ignore Git atau GitHub Actions Secrets).
   - Berkas `.env`, `.env.*` (kecuali `.env.example`), `.history/`, `*.pem`, `*.key`, `*.p12`, `*.jks`, `*.keystore`, dan `*.private.json` dilarang masuk ke repositori.
2. **Dilarang Memuat Identitas Pribadi & Metadata OSINT**:
   - Dilarang menaruh email pribadi/kampus asli, NIM, nomor telepon pribadi, Account ID layanan cloud, SHA-1 debug keystore personal, maupun path absolut sistem lokal pengembang (`/home/<user>/`, `C:\Users\<user>\`) di kode, seed SQL, mock data, PR, Issue, atau dokumentasi.
   - Seluruh seed, koleksi Bruno, OpenAPI example, dan test wajib memakai data sintetis generik (`@tomugo.com`, `@example.com`, `0812-3456-7890`, placeholder `<...>`).
3. **Privasi Identitas Commit Git (Mandatory Noreply)**:
   - Setiap kontributor **wajib** menggunakan alamat email `@users.noreply.github.com` pada konfigurasi Git sebelum melakukan commit (`git config user.email "<id>+<username>@users.noreply.github.com"`).

## 2. Gerbang Otomatis CI/CD (Defense-in-Depth)

Setiap Push dan Pull Request ke `develop` atau `main` wajib melewati seluruh gerbang keamanan berikut:

| Pipeline | Mekanisme Pemeriksaan | Peran Pencegahan |
| :--- | :--- | :--- |
| **`Security / OSINT, PII & Commit Privacy Guard`** | `./scripts/ci/osint-guard.sh` | Memblokir berkas terlarang (`.env`, `.history/`, `*.key`), pola OSINT/PII/NIM/token/path lokal, commit email non-noreply, dan ketidaksinkronan versi |
| **`Security / Secret & Credential Scanning`** | `gitleaks git --verbose` + `trufflehog --only-verified --fail` | Memindai seluruh riwayat commit dengan dua engine scanner berbeda (dual-tooling) |
| **`Security / Backend Vulnerability Check`** | `govulncheck ./...` | Memeriksa kerentanan CVE pada dependensi backend Go |
| **`CD / Pre-Release Security & OSINT Gate`** | `./scripts/ci/osint-guard.sh` + `gitleaks` + `trufflehog` | Mencegah image produksi atau binary rilis `main` dibangun jika lolos dari PR |

Panduan operasional lengkap tersedia di [`docs/setup/security-and-osint-policy.md`](docs/setup/security-and-osint-policy.md).

## 3. Pelaporan Kerentanan & Respons Insiden

- Jangan pernah memublikasikan detail kerentanan, token terekspos, atau kredensial nyata di GitHub Issues atau komentar PR publik.
- Laporkan temuan keamanan secara privat kepada maintainer proyek melalui kanal internal atau GitHub Security Advisories (*Report a vulnerability*).
- Jika terjadi kebocoran kredensial tidak sengaja, **wajib segera dilakukan rotasi secret di penyedia layanan terkait** (PostgreSQL/Neon, Cloudflare R2, Duitku, Biteship, Google OAuth, Slack/Jira) sebelum pembersihan riwayat Git menggunakan `git-filter-repo`.
