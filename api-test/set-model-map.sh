#!/usr/bin/env bash
# Tests model map management: PUT (full replace), PATCH (merge), and entry removal.
# Override any variable via env: BASE_URL=... ADMIN_EMAIL=... ./set-model-map.sh
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8000}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@example.com}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-changeme}"

GREEN='\033[0;32m'; RED='\033[0;31m'; CYAN='\033[0;36m'; NC='\033[0m'
pass() { echo -e "${GREEN}✓ $1${NC}"; }
fail() { echo -e "${RED}✗ $1${NC}"; exit 1; }
step() { echo -e "\n${CYAN}── $1${NC}"; }

get_map() {
  curl -sf "$BASE_URL/api/llmgw/config/model-map" -H "Authorization: Bearer $TOKEN"
}

# ── 1. Login ──────────────────────────────────────────────────────────────────
step "Login as admin ($ADMIN_EMAIL)"
LOGIN=$(curl -sf -X POST "$BASE_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$ADMIN_PASSWORD\"}")

TOKEN=$(echo "$LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
[ -n "$TOKEN" ] && pass "Got JWT token" || fail "Login failed: $LOGIN"

# ── 2. PUT — full replace ─────────────────────────────────────────────────────
step "PUT /api/llmgw/config/model-map (full replace)"
HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -X PUT "$BASE_URL/api/llmgw/config/model-map" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "model_map": {
      "claude-opus-4-8":           "azure/gpt-5",
      "claude-sonnet-4-6":         "azure/gpt-4.1",
      "claude-haiku-4-5-20251001": "azure/gpt-4.1-mini"
    }
  }')

[ "$HTTP_STATUS" -eq 204 ] && pass "PUT accepted (HTTP 204)" || fail "Unexpected status: $HTTP_STATUS"

MAP=$(get_map)
echo "$MAP" | python3 -m json.tool
python3 - <<EOF
import json
m = json.loads('''$MAP''')
assert m.get("claude-opus-4-8")           == "azure/gpt-5",       f"opus wrong: {m}"
assert m.get("claude-sonnet-4-6")         == "azure/gpt-4.1",    f"sonnet wrong: {m}"
assert m.get("claude-haiku-4-5-20251001") == "azure/gpt-4.1-mini", f"haiku wrong: {m}"
assert len(m) == 3, f"expected 3 entries, got {len(m)}"
print("PUT verified — 3 entries")
EOF
pass "Full map set correctly"

# ── 3. PATCH — add/update an entry ───────────────────────────────────────────
step "PATCH /api/llmgw/config/model-map (add one entry)"
PATCH_RESP=$(curl -sf -X PATCH "$BASE_URL/api/llmgw/config/model-map" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"model_map": {"claude-sonnet-4-6": "azure/gpt-4.5"}}')

echo "$PATCH_RESP" | python3 -m json.tool
python3 - <<EOF
import json
m = json.loads('''$PATCH_RESP''')
assert m.get("claude-sonnet-4-6")         == "azure/gpt-4.5",     f"patch update wrong: {m}"
assert m.get("claude-opus-4-8")           == "azure/gpt-5",        f"opus untouched: {m}"
assert m.get("claude-haiku-4-5-20251001") == "azure/gpt-4.1-mini", f"haiku untouched: {m}"
assert len(m) == 3, f"expected 3 entries, got {len(m)}"
print("PATCH update verified — sonnet remapped, others untouched")
EOF
pass "PATCH update correct"

# ── 4. PATCH — remove an entry ────────────────────────────────────────────────
step "PATCH /api/llmgw/config/model-map (remove haiku via null)"
PATCH_RESP=$(curl -sf -X PATCH "$BASE_URL/api/llmgw/config/model-map" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"model_map": {"claude-haiku-4-5-20251001": null}}')

echo "$PATCH_RESP" | python3 -m json.tool
python3 - <<EOF
import json
m = json.loads('''$PATCH_RESP''')
assert "claude-haiku-4-5-20251001" not in m, f"haiku should be removed: {m}"
assert len(m) == 2, f"expected 2 entries, got {len(m)}"
print("PATCH removal verified — haiku removed")
EOF
pass "Entry removed via null"

# ── 5. Restore full map ───────────────────────────────────────────────────────
step "PUT /api/llmgw/config/model-map (restore)"
curl -sf -X PUT "$BASE_URL/api/llmgw/config/model-map" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "model_map": {
      "claude-opus-4-8":           "azure/gpt-5",
      "claude-sonnet-4-6":         "azure/gpt-4.1",
      "claude-haiku-4-5-20251001": "azure/gpt-4.1-mini"
    }
  }' > /dev/null

pass "Final map restored"
echo ""
get_map | python3 -m json.tool

echo -e "\n${GREEN}All tests passed.${NC}"
