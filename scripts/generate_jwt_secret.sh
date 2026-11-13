#!/usr/bin/env bash
# Generator Kunci Rahasia JWT Acak Kriptografis (256-bit Hex) untuk TOMUGO
set -euo pipefail

SECRET=$(openssl rand -hex 32)
echo "=========================================================="
echo "TOMUGO JWT Secret Generator (256-bit Cryptographic Entropy)"
echo "=========================================================="
echo "JWT_SECRET=${SECRET}"
echo "=========================================================="
echo "Tambahkan baris di atas ke file .env (lokal atau produksi)."
echo "Dilarang membagikan atau meng-commit file .env ke Git!"
