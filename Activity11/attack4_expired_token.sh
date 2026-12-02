#!/usr/bin/env bash
# Attack 4: reuse a token after it expires (run on the VM from ~/app-node)
set -uo pipefail

IP_VM="${IP_VM:-10.14.255.73}"
CA="${CA:-$HOME/certs/ca.crt}"
API="https://${IP_VM}"
JSON="Content-Type: application/json"
EMAIL="${EMAIL:-alumno@tec.mx}"
PASSWORD="${PASSWORD:-ClaveSegura123}"

# Recreates node-server with the given token lifetime
run_server() {
  docker rm -f node-server >/dev/null
  docker run -d --name node-server --network app-network --env-file .env "$@" node-app >/dev/null
  docker restart nginx-proxy >/dev/null
  sleep 3
}

echo "== Restarting node-server with JWT_EXPIRES_IN=10s =="
run_server -e JWT_EXPIRES_IN=10s
trap 'echo "== Restoring node-server with .env values =="; run_server' EXIT

echo "== Stealing a valid token (login) =="
STOLEN_TOKEN=$(curl -s --cacert "$CA" -H "$JSON" \
  -d "{\"email\":\"$EMAIL\",\"password\":\"$PASSWORD\"}" "$API/login" | jq -r .token)
echo "Token: ${STOLEN_TOKEN:0:40}..."

echo "== Using it right away =="
curl -si --cacert "$CA" "$API/libros" -H "Authorization: Bearer $STOLEN_TOKEN" | head -1

echo "== Waiting 12 seconds =="
sleep 12

echo "== Reusing the expired token =="
curl -si --cacert "$CA" "$API/libros" -H "Authorization: Bearer $STOLEN_TOKEN" | grep -E "^HTTP|error"
