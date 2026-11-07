#!/bin/sh
# Menjalankan linter statis untuk Go dan Flutter
set -e

echo "==> [1/2] Menjalankan analisis statis backend (Go Vet)..."
(cd backend && go vet ./...)

echo "==> [2/2] Menjalankan analisis statis frontend (Flutter Analyze)..."
(cd frontend/tomugo_app && flutter analyze)

echo "==> [SUKSES] Seluruh linter statis bersih tanpa isu!"
