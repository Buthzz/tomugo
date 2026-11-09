#!/bin/sh
# Script deployment mandiri Tomugo Backend (TMG-100)
set -e

echo "==> [Tomugo] Memulai alur deploy server backend..."
echo "1. Memeriksa dependensi Go..."
go mod tidy

echo "2. Membangun binary produksi..."
CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o bin/server cmd/server/main.go

echo "3. Build berhasil! Binary tersimpan di bin/server"
echo "==> Deploy selesai."
