#!/usr/bin/env bash
# End-to-end test for the token rate limiting feature.
#
# Flow:
#   1. Create a test user with a low token limit (500 tokens / 60 min window)
#   2. Create a virtual key for that user
#   3. Send a message — verify tokens are decremented in Redis
#   4. Exhaust the remaining budget with a second message (if needed)
#   5. Verify the third request is blocked with error SSE (not HTTP 429)
#   6. Cleanup
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8000}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@example.com}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-changeme}"

TEST_EMAIL="ratelimit-test@sandbox.local"
TEST_PASSWORD="changeme"
TOKEN_LIMIT=500
WINDOW_MINUTES=60

GREEN='\033[0;32m'; RED='\033[0;31m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; NC='\033[0m'
pass()  { echo -e "${GREEN}✓ $1${NC}"; }
fail()  { echo -e "${RED}✗ $1${NC}"; exit 1; }
step()  { echo -e "\n${CYAN}── $1${NC}"; }
info()  { echo -e "  ${YELLOW}$1${NC}"; }

REDIS=$(docker ps --filter name=redis -q | head -1)
[ -n "$REDIS" ] || { echo "No running Redis container found"; exit 1; }
redis_get() { docker exec "$REDIS" redis-cli GET "ratelimit:$1" 2>/dev/null; }
redis_ttl() { docker exec "$REDIS" redis-cli TTL "ratelimit:$1" 2>/dev/null; }
redis_del() { docker exec "$REDIS" redis-cli DEL "ratelimit:$1" 2>/dev/null; }

# ── 1. Login as admin ─────────────────────────────────────────────────────────
step "Login as admin"
LOGIN=$(curl -sf -X POST "$BASE_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$ADMIN_PASSWORD\"}")
ADMIN_TOKEN=$(echo "$LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
[ -n "$ADMIN_TOKEN" ] && pass "Got admin JWT" || fail "Login failed"

# ── 2. Create test user ───────────────────────────────────────────────────────
step "Create test user ($TEST_EMAIL)"
# Delete if already exists
EXISTING=$(curl -sf "$BASE_URL/api/users" -H "Authorization: Bearer $ADMIN_TOKEN" \
  | python3 -c "
import sys,json
users = json.load(sys.stdin)
u = next((u for u in users if u['email'] == '$TEST_EMAIL'), None)
print(u['id'] if u else '')
")
if [ -n "$EXISTING" ]; then
  curl -sf -X DELETE "$BASE_URL/api/users/$EXISTING" -H "Authorization: Bearer $ADMIN_TOKEN"
  info "Deleted existing test user"
fi

USER_RESP=$(curl -sf -X POST "$BASE_URL/api/users" \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$TEST_EMAIL\",\"password\":\"$TEST_PASSWORD\",\"role\":\"user\"}")
USER_ID=$(echo "$USER_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")
[ -n "$USER_ID" ] && pass "Created user: $USER_ID" || fail "User creation failed: $USER_RESP"

# ── 3. Set token limit ────────────────────────────────────────────────────────
step "Set token limit: $TOKEN_LIMIT tokens / ${WINDOW_MINUTES}min"
curl -sf -X PATCH "$BASE_URL/api/users/$USER_ID" \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"token_limit\": $TOKEN_LIMIT, \"token_limit_window_minutes\": $WINDOW_MINUTES}" > /dev/null
pass "Token limit set"

# Clear any stale Redis key for this user
redis_del "$USER_ID" > /dev/null
info "Cleared any stale Redis key"

# ── 4. Create virtual key for test user ──────────────────────────────────────
step "Login as test user and create virtual key"
USER_LOGIN=$(curl -sf -X POST "$BASE_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$TEST_EMAIL\",\"password\":\"$TEST_PASSWORD\"}")
USER_TOKEN=$(echo "$USER_LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

KEY_RESP=$(curl -sf -X POST "$BASE_URL/api/llmgw/keys" \
  -H "Authorization: Bearer $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"label":"rate-limit-test"}')
VKEY=$(echo "$KEY_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['key'])")
VKEY_ID=$(echo "$KEY_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")
[ -n "$VKEY" ] && pass "Virtual key created" || fail "Key creation failed"

# Helper: send a message and return "input_tokens output_tokens reply"
send_message() {
  local sse_file
  sse_file=$(mktemp)
  local http_code
  http_code=$(curl -s -o "$sse_file" -w "%{http_code}" \
    -X POST "$BASE_URL/api/llmgw/v1/messages" \
    -H "x-api-key: $VKEY" \
    -H "Content-Type: application/json" \
    --no-buffer \
    -d '{
      "model": "claude-sonnet-4-6",
      "messages": [{"role": "user", "content": "hello"}],
      "max_tokens": 50
    }')
  local result
  result=$(python3 - "$sse_file" "$http_code" <<'PYEOF'
import sys, json

sse_file, http_code = sys.argv[1], sys.argv[2]
with open(sse_file) as f:
    raw = f.read()

events = []
for block in raw.strip().split("\n\n"):
    lines = block.strip().splitlines()
    event_type, data = None, None
    for line in lines:
        if line.startswith("event:"):
            event_type = line.split(":", 1)[1].strip()
        elif line.startswith("data:"):
            try:
                data = json.loads(line.split(":", 1)[1].strip())
            except Exception:
                pass
    if event_type and data:
        events.append((event_type, data))

msg_delta = next((d for t, d in events if t == "message_delta"), {})
deltas    = [d for t, d in events if t == "content_block_delta"]

input_tokens  = msg_delta.get("usage", {}).get("input_tokens", 0)
output_tokens = msg_delta.get("usage", {}).get("output_tokens", 0)
reply         = "".join(d["delta"].get("text", "") for d in deltas).strip()
blocked       = any("exhausted" in d["delta"].get("text","") for d in deltas)

print(f"{http_code} {input_tokens} {output_tokens} {int(blocked)} {reply[:60]}")
PYEOF
)
  rm -f "$sse_file"
  echo "$result"
}

# ── 5. First request — should succeed ────────────────────────────────────────
step "Request 1 — expect success, Redis decremented"
read -r http inp out blocked reply <<< "$(send_message)"
info "HTTP: $http  input: $inp  output: $out  blocked: $blocked"
info "Reply: $reply"
[ "$http" = "200" ]    || fail "Expected HTTP 200, got $http"
[ "$blocked" = "0" ]   || fail "First request should not be blocked"
[ "$out" -gt 0 ]       && pass "output_tokens=$out (real value)" || fail "output_tokens is 0 — usage not recorded"
[ "$inp" -gt 0 ]       && pass "input_tokens=$inp (real value)" || fail "input_tokens is 0 — SSE fix not working"
TOTAL=$(( inp + out ))
info "Total tokens used: $TOTAL"

REMAINING=$(redis_get "$USER_ID")
TTL=$(redis_ttl "$USER_ID")
info "Redis remaining: $REMAINING  TTL: ${TTL}s"
[ -n "$REMAINING" ] || fail "Redis key not set after first request"
EXPECTED_REMAINING=$(( TOKEN_LIMIT - TOTAL ))
[ "$REMAINING" -eq "$EXPECTED_REMAINING" ] \
  && pass "Redis correctly decremented: $TOKEN_LIMIT - $TOTAL = $REMAINING" \
  || fail "Redis mismatch: expected $EXPECTED_REMAINING, got $REMAINING"

# ── 6. Force exhaustion ───────────────────────────────────────────────────────
step "Force remaining to 1 to trigger block on next request"
docker exec "$REDIS" redis-cli SET "ratelimit:$USER_ID" 1 KEEPTTL > /dev/null
info "Set Redis remaining to 1"

# ── 7. Second request — should be blocked ────────────────────────────────────
step "Request 2 — expect rate limit SSE injection"
read -r http inp out blocked reply <<< "$(send_message)"
info "HTTP: $http  blocked: $blocked"
info "Reply: $reply"
[ "$http" = "200" ]  || fail "Expected HTTP 200 (SSE injection), got $http"
[ "$blocked" = "1" ] && pass "Rate limit SSE correctly injected" \
                      || fail "Expected blocked message, got: $reply"

# ── 8. Verify Redis is at 0 ───────────────────────────────────────────────────
REMAINING=$(redis_get "$USER_ID")
info "Redis remaining after block: $REMAINING"
[ "$REMAINING" = "0" ] && pass "Redis clamped to 0" || fail "Expected 0, got $REMAINING"

# ── 9. Cleanup ────────────────────────────────────────────────────────────────
step "Cleanup"
redis_del "$USER_ID" > /dev/null
curl -sf -X DELETE "$BASE_URL/api/llmgw/keys/$VKEY_ID" -H "Authorization: Bearer $USER_TOKEN" 2>/dev/null || true
curl -sf -X DELETE "$BASE_URL/api/users/$USER_ID" -H "Authorization: Bearer $ADMIN_TOKEN"
pass "Test user, virtual key, and Redis key deleted"

echo -e "\n${GREEN}All rate limit tests passed.${NC}"
