#!/usr/bin/env bash
# Simulates a sandbox developer sending "hello" through each of the three
# Claude models (Opus, Sonnet, Haiku). Reports token usage per model.
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8000}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@example.com}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-changeme}"

GREEN='\033[0;32m'; RED='\033[0;31m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; BOLD='\033[1m'; NC='\033[0m'
pass()  { echo -e "${GREEN}✓ $1${NC}"; }
fail()  { echo -e "${RED}✗ $1${NC}"; exit 1; }
step()  { echo -e "\n${CYAN}── $1${NC}"; }
info()  { echo -e "  ${YELLOW}$1${NC}"; }

# ── 1. Login ──────────────────────────────────────────────────────────────────
step "Login as admin ($ADMIN_EMAIL)"
LOGIN=$(curl -sf -X POST "$BASE_URL/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$ADMIN_PASSWORD\"}")
TOKEN=$(echo "$LOGIN" | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")
[ -n "$TOKEN" ] && pass "Got JWT token" || fail "Login failed: $LOGIN"

# ── 2. Create virtual key ─────────────────────────────────────────────────────
step "Create virtual key (simulating sandbox session)"
KEY_RESP=$(curl -sf -X POST "$BASE_URL/api/llmgw/keys" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"label":"test-sandbox-models"}')
VIRTUAL_KEY=$(echo "$KEY_RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['key'])")
KEY_ID=$(echo "$KEY_RESP"      | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")
KEY_PREFIX=$(echo "$KEY_RESP"  | python3 -c "import sys,json; print(json.load(sys.stdin)['key_prefix'])")
[ -n "$VIRTUAL_KEY" ] && pass "Virtual key: ${KEY_PREFIX}..." || fail "Key creation failed"

# ── 3. Send "hello" for each model ───────────────────────────────────────────
MODELS="claude-opus-4-8 claude-sonnet-4-6 claude-haiku-4-5-20251001"

# Results stored as plain files: /tmp/result_<model>
send_message() {
  local model="$1"
  local session_id="$2"
  local sse_file
  sse_file=$(mktemp)

  local http_code
  http_code=$(curl -s -o "$sse_file" -w "%{http_code}" \
    -X POST "$BASE_URL/api/llmgw/v1/messages" \
    -H "x-api-key: $VIRTUAL_KEY" \
    -H "x-session-id: $session_id" \
    -H "Content-Type: application/json" \
    --no-buffer \
    -d "{
      \"model\": \"$model\",
      \"messages\": [{\"role\": \"user\", \"content\": \"hello\"}],
      \"max_tokens\": 200
    }")

  [ "$http_code" = "200" ] || { fail "HTTP $http_code for $model: $(cat "$sse_file")"; }

  python3 - "$sse_file" <<'PYEOF' > "/tmp/result_${model}"
import sys, json

with open(sys.argv[1]) as f:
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

msg_delta  = next((d for t, d in events if t == "message_delta"), {})
deltas     = [d for t, d in events if t == "content_block_delta"]

# input_tokens and output_tokens are both in message_delta (Azure returns usage at end of stream)
input_tokens  = msg_delta.get("usage", {}).get("input_tokens", 0)
output_tokens = msg_delta.get("usage", {}).get("output_tokens", 0)
reply         = "".join(d["delta"].get("text", "") for d in deltas).strip()

print(f"{input_tokens} {output_tokens} {reply}")
PYEOF
  rm -f "$sse_file"
}

for model in $MODELS; do
  step "Sending 'hello' as $model"
  send_message "$model" "test-session-$model"
  read -r inp out reply < "/tmp/result_${model}"
  info "input_tokens:  $inp"
  info "output_tokens: $out"
  info "reply:         $reply"
  pass "$model done"
done

# ── 4. Token usage summary ────────────────────────────────────────────────────
step "Token usage summary"
echo ""
printf "${BOLD}  %-35s %12s %13s %10s  %-30s${NC}\n" "Model" "Input tokens" "Output tokens" "Total" "Reply"
printf "  %s\n" "$(printf '%.0s─' {1..100})"

for model in $MODELS; do
  read -r inp out reply < "/tmp/result_${model}"
  total=$(( inp + out ))
  printf "  %-35s %12s %13s %10s  %-30s\n" "$model" "$inp" "$out" "$total" "$reply"
  rm -f "/tmp/result_${model}"
done
echo ""

# ── 5. Cleanup ────────────────────────────────────────────────────────────────
step "Cleanup — delete virtual key"
curl -sf -X DELETE "$BASE_URL/api/llmgw/keys/$KEY_ID" \
  -H "Authorization: Bearer $TOKEN"
pass "Virtual key deleted"

echo -e "\n${GREEN}Done.${NC}"
