#!/bin/sh
# Mengecek ketersediaan endpoint /health server uji
set -e

HOST="${1:-http://localhost:8080}"
echo "==> Mengecek status healthcheck di $HOST/health..."

RESPONSE=$(curl -s -o /dev/null -w "%{http_code}" "$HOST/health" || echo "000")

if [ "$RESPONSE" = "200" ]; then
    echo "==> Server aktif dan sehat (HTTP 200 OK)!"
    exit 0
else
    echo "==> Error: Server tidak sehat atau tidak dapat dijangkau (HTTP $RESPONSE)!"
    exit 1
fi
