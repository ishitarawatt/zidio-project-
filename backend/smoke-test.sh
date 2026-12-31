#!/usr/bin/env bash
# Checks a running Keystone API that has the demo data loaded.
# Usage: ./smoke-test.sh [address]
set -euo pipefail
API="${1:-http://localhost:8080}"
TMP=$(mktemp -d)
fail() { echo "FAIL: $1"; exit 1; }
pass() { echo "ok    $1"; }

login() {
  curl -fsS "$API/api/auth/login" -H 'Content-Type: application/json' \
    -d "{\"email\":\"$1\",\"password\":\"Password123!\"}" | jq -r .token
}
# call TOKEN METHOD PATH [BODY] -> prints the status code, saves the reply in $OUT
OUT="$TMP/reply"
call() {
  curl -sS -o "${OUT}" -w '%{http_code}' -X "$2" "$API$3" -H "Authorization: Bearer $1" \
    -H 'Content-Type: application/json' ${4:+-d "$4"}
}

MANAGER=$(login manager@keystone.demo)
TECH=$(login technician@keystone.demo)
OTHER=$(login technician2@keystone.demo)
[ -n "$MANAGER" ] && [ "$MANAGER" != null ] || fail "manager could not log in"
pass "demo users can log in"

[ "$(curl -s -o /dev/null -w '%{http_code}' "$API/api/work-orders")" != 200 ] || fail "jobs are visible without a login"
pass "jobs need a login"

# Ten jobs at once must get ten different codes
JOB='{"title":"Smoke test","description":"x","priority":"LOW","customerId":1,"siteId":1}'
for i in $(seq 10); do (OUT="$TMP/job$i"; call "$MANAGER" POST /api/work-orders "$JOB" > "$TMP/code$i") & done; wait
for i in $(seq 10); do [ "$(cat "$TMP/code$i")" = 200 ] || fail "job $i was refused: $(cat "$TMP/job$i")"; done
[ "$(cat "$TMP"/job?* | jq -r .code | sort -u | wc -l)" = 10 ] || fail "two jobs share a code"
pass "ten jobs created at once have ten different codes"

# Give one job to a technician, then check who may log work on it
ID=$(jq -r .id "$TMP/job1")
TECH_ID=$(curl -fsS "$API/api/work-orders?size=100" -H "Authorization: Bearer $TECH" | jq -r '.content[0].assignedToId')
[ "$(call "$MANAGER" POST "/api/work-orders/$ID/assign" "{\"technicianId\":$TECH_ID}")" = 200 ] || fail "assign: $(cat "$OUT")"
[ "$(call "$OTHER" POST "/api/work-orders/$ID/time" '{"minutes":5,"note":"x"}')" = 403 ] || fail "another technician could log time"
[ "$(call "$OTHER" POST "/api/work-orders/$ID/parts" '{"partId":1,"qtyUsed":1}')" = 403 ] || fail "another technician could log parts"
[ "$(call "$TECH" POST "/api/work-orders/$ID/time" '{"minutes":5,"note":"x"}')" = 200 ] || fail "the assigned technician could not log time: $(cat "$OUT")"
pass "only the assigned technician can log work"

# Each request asks for more than half of what is left, so only one can succeed.
# "part quantity" pairs for the demo stock: valve 11, wire 496, thermostat 14, fuse 195
for pair in "5 6" "6 250" "7 8" "8 100"; do
  read -r PART QTY <<< "$pair"
  for i in $(seq 8); do (OUT="$TMP/p$i"; call "$TECH" POST "/api/work-orders/$ID/parts" "{\"partId\":$PART,\"qtyUsed\":$QTY}" > "$TMP/s$i") & done; wait
  WON=0; for i in $(seq 8); do [ "$(cat "$TMP/s$i")" = 200 ] && WON=$((WON + 1)); done
  [ "$WON" = 1 ] || fail "$WON requests took stock that was enough for one (part $PART)"
done
pass "when eight requests race for the last stock, only one gets it"

# Browsers are told which websites may call the API
curl -s -o /dev/null -D - "$API/api/auth/login" -X OPTIONS -H 'Origin: https://evil.example' -H 'Access-Control-Request-Method: POST' \
  | grep -qi '^access-control-allow-origin' && fail "an unknown website may call the API"
curl -s -o /dev/null -D - "$API/api/auth/login" -X OPTIONS -H 'Origin: http://localhost:5173' -H 'Access-Control-Request-Method: POST' \
  | grep -qi '^access-control-allow-origin: http://localhost:5173' || fail "the frontend may not call the API"
pass "only the known website may call the API"
echo "All checks passed"
