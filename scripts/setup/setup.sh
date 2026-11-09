#!/bin/sh
# Setup awal environment lokal untuk pengembang Tomugo
set -e

echo "==> [Tomugo] Memeriksa dan menyiapkan environment lokal..."

# Copy .env jika belum ada
if [ ! -f backend/.env ] && [ -f backend/.env.example ]; then
    echo "--> Membuat backend/.env dari .env.example"
    cp backend/.env.example backend/.env
fi

# Tidy Go dependencies
echo "--> Memeriksa dependensi backend Go..."
(cd backend && go mod tidy)

# Flutter pub get
if command -v flutter >/dev/null 2>&1; then
    echo "--> Memeriksa dependensi frontend Flutter..."
    (cd frontend/tomugo_app && flutter pub get)
fi

echo "==> [SUKSES] Setup environment lokal selesai!"
