#!/bin/sh
# Menjalankan seluruh pengujian unit & integrasi untuk Go dan Flutter (QA Mandiri)
set -e

echo "==> [1/2] Menjalankan pengujian backend (Golang)..."
(cd backend && go test -v ./...)

echo "==> [2/2] Menjalankan pengujian frontend (Flutter)..."
(cd frontend/tomugo_app && flutter test)

echo "==> [SUKSES] Seluruh pengujian otomatis lolos 100%!"
