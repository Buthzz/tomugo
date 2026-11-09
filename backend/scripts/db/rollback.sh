#!/bin/sh
# Melakukan rollback migrasi database PostgreSQL
set -e

DB_URL="${DATABASE_URL:-postgres://tomugo:password@localhost:5432/tomugo_db?sslmode=disable}"
MIGRATION_DIR="$(cd "$(dirname "$0")/../../internal/infrastructure/database/migrations" && pwd)"

echo "==> Melakukan rollback migrasi database di: $MIGRATION_DIR"
for file in $(ls -r "$MIGRATION_DIR"/*.down.sql); do
    if [ -f "$file" ]; then
        echo "--> Menjalankan rollback: $(basename "$file")"
        psql "$DB_URL" -f "$file"
    fi
done

echo "==> Seluruh rollback database berhasil dijalankan!"
