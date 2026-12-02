#!/usr/bin/env bash
# Smoke tests for the /libros CRUD over HTTPS using the local CA
# Usage: EMAIL=alumno@tec.mx PASSWORD=... ./test_api.sh
set -uo pipefail

IP_VM="${IP_VM:-10.14.255.73}"
CA_DER="${CA_DER:-$(dirname "$0")/../Biblioteca/Biblioteca/Resources/ca.cer}"
CA=$(mktemp)
trap 'rm -f "$CA" /tmp/last_body' EXIT
# curl needs the CA in PEM; the app bundles it as DER
openssl x509 -inform der -in "$CA_DER" -out "$CA"
API="https://${IP_VM}"
JSON="Content-Type: application/json"
: "${EMAIL:?Set EMAIL}"
: "${PASSWORD:?Set PASSWORD}"

pass=0
fail=0

# Compares an expected HTTP status with the actual one
check() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$actual" = "$expected" ]; then
    echo "[OK]   $desc ($actual)"
    pass=$((pass+1))
  else
    echo "[FAIL] $desc (expected=$expected, got=$actual)"
    fail=$((fail+1))
  fi
}

# Sends a request and prints only the HTTP status; body goes to /tmp/last_body
status() {
  curl -s --cacert "$CA" -o /tmp/last_body -w "%{http_code}" "$@"
}

LOGIN_BODY=$(jq -n --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p}')
TOKEN=$(curl -s --cacert "$CA" -H "$JSON" -d "$LOGIN_BODY" "$API/login" | jq -r .token)
[ -n "$TOKEN" ] && [ "$TOKEN" != "null" ] && check "login returns token" yes yes || check "login returns token" yes no
AUTH="Authorization: Bearer $TOKEN"

check "GET without token" 401 "$(status "$API/libros")"
check "GET with invalid token" 401 "$(status -H "Authorization: Bearer abc.def.ghi" "$API/libros")"
check "GET with token" 200 "$(status -H "$AUTH" "$API/libros")"

check "POST valid book" 201 "$(status -H "$AUTH" -H "$JSON" -d '{"titulo":"Test","autor":"Script"}' "$API/libros")"
NEW_ID=$(jq -r .id /tmp/last_body)
check "POST empty title" 400 "$(status -H "$AUTH" -H "$JSON" -d '{"titulo":"","autor":"Script"}' "$API/libros")"

check "PUT existing book" 200 "$(status -X PUT -H "$AUTH" -H "$JSON" -d '{"titulo":"Test 2","autor":"Script"}' "$API/libros/$NEW_ID")"
check "PUT missing book" 404 "$(status -X PUT -H "$AUTH" -H "$JSON" -d '{"titulo":"X","autor":"Y"}' "$API/libros/999999")"
check "PUT SQL injection id" 400 "$(status -X PUT -H "$AUTH" -H "$JSON" -d '{"titulo":"X","autor":"Y"}' "$API/libros/1%20OR%201=1")"

check "DELETE SQL injection id" 400 "$(status -X DELETE -H "$AUTH" "$API/libros/1;DROP%20TABLE%20libros")"
check "DELETE existing book" 204 "$(status -X DELETE -H "$AUTH" "$API/libros/$NEW_ID")"
check "DELETE same book again" 404 "$(status -X DELETE -H "$AUTH" "$API/libros/$NEW_ID")"
check "DELETE without token" 401 "$(status -X DELETE "$API/libros/1")"

echo "Passed: $pass  Failed: $fail"
[ "$fail" -eq 0 ]
