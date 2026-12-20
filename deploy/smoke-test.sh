#!/usr/bin/env bash
# Creates, reads and deletes an account through the deployed service.
# NAMESPACE selects the environment (default: the current namespace).
set -euo pipefail

port=18080
kubectl ${NAMESPACE:+-n "$NAMESPACE"} port-forward service/accounts "$port:8080" >/dev/null &
trap 'kill $! 2>/dev/null' EXIT
url="http://localhost:$port"
curl -fsS --retry 10 --retry-delay 1 --retry-all-errors "$url/health"

# The service redirects HTTP to HTTPS; this header is what a TLS ingress sends.
https=(-H "X-Forwarded-Proto: https")
id=$(curl -fsS "${https[@]}" -H "Content-Type: application/json" \
  -d '{"name":"Ada","email":"ada@example.com","address":"1 Main St"}' \
  "$url/accounts" | python3 -c 'import json, sys; print(json.load(sys.stdin)["id"])')
curl -fsS "${https[@]}" "$url/accounts/$id" | grep -q '"Ada"'
curl -fsS "${https[@]}" -X DELETE "$url/accounts/$id"
code=$(curl -s -o /dev/null -w '%{http_code}' "${https[@]}" "$url/accounts/$id")
test "$code" = 404
echo "Smoke test passed"
