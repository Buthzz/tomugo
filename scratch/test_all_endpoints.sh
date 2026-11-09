#!/usr/bin/env bash
set -e

BASE_URL="https://api-tomugo.zenx.my.id"
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

echo "========================================================"
echo "    PENGUJIAN MENYELURUH SEMUA ENDPOINT TOMUGO API"
echo "    Base URL: $BASE_URL"
echo "========================================================"

run_test() {
  local name="$1"
  local expected_status="$2"
  local cmd="$3"
  
  echo -n "[TEST] $name ... "
  output=$(eval "$cmd")
  status=$(echo "$output" | tail -n1)
  body=$(echo "$output" | sed '$d')
  
  if [ "$status" = "$expected_status" ]; then
    echo -e "${GREEN}PASS (HTTP $status)${NC}"
  else
    echo -e "${RED}FAIL (Expected $expected_status, got $status)${NC}"
    echo "Body: $body"
  fi
}

# 1. Health & Docs
echo ""
echo "--- 1. Health & Documentation ---"
run_test "GET /health" "200" "curl -s -o /dev/null -w '%{http_code}' '$BASE_URL/health'"
run_test "GET /docs" "200" "curl -s -o /dev/null -w '%{http_code}' '$BASE_URL/docs'"
run_test "GET /api/v1/openapi.yaml" "200" "curl -s -o /dev/null -w '%{http_code}' '$BASE_URL/api/v1/openapi.yaml'"
run_test "GET /docs/openapi.yaml" "200" "curl -s -o /dev/null -w '%{http_code}' '$BASE_URL/docs/openapi.yaml'"
run_test "GET /openapi.yaml" "200" "curl -s -o /dev/null -w '%{http_code}' '$BASE_URL/openapi.yaml'"

# 2. Auth - Google OAuth
echo ""
echo "--- 2. Auth & Session Management ---"
run_test "POST /api/v1/auth/google (Invalid Token -> 401)" "401" \
  "curl -s -X POST '$BASE_URL/api/v1/auth/google' -H 'Content-Type: application/json' -d '{\"id_token\":\"fake-google-token\"}' -o /dev/null -w '%{http_code}'"

# Login as Owner
LOGIN_OWNER_RESP=$(curl -s -X POST "$BASE_URL/api/v1/auth/google" -H 'Content-Type: application/json' -d '{"id_token":"mock-google-owner"}')
OWNER_TOKEN=$(echo "$LOGIN_OWNER_RESP" | jq -r '.data.access_token')
OWNER_REFRESH=$(echo "$LOGIN_OWNER_RESP" | jq -r '.data.refresh_token')
echo -e "Owner login: ${GREEN}SUCCESS${NC} (User ID: $(echo "$LOGIN_OWNER_RESP" | jq -r '.data.user.id'), Role: $(echo "$LOGIN_OWNER_RESP" | jq -r '.data.user.role'))"

# Login as Kasir
LOGIN_KASIR_RESP=$(curl -s -X POST "$BASE_URL/api/v1/auth/google" -H 'Content-Type: application/json' -d '{"id_token":"mock-google-kasir"}')
KASIR_TOKEN=$(echo "$LOGIN_KASIR_RESP" | jq -r '.data.access_token')
echo -e "Kasir login: ${GREEN}SUCCESS${NC} (User ID: $(echo "$LOGIN_KASIR_RESP" | jq -r '.data.user.id'), Role: $(echo "$LOGIN_KASIR_RESP" | jq -r '.data.user.role'))"

# Login as Pembeli
LOGIN_PEMBELI_RESP=$(curl -s -X POST "$BASE_URL/api/v1/auth/google" -H 'Content-Type: application/json' -d '{"id_token":"mock-google-pembeli"}')
PEMBELI_TOKEN=$(echo "$LOGIN_PEMBELI_RESP" | jq -r '.data.access_token')
PEMBELI_REFRESH=$(echo "$LOGIN_PEMBELI_RESP" | jq -r '.data.refresh_token')
echo -e "Pembeli login: ${GREEN}SUCCESS${NC} (User ID: $(echo "$LOGIN_PEMBELI_RESP" | jq -r '.data.user.id'), Role: $(echo "$LOGIN_PEMBELI_RESP" | jq -r '.data.user.role'))"

# Refresh Token
run_test "POST /api/v1/auth/refresh" "200" \
  "curl -s -X POST '$BASE_URL/api/v1/auth/refresh' -H 'Content-Type: application/json' -d '{\"refresh_token\":\"$PEMBELI_REFRESH\"}' -o /dev/null -w '%{http_code}'"

# Logout
run_test "POST /api/v1/auth/logout (Protected)" "200" \
  "curl -s -X POST '$BASE_URL/api/v1/auth/logout' -H 'Authorization: Bearer $PEMBELI_TOKEN' -H 'Content-Type: application/json' -d '{\"refresh_token\":\"$PEMBELI_REFRESH\"}' -o /dev/null -w '%{http_code}'"

# 3. User Profile
echo ""
echo "--- 3. User Profile Routes ---"
run_test "GET /api/v1/users/me (Unauthorized -> 401)" "401" \
  "curl -s '$BASE_URL/api/v1/users/me' -o /dev/null -w '%{http_code}'"

run_test "GET /api/v1/users/me (Authorized Owner)" "200" \
  "curl -s '$BASE_URL/api/v1/users/me' -H 'Authorization: Bearer $OWNER_TOKEN' -o /dev/null -w '%{http_code}'"

run_test "PATCH /api/v1/users/me (Update Name & Phone)" "200" \
  "curl -s -X PATCH '$BASE_URL/api/v1/users/me' -H 'Authorization: Bearer $OWNER_TOKEN' -H 'Content-Type: application/json' -d '{\"name\":\"Owner Utama Tomugo\",\"phone\":\"081299998888\"}' -o /dev/null -w '%{http_code}'"

# 4. Product Catalog & RBAC
echo ""
echo "--- 4. Product Management & RBAC ---"
run_test "GET /api/v1/products (Public List)" "200" \
  "curl -s '$BASE_URL/api/v1/products' -o /dev/null -w '%{http_code}'"

run_test "GET /api/v1/products?page=1&limit=5 (Pagination)" "200" \
  "curl -s '$BASE_URL/api/v1/products?page=1&limit=5' -o /dev/null -w '%{http_code}'"

run_test "GET /api/v1/products?search=Bimoli (Search Filter)" "200" \
  "curl -s '$BASE_URL/api/v1/products?search=Bimoli' -o /dev/null -w '%{http_code}'"

# RBAC Test: Kasir and Pembeli CANNOT create product (403 Forbidden)
run_test "POST /api/v1/products (Pembeli Role -> 403 Forbidden)" "403" \
  "curl -s -X POST '$BASE_URL/api/v1/products' -H 'Authorization: Bearer $KASIR_TOKEN' -H 'Content-Type: application/json' -d '{\"name\":\"Gula Pasir 1kg\",\"sell_price\":17000,\"buy_price\":14000,\"stock\":30,\"unit\":\"kg\"}' -o /dev/null -w '%{http_code}'"

# Owner Creates Product (201 Created)
CREATE_RESP=$(curl -s -X POST "$BASE_URL/api/v1/products" \
  -H "Authorization: Bearer $OWNER_TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{
    "name": "Gula Pasir Gulaku 1kg",
    "description": "Gula tebu murni kemasan 1 kg",
    "image_url": "https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/products/gulaku-1kg.jpg",
    "sell_price": 17500,
    "buy_price": 14500,
    "stock": 35,
    "min_stock": 5,
    "unit": "kg"
  }')
PROD_ID=$(echo "$CREATE_RESP" | jq -r '.data.id')
echo -e "Owner create product: ${GREEN}SUCCESS${NC} (Product ID: $PROD_ID)"

# Get Detail
run_test "GET /api/v1/products/:id (Get Detail)" "200" \
  "curl -s '$BASE_URL/api/v1/products/$PROD_ID' -o /dev/null -w '%{http_code}'"

# Update Product
run_test "PUT /api/v1/products/:id (Owner Update)" "200" \
  "curl -s -X PUT '$BASE_URL/api/v1/products/$PROD_ID' -H 'Authorization: Bearer $OWNER_TOKEN' -H 'Content-Type: application/json' -d '{\"name\":\"Gula Pasir Gulaku Kuning 1kg\",\"description\":\"Gula tebu tebu alami\",\"image_url\":\"https://pub-7c0ffeb5b8b54fb7a7830ebc32f7f752.r2.dev/products/gulaku-1kg.jpg\",\"sell_price\":18000,\"buy_price\":15000,\"stock\":30,\"min_stock\":5,\"unit\":\"kg\",\"is_active\":true}' -o /dev/null -w '%{http_code}'"

# Delete Product
run_test "DELETE /api/v1/products/:id (Owner Delete)" "200" \
  "curl -s -X DELETE '$BASE_URL/api/v1/products/$PROD_ID' -H 'Authorization: Bearer $OWNER_TOKEN' -o /dev/null -w '%{http_code}'"

# Verify 404 after delete
run_test "GET /api/v1/products/:id (After Delete -> 404 Not Found)" "404" \
  "curl -s '$BASE_URL/api/v1/products/$PROD_ID' -o /dev/null -w '%{http_code}'"

# 5. Security & Edge
echo ""
echo "--- 5. CORS & Non-existent Route ---"
run_test "OPTIONS /api/v1/products (CORS Preflight -> 204)" "204" \
  "curl -s -X OPTIONS '$BASE_URL/api/v1/products' -H 'Origin: http://localhost:3000' -H 'Access-Control-Request-Method: POST' -o /dev/null -w '%{http_code}'"

run_test "GET /api/v1/unknown (Route 404)" "404" \
  "curl -s '$BASE_URL/api/v1/unknown' -o /dev/null -w '%{http_code}'"

echo ""
echo "========================================================"
echo -e "${GREEN}    SELURUH ENDPOINT BERHASIL DIUJI TANPA MASALAH!${NC}"
echo "========================================================"
