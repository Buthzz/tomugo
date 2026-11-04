#!/bin/sh
# Menjalankan migrasi database PostgreSQL ke versi terbaru
set -e

DB_URL="${DATABASE_URL:-postgres://tomugo:password@localhost:5432/tomugo_db?sslmode=disable}"
MIGRATION_DIR="$(cd "$(dirname "$0")/../../internal/infrastructure/database/migrations" && pwd)"

echo "==> Menjalankan migrasi database di: $MIGRATION_DIR"
for file in "$MIGRATION_DIR"/*.up.sql; do
    if [ -f "$file" ]; then
        echo "--> Menjalankan migrasi: $(basename "$file")"
        psql "$DB_URL" -f "$file"
    fi
done

echo "==> Seluruh migrasi database berhasil diterapkan!"
