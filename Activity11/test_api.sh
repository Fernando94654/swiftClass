#!/usr/bin/env bash
# test_api.sh — Pruebas de humo de la API vía HTTPS (CA local)
set -uo pipefail
IP_VM="${IP_VM:-10.14.255.73}"
CA="${CA:-$HOME/certs/ca.crt}"
API="https://${IP_VM}"
JSON="Content-Type: application/json"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-AdminSegura123}"
pass=0
fail=0
check() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$actual" = "$expected" ]; then
    echo "[OK]   $desc (esperado=$expected, obtenido=$actual)"
    pass=$((pass+1))
  else
    echo "[FAIL] $desc (esperado=$expected, obtenido=$actual)"
    fail=$((fail+1))
  fi
}
echo "== 1. HTTP -> HTTPS redirect =="
CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://${IP_VM}/libros")
check "Redirección 301 en puerto 80" "301" "$CODE"
echo "== 2. Acceso sin token =="
CODE=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" "$API/libros")
check "Rechazo sin token" "401" "$CODE"
echo "== 3. Login usuario normal =="
RESP=$(curl -s --cacert "$CA" -X POST "$API/login" -H "$JSON" \
  -d '{"email":"alumno@tec.mx","password":"ClaveSegura123"}')
TOKEN=$(echo "$RESP" | jq -r .token)
if [ "$TOKEN" != "null" ] && [ -n "$TOKEN" ]; then
  echo "[OK]   Login devolvió token"
  pass=$((pass+1))
else
  echo "[FAIL] Login no devolvió token: $RESP"
  fail=$((fail+1))
fi
echo "== 4. Lectura de /libros con token =="
CODE=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" "$API/libros" \
  -H "Authorization: Bearer $TOKEN")
check "Lectura de libros autenticada" "200" "$CODE"
echo "== 5. Perfil con token =="
CODE=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" "$API/perfil" \
  -H "Authorization: Bearer $TOKEN")
check "Perfil autenticado" "200" "$CODE"
echo "== 6. Crear libro con usuario normal (debe fallar) =="
CODE=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" -X POST "$API/libros" \
  -H "Authorization: Bearer $TOKEN" -H "$JSON" \
  -d '{"titulo":"Prueba","autor":"Nadie"}')
check "Creación rechazada sin rol admin" "403" "$CODE"
echo "== 7. Login admin + creación de libro =="
ADMIN_RESP=$(curl -s --cacert "$CA" -X POST "$API/login" -H "$JSON" \
  -d '{"email":"admin@tec.mx","password":"'"$ADMIN_PASSWORD"'"}')
ADMIN=$(echo "$ADMIN_RESP" | jq -r .token)
CODE=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" -X POST "$API/libros" \
  -H "Authorization: Bearer $ADMIN" -H "$JSON" \
  -d '{"titulo":"Ficciones","autor":"Jorge Luis Borges"}')
check "Creación aceptada con rol admin" "201" "$CODE"
echo "== 8. Certificado sin --cacert debe ser rechazado =="
curl -sS -o /dev/null "$API/libros" 2>/tmp/curl_err.txt
if grep -qi "SSL certificate problem" /tmp/curl_err.txt; then
  echo "[OK]   curl sin --cacert rechaza el certificado de la CA local"
  pass=$((pass+1))
else
  echo "[FAIL] curl no rechazó el certificado sin --cacert"
  fail=$((fail+1))
fi
echo
echo "Resumen: $pass pruebas OK, $fail fallidas"

