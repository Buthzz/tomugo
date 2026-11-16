# Changelog

Semua perubahan pada proyek TOMUGO (Toko Muttoyah Go) dicatat di berkas ini sesuai format Conventional Commits.

## [2.0.0] - 2026-11-16 (Penutupan Sprint 1 & Sprint 2)

### Added
- docs(srs): implementasi spesifikasi kebutuhan formal standar **IEEE Std 830-1998** lengkap (Bab 1, 2, 3, dan Lampiran A-C) pada `docs/architecture/srs.md` dan salinan kanonikal `SRS.md`.
- docs(sprint): tandai seluruh user story dan task Sprint 1 dan Sprint 2 sebagai **100% Selesai & Ditutup (*Done & Closed*)** pada `docs/sprint/sprint-1.md`, `docs/sprint/sprint-2.md`, dan `docs/sprint/backlog.md`.
- docs(architecture): selaraskan ERD (`docs/architecture/erd.md`) dan DFD (`docs/architecture/data-flow.md`) mencakup 9 tabel relasional inti (`store_settings`, `users`, `sessions`, `products`, `stock_movements`, `transactions`, `transaction_items`, `orders`, `order_items`).
- docs(api): perbarui panduan koleksi Bruno (`docs/api/README.md`) dengan Bru Markup Language standar industri serta Scalar API Reference di `/docs`.

### Changed
- refactor(brand): selaraskan identitas resmi merek menjadi **TOMUGO (Toko Muttoyah Go)** di seluruh dokumentasi proyek.
- refactor(domain): arahkan endpoint produksi ke `https://api-tomugo.zenx.my.id` dan penyimpanan Cloudflare R2 ke `https://r2-tomugo.zenx.my.id`.
- refactor(tickets): eliminasi total kode akademik tiket menjadi tiket kanonikal Jira `TMG-*`.

### Verified
- test(quality-gates): Go backend unit & integration tests **100% Passed**.
- test(quality-gates): Flutter analyze **0 issues** dan Flutter test **178/178 Passed**.
- sec(git-hygiene): Bebas 100% dari kebocoran token rahasia (*zero secret leak*).
