.PHONY: help test lint dev dev-down run-backend run-frontend tidy clean

# Tampilkan bantuan perintah
help:
	@echo "Perintah Shortcut Tomugo:"
	@echo "  make test         - Jalankan seluruh pengujian Go dan Flutter (QA Mandiri)"
	@echo "  make lint         - Jalankan linter Go dan Flutter"
	@echo "  make dev          - Jalankan PostgreSQL lokal via Docker Compose"
	@echo "  make dev-down     - Hentikan PostgreSQL lokal"
	@echo "  make run-backend  - Jalankan server backend Go"
	@echo "  make run-frontend - Jalankan aplikasi Flutter"
	@echo "  make tidy         - Rapikan dependensi Go dan Flutter"

# Menjalankan QA mandiri seluruh proyek
test:
	@./scripts/ci/test.sh

# Menjalankan linter seluruh proyek
lint:
	@./scripts/ci/lint.sh

# Menjalankan database dev lokal
dev:
	docker compose -f docker-compose.dev.yml up -d

# Menghentikan database dev lokal
dev-down:
	docker compose -f docker-compose.dev.yml down

# Menjalankan backend
run-backend:
	cd backend && go run cmd/server/main.go

# Menjalankan frontend
run-frontend:
	cd frontend/tomugo_app && if [ -f .env ]; then flutter run --dart-define-from-file=.env; else flutter run; fi

# Merapikan dependensi
tidy:
	cd backend && go mod tidy
	cd frontend/tomugo_app && flutter pub get

# Membersihkan file build dan cache
clean:
	rm -rf backend/bin/ backend/coverage.out backend/coverage.html
	cd frontend/tomugo_app && flutter clean
