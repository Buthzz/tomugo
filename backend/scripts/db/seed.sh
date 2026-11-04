#!/bin/sh
# Mengisi data awal (seed) pengguna dan data referensi
set -e

DB_URL="${DATABASE_URL:-postgres://tomugo:password@localhost:5432/tomugo_db?sslmode=disable}"
SEED_DIR="$(cd "$(dirname "$0")/../../internal/infrastructure/database/seeds" && pwd)"

echo "==> Menjalankan seeding data di: $SEED_DIR"
for file in "$SEED_DIR"/*.sql; do
    if [ -f "$file" ]; then
        echo "--> Mengisi seed: $(basename "$file")"
        psql "$DB_URL" -f "$file"
    fi
done

echo "==> Seeding data selesai!"
