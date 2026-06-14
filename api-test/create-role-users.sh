#!/usr/bin/env bash
# Creates four users, one for each sandbox role (dev, tester, devops, ba).
# Cleans up (deletes) the users at the end. Pass KEEP=1 to skip cleanup.
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost:8000}"
ADMIN_EMAIL="${ADMIN_EMAIL:-admin@example.com}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-changeme}"
KEEP="${KEEP:-0}"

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

# ── 2. Create one user per role ───────────────────────────────────────────────
ROLES="dev tester devops ba"

for role in $ROLES; do
  step "Create user: ${role}@sandbox.local (sandbox_role=$role)"

  RESP=$(curl -sf -X POST "$BASE_URL/api/users" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"${role}@sandbox.local\",\"password\":\"changeme\",\"role\":\"user\"}")

  USER_ID=$(echo "$RESP" | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")
  [ -n "$USER_ID" ] && pass "Created user id: $USER_ID" || fail "Creation failed: $RESP"
  echo "$USER_ID" > "/tmp/userid_${role}"

  # Assign sandbox_role via PATCH
  PATCH=$(curl -sf -X PATCH "$BASE_URL/api/users/$USER_ID" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"sandbox_role\":\"$role\"}")

  ACTUAL_ROLE=$(echo "$PATCH" | python3 -c "import sys,json; print(json.load(sys.stdin)['sandbox_role'])")
  [ "$ACTUAL_ROLE" = "$role" ] && pass "sandbox_role=$ACTUAL_ROLE confirmed" || fail "Role mismatch: $ACTUAL_ROLE"
done

# ── 3. Summary ────────────────────────────────────────────────────────────────
step "Created users"
echo ""
printf "${BOLD}  %-10s %-30s %-38s %-20s${NC}\n" "Role" "Email" "User ID" "Docker Image"
printf "  %s\n" "$(printf '%.0s─' {1..100})"

role_image() {
  case "$1" in
    dev)    echo "opensandbox/vscode-claude-dev:latest" ;;
    tester) echo "opensandbox/vscode-claude-tester:latest" ;;
    devops) echo "opensandbox/vscode-claude-devops:latest" ;;
    ba)     echo "opensandbox/vscode-claude-ba:latest" ;;
  esac
}

for role in $ROLES; do
  USER_ID=$(cat "/tmp/userid_${role}")
  printf "  %-10s %-30s %-38s %-20s\n" \
    "$role" "${role}@sandbox.local" "$USER_ID" "$(role_image "$role")"
done
echo ""

# ── 4. Verify via GET /api/users ─────────────────────────────────────────────
step "Verify via GET /api/users"
ALL_USERS=$(curl -sf "$BASE_URL/api/users" -H "Authorization: Bearer $TOKEN")

for role in $ROLES; do
  USER_ID=$(cat "/tmp/userid_${role}")
  FOUND=$(echo "$ALL_USERS" | python3 -c "
import sys, json
users = json.load(sys.stdin)
u = next((u for u in users if u['id'] == '${USER_ID}'), None)
print(u['sandbox_role'] if u else '')
")
  [ "$FOUND" = "$role" ] && pass "GET confirms ${role}@sandbox.local → sandbox_role=$role" \
                          || fail "GET verification failed for $role (got '$FOUND')"
done

# ── 5. Cleanup ────────────────────────────────────────────────────────────────
if [ "$KEEP" = "1" ]; then
  echo -e "\n${YELLOW}KEEP=1 — users not deleted.${NC}"
else
  step "Cleanup — deleting test users"
  for role in $ROLES; do
    USER_ID=$(cat "/tmp/userid_${role}")
    curl -sf -X DELETE "$BASE_URL/api/users/$USER_ID" \
      -H "Authorization: Bearer $TOKEN"
    rm -f "/tmp/userid_${role}"
    pass "Deleted ${role}@sandbox.local"
  done
fi

echo -e "\n${GREEN}Done.${NC}"
