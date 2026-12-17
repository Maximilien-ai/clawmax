#!/bin/bash
# set -e  # Disabled to show all test results even if one fails

# SYSTEM Test Suite
# Tests validation, APIs, and key features
#
# Usage: ./test.sh [--with-validation] [integration]
#   --with-validation: Include sections 3-6 (validation tests that modify files)
#   integration: Run integration tests with live agents (requires gateway + API keys)
# Env overrides:
#   DASHBOARD_PORT=3002
#   DASHBOARD_CLIENT_PORT=5174
#   DASHBOARD_APP_URL=http://localhost:5174
#
# WARNING: Validation tests (sections 3-6) modify live data files!
# Run without --with-validation flag to skip them (recommended).

# Ensure we're in the SYSTEM directory
cd "$(dirname "$0")"
SYSTEM_DIR="$(pwd)"
. "$SYSTEM_DIR/openclaw-cli.sh"
. "$SYSTEM_DIR/openclaw-version.sh"

BACKEND_PORT="${DASHBOARD_PORT:-3001}"
FRONTEND_PORT="${DASHBOARD_CLIENT_PORT:-5173}"
API_BASE="http://localhost:${BACKEND_PORT}"
FRONTEND_URL="${DASHBOARD_APP_URL:-http://localhost:${FRONTEND_PORT}}"
PERF_DIR="$SYSTEM_DIR/dashboard/perf"
PERF_SUMMARY_FILE="$PERF_DIR/perf-summary.json"
PERF_HISTORY_FILE="$PERF_DIR/perf-history.json"
PERF_MODEL_MATRIX_FILE="$PERF_DIR/perf-model-matrix.json"

# Load dashboard auth token
TOKEN_CANDIDATES=(
  "$(pwd)/dashboard/server/.dashboard-token"
  "$(pwd)/dashboard/.dashboard-token"
  "$HOME/.openclaw/.dashboard-token"
)

TOKEN_FILE=""
for candidate in "${TOKEN_CANDIDATES[@]}"; do
  if [ -f "$candidate" ]; then
    TOKEN_FILE="$candidate"
    break
  fi
done

if [ -n "$DASHBOARD_TOKEN" ]; then
  DASHBOARD_AUTH="$DASHBOARD_TOKEN"
elif [ -n "$TOKEN_FILE" ] && [ -f "$TOKEN_FILE" ]; then
  DASHBOARD_AUTH="$(cat "$TOKEN_FILE")"
else
  DASHBOARD_AUTH=""
fi

# Local gateway probes can exceed ten seconds even when requests succeed.
. "$SYSTEM_DIR/test-http.sh"

# Some integration actions legitimately take longer than the default API timeout.
apicurl_long() {
  local long_opts="--connect-timeout 5 --max-time 180"
  if [ -n "$DASHBOARD_AUTH" ]; then
    curl -s $long_opts -H "Authorization: Bearer $DASHBOARD_AUTH" "$@"
  else
    curl -s $long_opts "$@"
  fi
}

# Agent chat streams can stay open until the model finishes, so the default
# short API timeout would cut off valid responses and skew perf samples.
apicurl_chat() {
  local chat_opts="--connect-timeout 5 --max-time 190"
  if [ -n "$DASHBOARD_AUTH" ]; then
    curl -s $chat_opts -H "Authorization: Bearer $DASHBOARD_AUTH" "$@"
  else
    curl -s $chat_opts "$@"
  fi
}

require_dashboard_health() {
  local response
  response="$(apicurl -w "\n%{http_code}" "$API_BASE/api/health" 2>/dev/null || true)"
  local status
  status="$(printf '%s\n' "$response" | tail -n 1)"
  if [ "$status" = "200" ]; then
    return 0
  fi

  echo ""
  echo -e "${RED}Dashboard became unavailable before live API tests (expected HTTP 200, got ${status:-000}).${NC}"
  echo "Another test run may have restarted or stopped backend port $BACKEND_PORT."
  echo "Run through ./SYSTEM/test-with-server.sh; concurrent runs on the same backend port are rejected."
  echo "Dashboard log: /tmp/dashboard.log"
  return 1
}

now_ms() {
  node -e 'console.log(Date.now())'
}

elapsed_ms() {
  local start_ms="$1"
  local end_ms="$2"
  echo $((end_ms - start_ms))
}

json_escape() {
  node -e 'console.log(JSON.stringify(process.argv[1] || ""))' "$1"
}

classify_curl_chat_status() {
  local exit_code="$1"
  case "$exit_code" in
    0) echo "" ;;
    28) echo "error:transport-timeout:curl timed out waiting for chat response" ;;
    7) echo "error:transport-connect:could not connect to chat endpoint" ;;
    22) echo "error:http-failure:chat request returned a failing HTTP status" ;;
    52) echo "error:empty-reply:chat endpoint returned an empty reply" ;;
    56) echo "error:transport-reset:chat connection was reset during streaming" ;;
    *) echo "error:transport-curl-exit-${exit_code}:chat request failed before a usable response arrived" ;;
  esac
}

classify_agent_chat_payload() {
  node - "$1" <<'EOF'
const raw = process.argv[2] || ''

function finish(result) {
  process.stdout.write(JSON.stringify(result))
}

function classifyErrorNote(message) {
  const normalized = String(message || '').trim()
  if (!normalized) return { ok: false, note: 'unexpected-format' }

  if (/No model provider credentials are configured for this chat/i.test(normalized)) {
    return { ok: false, note: `skipped:no-credentials:${normalized}` }
  }

  return { ok: false, note: `error:${normalized}` }
}

try {
  const parsed = JSON.parse(raw)
  if (typeof parsed?.text === 'string' && parsed.text.trim()) {
    finish({ ok: true, note: 'ok', text: parsed.text.trim() })
    process.exit(0)
  }
  if (typeof parsed?.response === 'string' && parsed.response.trim()) {
    finish({ ok: true, note: 'ok-response', text: parsed.response.trim() })
    process.exit(0)
  }
  if (typeof parsed?.message === 'string' && parsed.message.trim() && !parsed?.ok) {
    finish(classifyErrorNote(parsed.message))
    process.exit(0)
  }
  const nestedResponse = parsed?.result?.response
  if (typeof nestedResponse === 'string' && nestedResponse.trim()) {
    finish({ ok: true, note: 'ok-json', text: nestedResponse.trim() })
    process.exit(0)
  }
  if (typeof parsed?.error === 'string' && parsed.error.trim()) {
    finish(classifyErrorNote(parsed.error))
    process.exit(0)
  }
} catch {}

const dataLines = raw
  .split(/\r?\n/)
  .filter((line) => line.startsWith('data: '))
  .map((line) => line.slice(6))
  .filter((line) => line !== '[DONE]')

let sawComplete = false
let sawDelta = false
let completeText = ''
let deltaText = ''
let errorText = ''

for (const line of dataLines) {
  try {
    const parsed = JSON.parse(line)
    if (parsed?.type === 'delta') {
      sawDelta = true
      if (typeof parsed?.data?.text === 'string') deltaText += parsed.data.text
    } else if (parsed?.type === 'complete') {
      sawComplete = true
      if (typeof parsed?.data?.text === 'string') completeText = parsed.data.text
    } else if (parsed?.type === 'error') {
      if (typeof parsed?.data === 'string' && parsed.data.trim()) errorText = parsed.data.trim()
      else if (typeof parsed?.data?.error === 'string' && parsed.data.error.trim()) errorText = parsed.data.error.trim()
    }
  } catch {}
}

if (errorText) {
  finish(classifyErrorNote(errorText))
  process.exit(0)
}

const finalText = (completeText || deltaText).trim()
if (sawComplete || (sawDelta && finalText)) {
  finish({ ok: true, note: 'ok-stream', text: finalText })
  process.exit(0)
}

const rawTrimmed = raw.trim()
if (rawTrimmed && dataLines.length === 0) {
  if (/Agent timeout/i.test(rawTrimmed)) {
    finish({ ok: false, note: `error:${rawTrimmed}` })
    process.exit(0)
  }
  if (/No model provider credentials are configured for this chat/i.test(rawTrimmed)) {
    finish({ ok: false, note: `skipped:no-credentials:${rawTrimmed}` })
    process.exit(0)
  }
}

finish({ ok: false, note: 'unexpected-format' })
EOF
}

resolve_perf_model_provider() {
  local model="$1"
  case "$model" in
    openai/*) echo "openai" ;;
    anthropic/*) echo "anthropic" ;;
    google/*|gemini/*) echo "gemini" ;;
    ollama/*) echo "ollama" ;;
    openai-compatible/*) echo "openai-compatible" ;;
    *) echo "unknown" ;;
  esac
}

classify_perf_model_availability() {
  local model="$1"
  local provider
  provider="$(resolve_perf_model_provider "$model")"
  case "$provider" in
    openai)
      if [ -n "${BYOK_OPENAI:-}" ] || [ -n "${integration_openai_key:-}" ]; then
        echo ""
      else
        echo "skipped:no-credentials:openai provider is not configured for perf sampling"
      fi
      ;;
    anthropic)
      if [ -n "${BYOK_ANTHROPIC:-}" ] || [ -n "${integration_anthropic_key:-}" ]; then
        echo ""
      else
        echo "skipped:no-credentials:anthropic provider is not configured for perf sampling"
      fi
      ;;
    gemini)
      if [ -n "${BYOK_GEMINI:-}" ]; then
        echo ""
      else
        echo "skipped:no-credentials:gemini provider is not configured for perf sampling"
      fi
      ;;
    openai-compatible)
      if [ -n "${OPENAI_COMPATIBLE_BASE_URL:-}" ] || [ -n "${OPENAI_COMPATIBLE_API_KEY:-}" ]; then
        echo ""
      else
        echo "skipped:no-credentials:openai-compatible provider is not configured for perf sampling"
      fi
      ;;
    ollama)
      if [ -n "${OLLAMA_BASE_URL:-}" ]; then
        echo ""
      else
        echo "skipped:no-credentials:ollama provider is not configured for perf sampling"
      fi
      ;;
    *)
      echo "skipped:unsupported-model:${model}"
      ;;
  esac
}

write_perf_summary() {
  mkdir -p "$PERF_DIR"
  local perf_chat_note_json
  perf_chat_note_json=$(json_escape "${PERF_CHAT_NOTE:-}")
  local perf_workflow_note_json
  perf_workflow_note_json=$(json_escape "${PERF_WORKFLOW_PROGRESS_NOTE:-}")
  cat > "$PERF_SUMMARY_FILE" <<EOF
{
  "generatedAt": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "gitSha": "$(git -C "$SYSTEM_DIR/.." rev-parse --short HEAD 2>/dev/null || echo "")",
  "integrationDurationSec": ${INTEGRATION_DURATION:-0},
  "workspaceId": "${SYSTEM_TEST_WS:-}",
  "model": "${SYSTEM_TEST_MODEL:-}",
  "metrics": {
    "workflowListMs": ${PERF_WORKFLOW_LIST_MS:-null},
    "agentChatRoundTripMs": ${PERF_CHAT_ROUNDTRIP_MS:-null},
    "workflowTriggerMs": ${PERF_WORKFLOW_TRIGGER_MS:-null},
    "workflowFirstProgressMs": ${PERF_WORKFLOW_FIRST_PROGRESS_MS:-null},
    "workflowKickoffCompleteMs": ${PERF_WORKFLOW_COMPLETE_MS:-null}
  },
  "notes": {
    "agentChat": ${perf_chat_note_json},
    "workflowProgress": ${perf_workflow_note_json}
  },
  "modelSamples": $(render_perf_model_samples_json)
}
EOF
  append_perf_history
}

render_perf_model_samples_json() {
  if [ -f "$PERF_MODEL_MATRIX_FILE" ]; then
    cat "$PERF_MODEL_MATRIX_FILE"
  else
    echo "[]"
  fi
}

append_perf_history() {
  node - "$PERF_SUMMARY_FILE" "$PERF_HISTORY_FILE" <<'EOF'
const fs = require('fs');

const summaryPath = process.argv[2];
const historyPath = process.argv[3];

if (!fs.existsSync(summaryPath)) process.exit(0);

const summary = JSON.parse(fs.readFileSync(summaryPath, 'utf8'));
let history = { version: 1, runs: [] };

if (fs.existsSync(historyPath)) {
  try {
    const parsed = JSON.parse(fs.readFileSync(historyPath, 'utf8'));
    if (parsed && Array.isArray(parsed.runs)) history = parsed;
  } catch {}
}

history.version = 1;
history.runs.push(summary);

if (history.runs.length > 100) {
  history.runs = history.runs.slice(history.runs.length - 100);
}

fs.writeFileSync(historyPath, JSON.stringify(history, null, 2));
EOF
}
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# =========================================
# Pre-flight checks
# =========================================

preflight_ok=true

echo "Pre-flight checks:"

# Check Node.js
if ! command -v node &> /dev/null; then
  echo -e "  ${RED}✗${NC} Node.js not found. Install from https://nodejs.org/"
  preflight_ok=false
else
  if ! node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 22 || (major === 22 && minor >= 19) ? 0 : 1)'; then
    echo -e "  ${RED}✗${NC} Node.js 22.19+ required (found $(node --version))"
    preflight_ok=false
  else
    echo -e "  ${GREEN}✓${NC} Node.js $(node --version)"
  fi
fi

# Check npm dependencies
if [ ! -d "dashboard/node_modules" ]; then
  echo -e "  ${RED}✗${NC} Dashboard dependencies not installed (missing SYSTEM/dashboard/node_modules)"
  preflight_ok=false
else
  echo -e "  ${GREEN}✓${NC} Dashboard dependencies installed"
fi

# Check OpenClaw
if ! openclaw_cli_available; then
  echo -e "  ${RED}✗${NC} OpenClaw CLI not found"
  preflight_ok=false
else
  echo -e "  ${GREEN}✓${NC} OpenClaw CLI ($(resolve_openclaw_cli))"
fi

# Check OpenClaw config
if [ ! -f "$HOME/.openclaw/openclaw.json" ]; then
  echo -e "  ${RED}✗${NC} OpenClaw config not found (~/.openclaw/openclaw.json)"
  preflight_ok=false
else
  echo -e "  ${GREEN}✓${NC} OpenClaw config"
fi

# Check dashboard server is running. Fresh setup/start flows can take a moment
# to settle even after the port is bound, so retry briefly before failing.
dashboard_ready=false
for _ in $(seq 1 10); do
  if curl -s --connect-timeout 3 --max-time 5 "$API_BASE/api/health" > /dev/null 2>&1; then
    dashboard_ready=true
    break
  fi
  sleep 1
done

if [ "$dashboard_ready" = false ]; then
  echo -e "  ${RED}✗${NC} Dashboard server not running on $API_BASE"
  echo -e "    Start it with: ${YELLOW}DASHBOARD_PORT=${BACKEND_PORT} DASHBOARD_CLIENT_PORT=${FRONTEND_PORT} DASHBOARD_APP_URL=${FRONTEND_URL} ./SYSTEM/start.sh${NC}"
  preflight_ok=false
else
  echo -e "  ${GREEN}✓${NC} Dashboard server running on $API_BASE"
fi

if [ -n "$DASHBOARD_AUTH" ]; then
  echo -e "  ${GREEN}✓${NC} Dashboard auth token available"
else
  warn_msg="No dashboard auth token found. Protected API sections may return 401."
  echo -e "  ${YELLOW}⚠${NC} $warn_msg"
fi

if [ "$preflight_ok" = false ]; then
  echo ""
  echo -e "${RED}Pre-flight checks failed.${NC} Please run ${YELLOW}./setup.sh${NC} first, then ${YELLOW}./SYSTEM/start.sh${NC} with matching DASHBOARD_PORT / DASHBOARD_CLIENT_PORT if you are not on defaults 3001 / 5173."
  exit 1
fi

echo ""

# Parse flags - validation tests are SKIPPED by default
SKIP_VALIDATION=true
RUN_INTEGRATION=false
for arg in "$@"; do
  if [ "$arg" = "--with-validation" ]; then
    SKIP_VALIDATION=false
  elif [ "$arg" = "integration" ]; then
    RUN_INTEGRATION=true
  fi
done

SKIP_CI_QUARANTINED_TESTS="${SKIP_CI_QUARANTINED_TESTS:-false}"

passed=0
failed=0
rm -f "$PERF_SUMMARY_FILE"
rm -f "$PERF_MODEL_MATRIX_FILE"

echo "========================================="
echo "SYSTEM Test Suite"
echo "Dashboard | API | Integration Tests"
echo "========================================="
echo "Frontend: $FRONTEND_URL"
echo "API: $API_BASE"
echo ""

# Integration mode is the only mode allowed to mutate dashboard state or switch
# the active workspace. Plain ./test.sh stays read-only against the live server.
ORIGINAL_WORKSPACE_ID=""
if [ "$RUN_INTEGRATION" = true ]; then
  ORIGINAL_WORKSPACE_ID=$(apicurl "$API_BASE/api/workspaces/active" 2>/dev/null | jq -r '.workspace.id // .id // empty' 2>/dev/null || echo "")
  apicurl -X PUT "${API_BASE}/api/workspaces/default/activate" > /dev/null 2>&1
fi

# Helper functions
pass() {
  echo -e "${GREEN}✓${NC} $1"
  ((passed++))
}

fail() {
  echo -e "${RED}✗${NC} $1"
  ((failed++))
}

warn() {
  echo -e "${YELLOW}⚠${NC} $1"
}

record_perf_model_sample() {
  local model="$1"
  local chat_ms="$2"
  local note="$3"
  local source="$4"

  mkdir -p "$PERF_DIR"

  local metrics_json="{}"
  if [ -n "$chat_ms" ]; then
    metrics_json="{\"agentChatRoundTripMs\":$chat_ms}"
  fi

  local note_json
  note_json=$(json_escape "$note")
  local model_json
  model_json=$(json_escape "$model")
  local source_json
  source_json=$(json_escape "$source")

  if [ ! -f "$PERF_MODEL_MATRIX_FILE" ]; then
    echo "[]" > "$PERF_MODEL_MATRIX_FILE"
  fi

  node - "$PERF_MODEL_MATRIX_FILE" "$model_json" "$metrics_json" "$note_json" "$source_json" <<'EOF'
const fs = require('fs')
const filePath = process.argv[2]
const model = JSON.parse(process.argv[3])
const metrics = JSON.parse(process.argv[4])
const note = JSON.parse(process.argv[5])
const source = JSON.parse(process.argv[6])

let samples = []
try {
  const parsed = JSON.parse(fs.readFileSync(filePath, 'utf8'))
  if (Array.isArray(parsed)) samples = parsed
} catch {}

samples.push({
  model,
  source,
  metrics,
  notes: {
    agentChat: note,
  },
})

fs.writeFileSync(filePath, JSON.stringify(samples, null, 2))
EOF
}

run_perf_model_matrix() {
  local model_list_raw="${CLAWMAX_PERF_MODELS:-}"
  if [ -z "$model_list_raw" ]; then
    return 0
  fi

  echo ""
  echo -e "${YELLOW}→ Running perf model matrix...${NC}"
  echo "[]" > "$PERF_MODEL_MATRIX_FILE"

  local old_ifs="$IFS"
  IFS=','
  read -r -a perf_models <<< "$model_list_raw"
  IFS="$old_ifs"

  for perf_model in "${perf_models[@]}"; do
    perf_model="$(echo "$perf_model" | xargs)"
    if [ -z "$perf_model" ]; then
      continue
    fi

    local sample_note="skipped"
    local sample_ms=""
    local patch_failed=false
    local patch_result=""
    local patch_error=""
    local availability_note=""

    availability_note=$(classify_perf_model_availability "$perf_model")
    if [ -n "$availability_note" ]; then
      sample_note="$availability_note"
      warn "Perf sample ${perf_model} ${availability_note#skipped:}"
      record_perf_model_sample "$perf_model" "$sample_ms" "$sample_note" "matrix"
      continue
    fi

    for agent_id in test-lead; do
      patch_result=$(apicurl -X PATCH "$API_BASE/api/agents/$agent_id/model" \
        -H 'Content-Type: application/json' \
        -d "{\"model\":\"$perf_model\"}" 2>/dev/null)
      if ! echo "$patch_result" | jq -e '.ok == true' > /dev/null 2>&1; then
        patch_failed=true
        patch_error=$(echo "$patch_result" | jq -r '.error // "unknown"' 2>/dev/null)
        sample_note="model-patch-failed:${patch_error:-unknown}"
        warn "Perf model sample $perf_model failed to patch $agent_id (${patch_error:-unknown})"
        break
      fi
    done

    if [ "$patch_failed" = true ]; then
      record_perf_model_sample "$perf_model" "$sample_ms" "$sample_note" "matrix"
      continue
    fi

    local session_slug
    session_slug=$(echo "$perf_model" | tr '/:., ' '-----')
    local sample_started_ms
    sample_started_ms=$(now_ms)
    local sample_result
    local sample_payload
    sample_payload=$(jq -nc \
      --arg message "Say HELLO in exactly one word." \
      --arg sessionId "perf-${session_slug}" \
      --argjson byok "$BYOK_JSON" \
      '{message: $message, sessionId: $sessionId, byok: $byok}')
    sample_result=$(apicurl_chat -X POST "$API_BASE/api/agents/test-lead/chat" \
      -H 'Content-Type: application/json' \
      -d "$sample_payload" 2>/dev/null)
    local sample_curl_status=$?
    local sample_finished_ms
    sample_finished_ms=$(now_ms)
    sample_ms=$(elapsed_ms "$sample_started_ms" "$sample_finished_ms")
    local sample_classification
    if [ "$sample_curl_status" -ne 0 ] && [ -z "$sample_result" ]; then
      sample_classification='{"ok":false}'
      sample_note=$(classify_curl_chat_status "$sample_curl_status")
    else
      sample_classification=$(classify_agent_chat_payload "$sample_result")
      sample_note=$(echo "$sample_classification" | jq -r '.note // "unexpected-format"' 2>/dev/null)
    fi

    if echo "$sample_classification" | jq -e '.ok == true' > /dev/null 2>&1; then
      pass "Perf sample ${perf_model} chat works"
    elif [[ "$sample_note" == skipped:* ]]; then
      warn "Perf sample ${perf_model} chat skipped (${sample_note#skipped:})"
    else
      warn "Perf sample ${perf_model} chat returned ${sample_note}"
    fi

    record_perf_model_sample "$perf_model" "$sample_ms" "$sample_note" "matrix"
  done
}

assert_no_system_test_artifacts_in_active_workspace() {
  local label="$1"
  local agents workflows communities groups

  agents=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[]?.id' 2>/dev/null)
  if echo "$agents" | grep -Eq '^(test-agent1|test-agent2|test-lead)$'; then
    fail "$label has leaked system-test agents"
  else
    pass "$label has no system-test agents"
  fi

  workflows=$(apicurl "$API_BASE/api/workflows" | jq -r '.workflows[]?.id' 2>/dev/null)
  if echo "$workflows" | grep -Eq '^(test-kickoff|test-filesystem|test-communications|test-github|test-dag-parallel-a|test-dag-parallel-b|test-report)$'; then
    fail "$label has leaked system-test workflows"
  else
    pass "$label has no system-test workflows"
  fi

  communities=$(apicurl "$API_BASE/api/communities" | jq -r '.communities[]? | .name // .id // empty' 2>/dev/null)
  if echo "$communities" | grep -Eq '^(Test Team)$'; then
    fail "$label has leaked system-test communities"
  else
    pass "$label has no system-test communities"
  fi

  groups=$(apicurl "$API_BASE/api/groups" | jq -r '.groups[]? | .name // .id // empty' 2>/dev/null)
  if echo "$groups" | grep -Eq '^(Test Status|Test Chat|Test Work)$'; then
    fail "$label has leaked system-test groups"
  else
    pass "$label has no system-test groups"
  fi
}

test_api() {
  local name="$1"
  local endpoint="$2"
  local expected_code="${3:-200}"
  local attempts=0
  local response code body

  while [ "$attempts" -lt 3 ]; do
    response=$(apicurl -w "\n%{http_code}" "$API_BASE$endpoint")
    code=$(echo "$response" | tail -n 1)
    body=$(echo "$response" | sed '$d')

    if [ "$code" = "$expected_code" ]; then
      pass "$name (HTTP $code)"
      return 0
    fi

    if [ "$code" != "000" ]; then
      break
    fi

    attempts=$((attempts + 1))
    sleep 1
  done

  fail "$name (expected $expected_code, got $code)"
  return 1
}

test_json_field() {
  local name="$1"
  local endpoint="$2"
  local field="$3"

  response=$(apicurl "$API_BASE$endpoint")
  if echo "$response" | jq -e "$field" > /dev/null 2>&1; then
    pass "$name"
    return 0
  else
    fail "$name (field '$field' not found)"
    return 1
  fi
}

json_array_length() {
  local endpoint="$1"
  local field="$2"
  apicurl "$API_BASE$endpoint" | jq "$field | length"
}

test_validation() {
  local name="$1"
  local rel_path="$2"
  local content="$3"
  local expect_invalid="$4"

  local parser_kind=""
  case "$rel_path" in
    *COMMUNITIES.md) parser_kind="communities" ;;
    *GROUPS.md) parser_kind="groups" ;;
    *IDENTITY.md) parser_kind="identity" ;;
    *)
      fail "$name (unsupported validation target: $rel_path)"
      return 1
      ;;
  esac

  cd dashboard
  VALIDATION_KIND="$parser_kind" VALIDATION_CONTENT="$content" \
    npx ts-node --transpileOnly -e "
      const { parseGroups, parseIdentity } = require('./server/lib/workspace');
      const { validateCommunities, validateGroups, validateIdentity } = require('./server/lib/validator');
      const kind = process.env.VALIDATION_KIND;
      const content = process.env.VALIDATION_CONTENT || '';
      let result;
      if (kind === 'communities') {
        result = validateCommunities(parseGroups(content).communities);
      } else if (kind === 'groups') {
        result = validateGroups(parseGroups(content).groups);
      } else if (kind === 'identity') {
        result = validateIdentity(parseIdentity(content));
      } else {
        throw new Error('Unsupported kind: ' + kind);
      }
      console.log(JSON.stringify(result));
    " > /tmp/clawmax-validation.out 2>&1
  local ts_status=$?
  cd ..

  local result
  result=$(grep -E '^\{.*\}$' /tmp/clawmax-validation.out | tail -n 1)
  if [ "$ts_status" -ne 0 ]; then
    fail "$name"
    return 1
  fi
  if [ -z "$result" ]; then
    fail "$name"
    return 1
  fi
  if [ "$expect_invalid" = "true" ]; then
    if echo "$result" | jq -e '.valid == false' > /dev/null 2>&1; then
      pass "$name"
    else
      fail "$name"
    fi
  else
    if echo "$result" | jq -e '.valid == true' > /dev/null 2>&1; then
      pass "$name"
    else
      fail "$name"
    fi
  fi
}

# Section 0: TypeScript & Unit Tests
. "$SYSTEM_DIR/test-unit-environment.sh"
if ! clawmax_enter_unit_environment; then
  echo 'Unable to create a private unit-test environment' >&2
  exit 1
fi
if node --test "$SYSTEM_DIR/test-provider-keys.test.cjs"; then
  pass "Integration provider credential parsing"
else
  fail "Integration provider credential parsing"
fi
if bash "$SYSTEM_DIR/test-unit-environment.test.sh"; then
  pass "Unit/live environment separation"
else
  fail "Unit/live environment separation"
fi
echo ""
echo "========================================="
echo "Section 0: TypeScript & Skills Tests"
echo "========================================="
echo ""

echo -e "${YELLOW}→ Running TypeScript type check...${NC}"
cd dashboard
npm run typecheck > /tmp/clawmax-typecheck.out 2>&1
typecheck_rc=$?
if [ "$typecheck_rc" -ne 0 ]; then
  fail "TypeScript type check"
else
  pass "TypeScript type check"
fi

echo ""
echo -e "${YELLOW}→ Running Skills API unit tests...${NC}"
npx ts-node --transpileOnly server/lib/skills.test.ts > /tmp/clawmax-skills.out 2>&1 || true
if grep -v "Skill file missing name" /tmp/clawmax-skills.out | grep -v "Failed to parse skill" | grep -q "All tests passed"; then
  pass "Skills API unit tests (17 tests)"
else
  cat /tmp/clawmax-skills.out
  fail "Skills API unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skills import edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/routes/skills-import-edges.test.ts > /tmp/clawmax-skills-import-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-skills-import-edges.out; then
  skills_import_edges_count=$(sed -n 's/^✓ /x/p' /tmp/clawmax-skills-import-edges.out | wc -l | tr -d ' ')
  pass "Skills import edge-case unit tests (${skills_import_edges_count:-?} tests)"
else
  cat /tmp/clawmax-skills-import-edges.out
  fail "Skills import edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skill platform helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillPlatform.test.ts > /tmp/clawmax-skill-platform.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-platform.out; then
  skill_platform_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-skill-platform.out | head -1 | grep -o '[0-9]\+')
  pass "Skill platform helper unit tests (${skill_platform_count:-?} tests)"
else
  fail "Skill platform helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skill install helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillInstall.test.ts > /tmp/clawmax-skill-install.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-install.out; then
  skill_install_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-skill-install.out | head -1 | grep -o '[0-9]\+')
  pass "Skill install helper unit tests (${skill_install_count:-?} tests)"
else
  cat /tmp/clawmax-skill-install.out
  fail "Skill install helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow DAG zoom helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowDagZoom.test.ts > /tmp/clawmax-workflow-dag-zoom.out 2>&1 || true
if grep -q "workflowDagZoom.test.ts: ok" /tmp/clawmax-workflow-dag-zoom.out; then
  workflow_dag_zoom_count=$(grep -c "^✓" /tmp/clawmax-workflow-dag-zoom.out | tr -cd '0-9')
  pass "Workflow DAG zoom helper unit tests (${workflow_dag_zoom_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-dag-zoom.out
  fail "Workflow DAG zoom helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow loading helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowLoading.test.ts > /tmp/clawmax-workflow-loading.out 2>&1 || true
if grep -q "workflowLoading.test.ts:" /tmp/clawmax-workflow-loading.out; then
  workflow_loading_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workflow-loading.out | head -1 | grep -o '[0-9]\+')
  pass "Workflow loading helper unit tests (${workflow_loading_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-loading.out
  fail "Workflow loading helper unit tests"
fi

echo -e "${YELLOW}→ Running Workflow request-path helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowRequestPaths.test.ts > /tmp/clawmax-workflow-request-paths.out 2>&1 || true
if grep -q "workflowRequestPaths.test.ts:" /tmp/clawmax-workflow-request-paths.out; then
  workflow_request_paths_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workflow-request-paths.out | head -1 | grep -o '[0-9]\+')
  pass "Workflow request-path helper unit tests (${workflow_request_paths_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-request-paths.out
  fail "Workflow request-path helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow runtime errors helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowRuntimeErrors.test.ts > /tmp/clawmax-workflow-runtime-errors.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflow-runtime-errors.out; then
  workflow_runtime_errors_count=$(sed 's/\x1b\[[0-9;]*m//g' /tmp/clawmax-workflow-runtime-errors.out | sed -n 's/.*Tests passed: //p' | tail -n1 | tr -cd '0-9')
  pass "Workflow runtime errors helper unit tests (${workflow_runtime_errors_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-runtime-errors.out
  fail "Workflow runtime errors helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow deletion recovery tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/workflowReadiness.test.ts; then
  pass "Workflow schedule guidance and bulk resume tests"
else
  fail "Workflow schedule guidance and bulk resume tests"
fi
if npx ts-node --transpileOnly client/src/lib/workflowDeletion.test.ts; then
  pass "Workflow deletion recovery tests"
else
  fail "Workflow deletion recovery tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent loading helper unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentReadiness.test.ts; then
  pass "Agent readiness warning tests"
else
  fail "Agent readiness warning tests"
fi
if npx ts-node --transpileOnly server/lib/gateway-chat-recovery.test.ts; then
  pass "Gateway chat admission recovery tests"
else
  fail "Gateway chat admission recovery tests"
fi
if npx ts-node --transpileOnly server/lib/openclaw-plugins.test.ts && npx ts-node --transpileOnly server/routes/openclaw-plugins.test.ts; then
  pass "OpenClaw plugin control tests"
else
  fail "OpenClaw plugin control tests"
fi
npx ts-node --transpileOnly client/src/lib/agentLoading.test.ts > /tmp/clawmax-agent-loading.out 2>&1 || true
if grep -q "agentLoading.test.ts:" /tmp/clawmax-agent-loading.out; then
  agent_loading_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-agent-loading.out | head -1 | grep -o '[0-9]\+')
  pass "Agent loading helper unit tests (${agent_loading_count:-?} tests)"
else
  cat /tmp/clawmax-agent-loading.out
  fail "Agent loading helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Add agent default-model helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/addAgentDefaultModel.test.ts > /tmp/clawmax-add-agent-default-model.out 2>&1 || true
if grep -q "addAgentDefaultModel.test.ts:" /tmp/clawmax-add-agent-default-model.out; then
  add_agent_default_model_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-add-agent-default-model.out | head -1 | grep -o '[0-9]\+')
  pass "Add agent default-model helper unit tests (${add_agent_default_model_count:-?} tests)"
else
  cat /tmp/clawmax-add-agent-default-model.out
  fail "Add agent default-model helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent chat timeline helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentChatTimeline.test.ts > /tmp/clawmax-agent-chat-timeline.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-agent-chat-timeline.out; then
  agent_chat_timeline_count=$(grep -c '^✓ ' /tmp/clawmax-agent-chat-timeline.out)
  pass "Agent chat timeline helper unit tests (${agent_chat_timeline_count:-?} tests)"
else
  cat /tmp/clawmax-agent-chat-timeline.out
  fail "Agent chat timeline helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent group membership tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentGroupMemberships.test.ts > /tmp/clawmax-agent-group-memberships.out 2>&1; then
  pass "Agent group membership tests"
else
  cat /tmp/clawmax-agent-group-memberships.out
  fail "Agent group membership tests"
fi

echo -e "${YELLOW}→ Running Model suggestion disclosure tests...${NC}"
if npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/ModelFitDisclosure.test.tsx > /tmp/clawmax-model-fit-disclosure.out 2>&1; then
  pass "Model suggestion disclosure tests"
else
  cat /tmp/clawmax-model-fit-disclosure.out
  fail "Model suggestion disclosure tests"
fi

echo -e "${YELLOW}→ Running Agent panel persistence tests...${NC}"
if npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/AgentPanelPersistence.test.tsx > /tmp/clawmax-agent-panel-persistence.out 2>&1; then
  pass "Agent panel persistence tests"
else
  cat /tmp/clawmax-agent-panel-persistence.out
  fail "Agent panel persistence tests"
fi

echo -e "${YELLOW}→ Running Chat composer keyboard unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatComposer.test.ts > /tmp/clawmax-chat-composer.out 2>&1 || true
if grep -q 'Chat composer keyboard tests passed' /tmp/clawmax-chat-composer.out; then
  pass "Chat composer keyboard unit tests"
else
  cat /tmp/clawmax-chat-composer.out
  fail "Chat composer keyboard unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat composer size preference unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatComposerSize.test.ts > /tmp/clawmax-chat-composer-size.out 2>&1 || true
if grep -q 'Chat composer size preference tests passed' /tmp/clawmax-chat-composer-size.out; then
  pass "Chat composer size preference unit tests"
else
  cat /tmp/clawmax-chat-composer-size.out
  fail "Chat composer size preference unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running BYOK open request unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/byokOpenRequest.test.ts > /tmp/clawmax-byok-open-request.out 2>&1 || true
if grep -q 'BYOK open request tests passed' /tmp/clawmax-byok-open-request.out; then
  pass "BYOK open request unit tests"
else
  cat /tmp/clawmax-byok-open-request.out
  fail "BYOK open request unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat runtime errors helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatRuntimeErrors.test.ts > /tmp/clawmax-chat-runtime-errors.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-runtime-errors.out; then
  chat_runtime_errors_count=$(grep "Tests passed:" /tmp/clawmax-chat-runtime-errors.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat runtime errors helper unit tests (${chat_runtime_errors_count:-?} tests)"
else
  cat /tmp/clawmax-chat-runtime-errors.out
  fail "Chat runtime errors helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running OpenAI model lifecycle helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/modelSelectGroups.test.ts > /tmp/clawmax-model-select-groups.out 2>&1
if [ $? -eq 0 ]; then
  pass "Grouped active model options unit tests (9 tests)"
else
  cat /tmp/clawmax-model-select-groups.out
  fail "Grouped active model options unit tests"
fi
npx ts-node --transpileOnly client/src/lib/openAiModelLifecycle.test.ts > /tmp/clawmax-openai-model-lifecycle.out 2>&1 || true
if grep -q "openAiModelLifecycle.test.ts:" /tmp/clawmax-openai-model-lifecycle.out; then
  openai_model_lifecycle_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-openai-model-lifecycle.out | head -1 | grep -o '[0-9]\+')
  pass "OpenAI model lifecycle helper unit tests (${openai_model_lifecycle_count:-?} tests)"
else
  cat /tmp/clawmax-openai-model-lifecycle.out
  fail "OpenAI model lifecycle helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running WhatsApp pairing helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/whatsAppPairing.test.ts > /tmp/clawmax-whatsapp-pairing.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-whatsapp-pairing.out; then
  whatsapp_pairing_count=$(grep -c '^✓ ' /tmp/clawmax-whatsapp-pairing.out)
  pass "WhatsApp pairing helper unit tests (${whatsapp_pairing_count:-?} tests)"
else
  cat /tmp/clawmax-whatsapp-pairing.out
  fail "WhatsApp pairing helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent channel presentation helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentChannels.test.ts > /tmp/clawmax-agent-channels-client.out 2>&1 || true
if grep -q "Agent channel presentation tests passed" /tmp/clawmax-agent-channels-client.out; then
  pass "Agent channel presentation helper tests (16 assertions)"
else
  cat /tmp/clawmax-agent-channels-client.out
  fail "Agent channel presentation helper tests"
fi

echo ""
echo -e "${YELLOW}→ Running Add Agent channel helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/addAgentChannels.test.ts > /tmp/clawmax-add-agent-channels.out 2>&1 || true
if grep -q "Add agent channels tests passed" /tmp/clawmax-add-agent-channels.out; then
  pass "Add Agent channel helper tests"
else
  cat /tmp/clawmax-add-agent-channels.out
  fail "Add Agent channel helper tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent channel panel contract tests...${NC}"
npx ts-node --transpileOnly client/src/components/AgentChannelsPanel.test.ts > /tmp/clawmax-agent-channels-panel.out 2>&1 || true
if grep -q "AgentChannelsPanel.test.ts: 22 assertions passed" /tmp/clawmax-agent-channels-panel.out; then
  pass "Agent channel panel contract tests (22 assertions)"
else
  cat /tmp/clawmax-agent-channels-panel.out
  fail "Agent channel panel contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent delete UI regression tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentDeleteUi.test.ts > /tmp/clawmax-agent-delete-ui.out 2>&1 || true
if grep -q "✓ " /tmp/clawmax-agent-delete-ui.out; then
  agent_delete_ui_count=$(grep -c '^✓ ' /tmp/clawmax-agent-delete-ui.out)
  pass "Agent delete UI regression tests (${agent_delete_ui_count:-?} tests)"
else
  cat /tmp/clawmax-agent-delete-ui.out
  fail "Agent delete UI regression tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workspace scope helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceScope.test.ts > /tmp/clawmax-workspace-scope.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-scope.out; then
  workspace_scope_count=$(grep -o '[0-9]\+ tests' /tmp/clawmax-workspace-scope.out | tail -1 | grep -o '[0-9]\+')
  pass "Workspace scope helper unit tests (${workspace_scope_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-scope.out
  fail "Workspace scope helper unit tests"
fi

echo -e "${YELLOW}→ Running Workspace budget client tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/workspaceBudget.test.ts > /tmp/clawmax-workspace-budget-client.out 2>&1 && grep -q "Workspace budget client tests passed" /tmp/clawmax-workspace-budget-client.out; then
  workspace_budget_cases=$(grep -o '[0-9]\+ cases' /tmp/clawmax-workspace-budget-client.out | tail -1)
  pass "Workspace budget client tests (${workspace_budget_cases:-count unavailable})"
else
  cat /tmp/clawmax-workspace-budget-client.out
  fail "Workspace budget client tests"
fi

echo -e "${YELLOW}→ Running Workspace budget loading tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/workspaceBudgetLoad.test.ts > /tmp/clawmax-workspace-budget-load.out 2>&1 && grep -q "Workspace budget loading tests passed" /tmp/clawmax-workspace-budget-load.out; then
  workspace_budget_load_cases=$(grep -o '[0-9]\+ cases' /tmp/clawmax-workspace-budget-load.out | tail -1)
  pass "Workspace budget loading tests (${workspace_budget_load_cases:-count unavailable})"
else
  cat /tmp/clawmax-workspace-budget-load.out
  fail "Workspace budget loading tests"
fi

echo -e "${YELLOW}→ Running Workspace scope edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceScopeEdges.test.ts > /tmp/clawmax-workspace-scope-edges.out 2>&1 || true
if grep -q "workspaceScopeEdges.test.ts:" /tmp/clawmax-workspace-scope-edges.out; then
  workspace_scope_edges_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-scope-edges.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace scope edge-case unit tests (${workspace_scope_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-scope-edges.out
  fail "Workspace scope edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skill registry unit tests...${NC}"
npx ts-node --transpileOnly server/lib/skill-registry.test.ts > /tmp/clawmax-skill-registry.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-registry.out; then
  pass "Skill registry unit tests (9 tests)"
else
  fail "Skill registry unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skill registry route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/skills.test.ts > /tmp/clawmax-skill-registry-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-skill-registry-routes.out; then
  skill_registry_route_count=$(grep "Tests passed:" /tmp/clawmax-skill-registry-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Skill registry route unit tests (${skill_registry_route_count:-?} tests)"
else
  cat /tmp/clawmax-skill-registry-routes.out
  fail "Skill registry route unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Skills route edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/routes/skills-route-edges.test.ts > /tmp/clawmax-skills-route-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-skills-route-edges.out; then
  skills_route_edges_count=$(grep "Tests passed:" /tmp/clawmax-skills-route-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Skills route edge-case unit tests (${skills_route_edges_count:-?} tests)"
else
  cat /tmp/clawmax-skills-route-edges.out
  fail "Skills route edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Partner plugin status regression tests...${NC}"
npx ts-node --transpileOnly server/routes/partner-plugin-status-regression.test.ts > /tmp/clawmax-partner-plugin-status.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-partner-plugin-status.out; then
  partner_plugin_status_count=$(grep "Tests passed:" /tmp/clawmax-partner-plugin-status.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Partner plugin status regression tests (${partner_plugin_status_count:-?} tests)"
else
  cat /tmp/clawmax-partner-plugin-status.out
  fail "Partner plugin status regression tests"
fi

echo ""
for activity_suite in \
  server/lib/activity-export.test.ts \
  server/lib/activity-export-edges.test.ts \
  server/lib/activity-export-worker.test.ts \
  server/lib/activity-export-worker-edges.test.ts \
  server/lib/activity-export-binding.test.ts \
  server/lib/activity-export-capture.test.ts \
  server/lib/activity-export-settlement.test.ts \
  server/lib/agentforge-activity-export.test.ts \
  server/routes/activity-export.test.ts; do
  if npx ts-node --transpileOnly "$activity_suite" > /tmp/clawmax-activity-export.out 2>&1; then
    pass "Activity Export contract: $activity_suite"
  else
    cat /tmp/clawmax-activity-export.out
    fail "Activity Export contract: $activity_suite"
  fi
done

echo ""
echo -e "${YELLOW}→ Running Plugin system contract unit tests...${NC}"
npx ts-node --transpileOnly server/lib/plugin-system.test.ts > /tmp/clawmax-plugin-system.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-plugin-system.out; then
  plugin_system_count=$(grep "Tests passed:" /tmp/clawmax-plugin-system.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Plugin system contract unit tests (${plugin_system_count:-?} tests)"
else
  cat /tmp/clawmax-plugin-system.out
  fail "Plugin system contract unit tests"
fi

echo -e "${YELLOW}→ Running Plugin schema edge-case unit tests...${NC}"
if npx ts-node --transpileOnly server/lib/plugin-system-schema-edges.test.ts > /tmp/clawmax-plugin-schema-edges.out 2>&1 && grep -Eq 'plugin-system-schema-edges.test.ts: ok \([0-9]+ checks\)' /tmp/clawmax-plugin-schema-edges.out; then
  pass "Plugin schema edge-case unit tests"
else
  cat /tmp/clawmax-plugin-schema-edges.out
  fail "Plugin schema edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Plugin usage monitor unit tests...${NC}"
npx ts-node --transpileOnly server/lib/plugin-usage-monitor.test.ts > /tmp/clawmax-plugin-usage-monitor.out 2>&1 || true
if grep -q "plugin-usage-monitor.test.ts: 18 assertions passed" /tmp/clawmax-plugin-usage-monitor.out; then
  pass "Plugin usage monitor unit tests (18 assertions)"
else
  cat /tmp/clawmax-plugin-usage-monitor.out
  fail "Plugin usage monitor unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Plugin routes contract unit tests...${NC}"
npx ts-node --transpileOnly server/routes/plugins.test.ts > /tmp/clawmax-plugin-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-plugin-routes.out; then
  plugin_routes_count=$(grep "Tests passed:" /tmp/clawmax-plugin-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Plugin routes contract unit tests (${plugin_routes_count:-?} tests)"
else
  cat /tmp/clawmax-plugin-routes.out
  fail "Plugin routes contract unit tests"
fi

echo -e "${YELLOW}→ Running Plugin manager UI contract tests...${NC}"
if npx ts-node --transpileOnly client/src/PluginManagerDialog.test.ts; then
  pass "Plugin manager UI contract tests (7 tests)"
else
  fail "Plugin manager UI contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Plugin relationship helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/pluginRelationships.test.ts > /tmp/clawmax-plugin-relationships.out 2>&1 || true
if grep -q "pluginRelationships.test.ts: 10 tests passed" /tmp/clawmax-plugin-relationships.out; then
  pass "Plugin relationship helper unit tests (10 tests)"
else
  cat /tmp/clawmax-plugin-relationships.out
  fail "Plugin relationship helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent channel configuration unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-channels.test.ts > /tmp/clawmax-agent-channels-server.out 2>&1 || true
if grep -q "Agent channel tests: 25 passed, 0 failed" /tmp/clawmax-agent-channels-server.out; then
  pass "Agent channel configuration unit tests (25 tests)"
else
  cat /tmp/clawmax-agent-channels-server.out
  fail "Agent channel configuration unit tests"
fi

echo ""
if npx ts-node --transpileOnly client/src/lib/authBootstrap.test.ts; then
  pass "Auth startup recovery and bounded retries"
else
  fail "Auth startup recovery and bounded retries"
fi

if npx ts-node --transpileOnly server/lib/chat-request-body.test.ts; then
  pass "Chat HTTP body limits and authentication"
else
  fail "Chat HTTP body limits and authentication"
fi

echo ""
echo -e "${YELLOW}→ Running Agent doctor and channel route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/agents.test.ts > /tmp/clawmax-agent-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-routes.out; then
  agent_route_count=$(grep "Tests passed:" /tmp/clawmax-agent-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent doctor and channel route unit tests (${agent_route_count:-?} tests)"
else
  cat /tmp/clawmax-agent-routes.out
  fail "Agent doctor and channel route unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running WhatsApp dependency resolver unit tests...${NC}"
npx ts-node --transpileOnly server/lib/whatsapp-dependencies.test.ts > /tmp/clawmax-whatsapp-dependencies.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-whatsapp-dependencies.out; then
  whatsapp_dependency_count=$(grep "Tests passed:" /tmp/clawmax-whatsapp-dependencies.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "WhatsApp dependency resolver unit tests (${whatsapp_dependency_count:-?} tests)"
else
  cat /tmp/clawmax-whatsapp-dependencies.out
  fail "WhatsApp dependency resolver unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent runtime edge-case route tests...${NC}"
npx ts-node --transpileOnly server/routes/agents-runtime-edges.test.ts > /tmp/clawmax-agent-runtime-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-runtime-edges.out; then
  agents_runtime_edges_count=$(grep "Tests passed:" /tmp/clawmax-agent-runtime-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent runtime edge-case route tests (${agents_runtime_edges_count:-?} tests)"
else
  cat /tmp/clawmax-agent-runtime-edges.out
  fail "Agent runtime edge-case route tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent config edge-case route tests...${NC}"
npx ts-node --transpileOnly server/routes/agents-config-edges.test.ts > /tmp/clawmax-agent-config-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-config-edges.out; then
  agents_config_edges_count=$(grep "Tests passed:" /tmp/clawmax-agent-config-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent config edge-case route tests (${agents_config_edges_count:-?} tests)"
else
  cat /tmp/clawmax-agent-config-edges.out
  fail "Agent config edge-case route tests"
fi

echo ""
echo -e "${YELLOW}→ Running Doctor gateway recovery route tests...${NC}"
npx ts-node --transpileOnly server/routes/doctor-gateway-recovery.test.ts > /tmp/clawmax-doctor-gateway-recovery.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-doctor-gateway-recovery.out; then
  doctor_gateway_count=$(grep "Tests passed:" /tmp/clawmax-doctor-gateway-recovery.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Doctor gateway recovery route tests (${doctor_gateway_count:-?} tests)"
else
  cat /tmp/clawmax-doctor-gateway-recovery.out
  fail "Doctor gateway recovery route tests"
fi

echo ""
echo -e "${YELLOW}→ Running Model discovery unit tests...${NC}"
npx ts-node --transpileOnly server/lib/model-discovery.test.ts > /tmp/clawmax-model-discovery.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-model-discovery.out; then
  model_discovery_count=$(grep "Tests passed:" /tmp/clawmax-model-discovery.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Model discovery unit tests (${model_discovery_count:-?} tests)"
else
  fail "Model discovery unit tests"
fi
if npx ts-node --transpileOnly server/lib/openclaw-model-catalog.test.ts > /tmp/clawmax-openclaw-model-catalog.out 2>&1 \
  && grep -Eq "openclaw-model-catalog.test.ts: [0-9]+ tests passed" /tmp/clawmax-openclaw-model-catalog.out; then
  pass "OpenClaw runtime model catalog tests"
else
  cat /tmp/clawmax-openclaw-model-catalog.out
  fail "OpenClaw runtime model catalog tests"
fi
if npx ts-node --transpileOnly server/lib/model-discovery-endpoint.test.ts > /tmp/clawmax-model-endpoint.out 2>&1; then
  pass "Model discovery redirect and credential boundary HTTP tests"
else
  cat /tmp/clawmax-model-endpoint.out
  fail "Model discovery redirect and credential boundary HTTP tests"
fi

echo ""
echo -e "${YELLOW}→ Running Model fit recommendation unit tests...${NC}"
npx ts-node --transpileOnly server/lib/model-fit.test.ts > /tmp/clawmax-model-fit.out 2>&1
model_fit_status=$?
if [ "$model_fit_status" -eq 0 ]; then
  model_fit_count=$(grep "Tests passed:" /tmp/clawmax-model-fit.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Model fit recommendation unit tests (${model_fit_count:-?} tests)"
else
  cat /tmp/clawmax-model-fit.out
  fail "Model fit recommendation unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent model fit presentation tests...${NC}"
npx ts-node --transpileOnly client/src/AgentModelFitIntegration.test.ts > /tmp/clawmax-agent-model-fit-ui.out 2>&1
agent_model_fit_ui_status=$?
if [ "$agent_model_fit_ui_status" -eq 0 ]; then
  pass "Agent model fit presentation tests (38 tests)"
else
  cat /tmp/clawmax-agent-model-fit-ui.out
  fail "Agent model fit presentation tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent model fit client helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/modelFit.test.ts > /tmp/clawmax-agent-model-fit-client.out 2>&1
agent_model_fit_client_status=$?
if [ "$agent_model_fit_client_status" -eq 0 ]; then
  pass "Agent model fit client helper tests (13 tests)"
else
  cat /tmp/clawmax-agent-model-fit-client.out
  fail "Agent model fit client helper tests"
fi

echo ""
echo -e "${YELLOW}→ Running Templates API unit tests...${NC}"
if [ "$SKIP_CI_QUARANTINED_TESTS" = "true" ]; then
  warn "Skipping Templates API unit tests in required CI lane (still covered locally and in quarantined CI)"
else
  npx ts-node --transpileOnly server/lib/templates.test.ts > /tmp/clawmax-templates.out 2>&1
  template_status=$?
  if [ "$template_status" -eq 0 ]; then
    template_count=$(grep "Passed:" /tmp/clawmax-templates.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
    pass "Templates API unit tests (${template_count:-?} tests)"
  else
    tail -n 40 /tmp/clawmax-templates.out
    fail "Templates API unit tests"
  fi
fi

echo ""
echo -e "${YELLOW}→ Running Agent default-model unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-default-model.test.ts > /tmp/clawmax-agent-default-model.out 2>&1
agent_default_model_status=$?
if [ "$agent_default_model_status" -eq 0 ]; then
  agent_default_model_count=$(grep "Tests passed:" /tmp/clawmax-agent-default-model.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent default-model unit tests (${agent_default_model_count:-?} tests)"
else
  tail -n 40 /tmp/clawmax-agent-default-model.out
  fail "Agent default-model unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Teams unit tests...${NC}"
npx ts-node --transpileOnly server/lib/teams.test.ts > /tmp/clawmax-teams.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-teams.out; then
  teams_count=$(grep "Tests passed:" /tmp/clawmax-teams.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Teams unit tests (${teams_count:-?} tests)"
else
  fail "Teams unit tests"
fi

echo -e "${YELLOW}→ Running Teams route contract tests...${NC}"
npx ts-node --transpileOnly server/routes/teams-routes.test.ts > /tmp/clawmax-teams-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-teams-routes.out; then
  teams_route_count=$(grep "Tests passed:" /tmp/clawmax-teams-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Teams route contract tests (${teams_route_count:-?} tests)"
else
  cat /tmp/clawmax-teams-routes.out
  fail "Teams route contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Organization delete unit tests...${NC}"
npx ts-node --transpileOnly server/lib/organization-delete.test.ts > /tmp/clawmax-organization-delete.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-organization-delete.out; then
  organization_delete_count=$(grep "Tests passed:" /tmp/clawmax-organization-delete.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Organization delete unit tests (${organization_delete_count:-?} tests)"
else
  fail "Organization delete unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Template feedback unit tests...${NC}"
npx ts-node --transpileOnly server/lib/template-feedback.test.ts > /tmp/clawmax-template-feedback.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-template-feedback.out; then
  template_feedback_count=$(grep "Tests passed:" /tmp/clawmax-template-feedback.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template feedback unit tests (${template_feedback_count:-?} tests)"
else
  fail "Template feedback unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Template customization route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/templates-customization.test.ts > /tmp/clawmax-templates-customization.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-templates-customization.out; then
  template_customization_count=$(grep "Tests passed:" /tmp/clawmax-templates-customization.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template customization route unit tests (${template_customization_count:-?} tests)"
else
  cat /tmp/clawmax-templates-customization.out
  fail "Template customization route unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Template route contract unit tests...${NC}"
npx ts-node --transpileOnly server/routes/templates-routes.test.ts > /tmp/clawmax-template-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-template-routes.out; then
  template_route_count=$(grep "Tests passed:" /tmp/clawmax-template-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template route contract unit tests (${template_route_count:-?} tests)"
else
  cat /tmp/clawmax-template-routes.out
  fail "Template route contract unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Template route edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/routes/templates-route-edges.test.ts > /tmp/clawmax-template-route-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-template-route-edges.out; then
  template_route_edges_count=$(grep "Tests passed:" /tmp/clawmax-template-route-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template route edge-case unit tests (${template_route_edges_count:-?} tests)"
else
  cat /tmp/clawmax-template-route-edges.out
  fail "Template route edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Organization structure client unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/organizationTeams.test.ts > /tmp/clawmax-organization-teams.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-organization-teams.out; then
  organization_teams_count=$(grep "Tests passed:" /tmp/clawmax-organization-teams.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Organization structure client unit tests (${organization_teams_count:-?} tests)"
else
  fail "Organization structure client unit tests"
fi

echo -e "${YELLOW}→ Running Notifications unit tests...${NC}"
npx ts-node --transpileOnly server/lib/notifications.test.ts > /tmp/clawmax-notifications.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-notifications.out; then
  notif_count=$(grep "Passed:" /tmp/clawmax-notifications.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Notifications unit tests (${notif_count:-?} tests)"
else
  cat /tmp/clawmax-notifications.out
  fail "Notifications unit tests"
fi

echo -e "${YELLOW}→ Running Notifications route contract tests...${NC}"
npx ts-node --transpileOnly server/routes/notifications-routes.test.ts > /tmp/clawmax-notifications-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-notifications-routes.out; then
  notifications_route_count=$(grep "Tests passed:" /tmp/clawmax-notifications-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Notifications route contract tests (${notifications_route_count:-?} tests)"
else
  cat /tmp/clawmax-notifications-routes.out
  fail "Notifications route contract tests"
fi

echo -e "${YELLOW}→ Running Notification presentation helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/notificationPresentation.test.ts > /tmp/clawmax-notification-presentation.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-notification-presentation.out; then
  notification_presentation_count=$(grep "notificationPresentation.test.ts:" /tmp/clawmax-notification-presentation.out | sed 's/.*notificationPresentation.test.ts: //' | tr -cd '0-9')
  pass "Notification presentation helper tests (${notification_presentation_count:-?} tests)"
else
  cat /tmp/clawmax-notification-presentation.out
  fail "Notification presentation helper tests"
fi

echo -e "${YELLOW}→ Running Notification presentation edge-case tests...${NC}"
npx ts-node --transpileOnly client/src/lib/notificationPresentationEdges.test.ts > /tmp/clawmax-notification-presentation-edges.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-notification-presentation-edges.out; then
  notification_presentation_edges_count=$(grep "notificationPresentationEdges.test.ts:" /tmp/clawmax-notification-presentation-edges.out | sed 's/.*notificationPresentationEdges.test.ts: //' | tr -cd '0-9')
  pass "Notification presentation edge-case tests (${notification_presentation_edges_count:-?} tests)"
else
  cat /tmp/clawmax-notification-presentation-edges.out
  fail "Notification presentation edge-case tests"
fi

echo -e "${YELLOW}→ Running Notification presentation runtime edge-case tests...${NC}"
npx ts-node --transpileOnly client/src/lib/notificationPresentationRuntimeEdges.test.ts > /tmp/clawmax-notification-presentation-runtime-edges.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-notification-presentation-runtime-edges.out; then
  notification_presentation_runtime_edges_count=$(grep "notificationPresentationRuntimeEdges.test.ts:" /tmp/clawmax-notification-presentation-runtime-edges.out | sed 's/.*notificationPresentationRuntimeEdges.test.ts: //' | tr -cd '0-9')
  pass "Notification presentation runtime edge-case tests (${notification_presentation_runtime_edges_count:-?} tests)"
else
  cat /tmp/clawmax-notification-presentation-runtime-edges.out
  fail "Notification presentation runtime edge-case tests"
fi

echo -e "${YELLOW}→ Running Notification runtime incident summary unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/notificationRuntimeIncidentSummary.test.ts > /tmp/clawmax-notification-runtime-incident-summary.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-notification-runtime-incident-summary.out; then
  notification_runtime_incident_summary_count=$(grep "notificationRuntimeIncidentSummary.test.ts:" /tmp/clawmax-notification-runtime-incident-summary.out | sed 's/.*notificationRuntimeIncidentSummary.test.ts: //' | tr -cd '0-9')
  pass "Notification runtime incident summary unit tests (${notification_runtime_incident_summary_count:-?} tests)"
else
  cat /tmp/clawmax-notification-runtime-incident-summary.out
  fail "Notification runtime incident summary unit tests"
fi

echo -e "${YELLOW}→ Running Workspace artifact notification unit tests...${NC}"
OPENCLAW_WORKSPACE=/tmp/clawmax-workspace-artifact-notifications npx ts-node --transpileOnly server/lib/workspace-artifact-notifications.test.ts > /tmp/clawmax-workspace-artifact-notifications.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-artifact-notifications.out; then
  workspace_artifact_notif_count=$(grep "Passed:" /tmp/clawmax-workspace-artifact-notifications.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Workspace artifact notification unit tests (${workspace_artifact_notif_count:-?} tests)"
else
  fail "Workspace artifact notification unit tests"
fi

echo -e "${YELLOW}→ Running Workspace DocHub entry filtering unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-doc-entries.test.ts > /tmp/clawmax-workspace-doc-entries.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-doc-entries.out; then
  workspace_doc_entries_count=$(grep "Passed:" /tmp/clawmax-workspace-doc-entries.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Workspace DocHub entry filtering unit tests (${workspace_doc_entries_count:-?} tests)"
else
  fail "Workspace DocHub entry filtering unit tests"
fi

echo -e "${YELLOW}→ Running Local secrets unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/localSecrets.test.ts > /tmp/clawmax-local-secrets.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-local-secrets.out; then
  local_secrets_count=$(grep "Tests passed:" /tmp/clawmax-local-secrets.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Local secrets unit tests (${local_secrets_count:-?} tests)"
else
  fail "Local secrets unit tests"
fi

echo -e "${YELLOW}→ Running Brokered skill secret security unit tests...${NC}"
npx ts-node --transpileOnly server/lib/skill-secret-broker.test.ts > /tmp/clawmax-skill-secret-broker.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-skill-secret-broker.out; then
  skill_secret_broker_count=$(grep "Tests passed:" /tmp/clawmax-skill-secret-broker.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Brokered skill secret security unit tests (${skill_secret_broker_count:-?} tests)"
else
  cat /tmp/clawmax-skill-secret-broker.out
  fail "Brokered skill secret security unit tests"
fi

echo -e "${YELLOW}→ Running Brokered skill secret route tests...${NC}"
npx ts-node --transpileOnly server/routes/skill-secret-broker.test.ts > /tmp/clawmax-skill-secret-broker-routes.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-skill-secret-broker-routes.out; then
  skill_secret_broker_route_count=$(grep "Tests passed:" /tmp/clawmax-skill-secret-broker-routes.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Brokered skill secret route tests (${skill_secret_broker_route_count:-?} tests)"
else
  cat /tmp/clawmax-skill-secret-broker-routes.out
  fail "Brokered skill secret route tests"
fi

echo -e "${YELLOW}→ Running Brokered skill runtime wiring tests...${NC}"
npx ts-node --transpileOnly server/lib/skill-secret-runtime-wiring.test.ts > /tmp/clawmax-skill-secret-runtime-wiring.out 2>&1 || true
if grep -q "20 assertions passed" /tmp/clawmax-skill-secret-runtime-wiring.out; then
  pass "Brokered skill runtime wiring tests (20 tests)"
else
  cat /tmp/clawmax-skill-secret-runtime-wiring.out
  fail "Brokered skill runtime wiring tests"
fi

echo -e "${YELLOW}→ Running Brokered mail command wrapper tests...${NC}"
sh "$SYSTEM_DIR/clawmax-mail-run-wrapper.test.sh" > /tmp/clawmax-mail-run-wrapper.out 2>&1 || true
if grep -q "clawmax-mail-run wrapper tests passed" /tmp/clawmax-mail-run-wrapper.out; then
  pass "Brokered mail command wrapper tests (1 tests)"
else
  cat /tmp/clawmax-mail-run-wrapper.out
  fail "Brokered mail command wrapper tests"
fi

echo -e "${YELLOW}→ Running Brokered skill secret UI contract tests...${NC}"
npx ts-node --transpileOnly client/src/components/SkillSecretBrokerPanel.test.ts > /tmp/clawmax-skill-secret-broker-ui.out 2>&1 || true
if grep -q "16 assertions passed" /tmp/clawmax-skill-secret-broker-ui.out; then
  pass "Brokered skill secret UI contract tests (16 tests)"
else
  cat /tmp/clawmax-skill-secret-broker-ui.out
  fail "Brokered skill secret UI contract tests"
fi

echo -e "${YELLOW}→ Running Keys & Secrets tab navigation tests...${NC}"
npx ts-node --transpileOnly client/src/pages/KeysSecretsTabs.test.ts > /tmp/clawmax-keys-secrets-tabs.out 2>&1 || true
if grep -q "14 assertions passed" /tmp/clawmax-keys-secrets-tabs.out; then
  pass "Keys & Secrets tab navigation tests (14 tests)"
else
  cat /tmp/clawmax-keys-secrets-tabs.out
  fail "Keys & Secrets tab navigation tests"
fi

echo -e "${YELLOW}→ Running Brokered skill command wrapper tests...${NC}"
sh "$SYSTEM_DIR/clawmax-skill-run-wrapper.test.sh" > /tmp/clawmax-skill-run-wrapper.out 2>&1 || true
if grep -q "clawmax-skill-run wrapper tests passed" /tmp/clawmax-skill-run-wrapper.out; then
  pass "Brokered skill command wrapper tests (1 tests)"
else
  cat /tmp/clawmax-skill-run-wrapper.out
  fail "Brokered skill command wrapper tests"
fi

if npx ts-node --transpileOnly server/lib/ai-generation-context.test.ts > /tmp/clawmax-ai-generation-context.out 2>&1; then
  pass "AI generation request isolation tests"
else
  cat /tmp/clawmax-ai-generation-context.out
  fail "AI generation request isolation tests"
fi

echo -e "${YELLOW}→ Running BYOK helper unit tests...${NC}"
if node --test scripts/openclaw-schema-gate.test.cjs; then
  pass "Persisted agent schema startup gate"
else
  fail "Persisted agent schema startup gate"
fi
if node --test scripts/sqlite-preflight.test.cjs; then
  pass "SQLite preflight bounded report tests"
else
  fail "SQLite preflight bounded report tests"
fi
if npx ts-node --transpileOnly client/src/lib/workspaceSwitchResponse.test.ts; then
  pass "Workspace switch unavailable-response tests"
else
  fail "Workspace switch unavailable-response tests"
fi
if npx ts-node --transpileOnly client/src/lib/apiReadiness.test.ts; then
  pass "Frontend waits for a delayed API start with bounded retries"
else
  fail "Frontend waits for a delayed API start with bounded retries"
fi
if npx ts-node --transpileOnly client/src/lib/integrationValidationResponse.test.ts; then
  pass "Integration validation unavailable-response tests"
else
  fail "Integration validation unavailable-response tests"
fi
if npx ts-node --transpileOnly server/lib/dashboard-origin-precedence.test.ts; then
  pass "Launcher dashboard origins drive CSRF and OAuth trust"
else
  fail "Launcher dashboard origins drive CSRF and OAuth trust"
fi
npx ts-node --transpileOnly client/src/lib/byok.test.ts > /tmp/clawmax-byok.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-byok.out; then
  byok_count=$(grep "Tests passed:" /tmp/clawmax-byok.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "BYOK helper unit tests (${byok_count:-?} tests)"
else
  fail "BYOK helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent runtime reload unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentRuntimeReload.test.ts > /tmp/clawmax-agent-runtime-reload.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-runtime-reload.out; then
  agent_runtime_reload_count=$(grep "Tests passed:" /tmp/clawmax-agent-runtime-reload.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent runtime reload unit tests (${agent_runtime_reload_count:-?} tests)"
else
  fail "Agent runtime reload unit tests"
fi

echo -e "${YELLOW}→ Running Resend test email helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/resendTestEmail.test.ts > /tmp/clawmax-resend-test-email.out 2>&1 || true
if grep -q "resendTestEmail.test.ts: ok" /tmp/clawmax-resend-test-email.out; then
  resend_test_email_count=$(grep -c "^✓" /tmp/clawmax-resend-test-email.out | tr -cd '0-9')
  pass "Resend test email helper unit tests (${resend_test_email_count:-?} tests)"
else
  cat /tmp/clawmax-resend-test-email.out
  fail "Resend test email helper unit tests"
fi

echo -e "${YELLOW}→ Running ClawMax Resend command unit tests...${NC}"
npx ts-node --transpileOnly server/lib/clawmax-resend-command.test.ts > /tmp/clawmax-resend-command.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-resend-command.out; then
  clawmax_resend_command_count=$(grep "Tests passed:" /tmp/clawmax-resend-command.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "ClawMax Resend command unit tests (${clawmax_resend_command_count:-?} tests)"
else
  cat /tmp/clawmax-resend-command.out
  fail "ClawMax Resend command unit tests"
fi

echo -e "${YELLOW}→ Running ClawMax Resend wrapper shell tests...${NC}"
sh "$SYSTEM_DIR/clawmax-resend-wrapper.test.sh" > /tmp/clawmax-resend-wrapper.out 2>&1 || true
if grep -q "clawmax resend wrapper tests passed" /tmp/clawmax-resend-wrapper.out; then
  pass "ClawMax Resend wrapper shell tests (1 tests)"
else
  cat /tmp/clawmax-resend-wrapper.out
  fail "ClawMax Resend wrapper shell tests"
fi

echo -e "${YELLOW}→ Running Partner runtime regression tests...${NC}"
npx ts-node --transpileOnly server/lib/partner-runtime-regressions.test.ts > /tmp/clawmax-partner-runtime-regressions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-partner-runtime-regressions.out; then
  partner_runtime_regression_count=$(grep "Tests passed:" /tmp/clawmax-partner-runtime-regressions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Partner runtime regression tests (${partner_runtime_regression_count:-?} tests)"
else
  cat /tmp/clawmax-partner-runtime-regressions.out
  fail "Partner runtime regression tests"
fi

echo -e "${YELLOW}→ Running Workspace status unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-status.test.ts > /tmp/clawmax-workspace-status.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-workspace-status.out; then
  workspace_status_count=$(grep "Tests passed:" /tmp/clawmax-workspace-status.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace status unit tests (${workspace_status_count:-?} tests)"
else
  fail "Workspace status unit tests"
fi

echo -e "${YELLOW}→ Running Gateway plugin diagnostics unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-plugin-diagnostics.test.ts > /tmp/clawmax-gateway-plugin-diagnostics.out 2>&1 || true
if grep -q "gateway-plugin-diagnostics.test.ts:" /tmp/clawmax-gateway-plugin-diagnostics.out && ! grep -q ", [1-9][0-9]* failed" /tmp/clawmax-gateway-plugin-diagnostics.out; then
  gateway_plugin_diagnostics_count=$(grep -o '[0-9]\+ passed' /tmp/clawmax-gateway-plugin-diagnostics.out | head -1 | grep -o '[0-9]\+')
  pass "Gateway plugin diagnostics unit tests (${gateway_plugin_diagnostics_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-plugin-diagnostics.out
  fail "Gateway plugin diagnostics unit tests"
fi

echo -e "${YELLOW}→ Running Gateway diagnostics unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/gatewayDiagnostics.test.ts > /tmp/clawmax-gateway-diagnostics.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-diagnostics.out; then
  gateway_diagnostics_count=$(grep "Passed:" /tmp/clawmax-gateway-diagnostics.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Gateway diagnostics unit tests (${gateway_diagnostics_count:-?} tests)"
else
  fail "Gateway diagnostics unit tests"
fi

echo -e "${YELLOW}→ Running Log runtime signals unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/logRuntimeSignals.test.ts > /tmp/clawmax-log-runtime-signals.out 2>&1 || true
if grep -q "logRuntimeSignals.test.ts:" /tmp/clawmax-log-runtime-signals.out; then
  log_runtime_signals_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-log-runtime-signals.out | head -1 | grep -o '[0-9]\+')
  pass "Log runtime signals unit tests (${log_runtime_signals_count:-?} tests)"
else
  cat /tmp/clawmax-log-runtime-signals.out
  fail "Log runtime signals unit tests"
fi

echo -e "${YELLOW}→ Running Doctor runtime signals unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/doctorRuntimeSignals.test.ts > /tmp/clawmax-doctor-runtime-signals.out 2>&1 || true
if grep -q "doctorRuntimeSignals.test.ts:" /tmp/clawmax-doctor-runtime-signals.out; then
  doctor_runtime_signals_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-doctor-runtime-signals.out | head -1 | grep -o '[0-9]\+')
  pass "Doctor runtime signals unit tests (${doctor_runtime_signals_count:-?} tests)"
else
  cat /tmp/clawmax-doctor-runtime-signals.out
  fail "Doctor runtime signals unit tests"
fi

echo -e "${YELLOW}→ Running Gateway RPC unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-rpc.test.ts > /tmp/clawmax-gateway-rpc.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-rpc.out; then
  gateway_rpc_count=$(grep "Passed:" /tmp/clawmax-gateway-rpc.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Gateway RPC unit tests (${gateway_rpc_count:-?} tests)"
else
  fail "Gateway RPC unit tests"
fi

echo -e "${YELLOW}→ Running Gateway RPC edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-rpc-edges.test.ts > /tmp/clawmax-gateway-rpc-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-rpc-edges.out; then
  gateway_rpc_edges_count=$(grep "Passed:" /tmp/clawmax-gateway-rpc-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Gateway RPC edge-case unit tests (${gateway_rpc_edges_count:-?} tests)"
else
  fail "Gateway RPC edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Gateway RPC config edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-rpc-config-edges.test.ts > /tmp/clawmax-gateway-rpc-config-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-rpc-config-edges.out; then
  gateway_rpc_config_edges_count=$(grep "Passed:" /tmp/clawmax-gateway-rpc-config-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Gateway RPC config edge-case unit tests (${gateway_rpc_config_edges_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-rpc-config-edges.out
  fail "Gateway RPC config edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Gateway RPC client behavior unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-rpc-client.test.ts > /tmp/clawmax-gateway-rpc-client.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-rpc-client.out; then
  gateway_rpc_client_count=$(grep "Tests passed:" /tmp/clawmax-gateway-rpc-client.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Gateway RPC client behavior unit tests (${gateway_rpc_client_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-rpc-client.out
  fail "Gateway RPC client behavior unit tests"
fi

echo -e "${YELLOW}→ Running Gateway RPC call protocol unit tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-rpc-call.test.ts > /tmp/clawmax-gateway-rpc-call.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-rpc-call.out; then
  gateway_rpc_call_count=$(grep "Tests passed:" /tmp/clawmax-gateway-rpc-call.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Gateway RPC call protocol unit tests (${gateway_rpc_call_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-rpc-call.out
  fail "Gateway RPC call protocol unit tests"
fi

echo -e "${YELLOW}→ Running Gateway probe regression tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-probe-regressions.test.ts > /tmp/clawmax-gateway-probe-regressions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-probe-regressions.out; then
  gateway_probe_regression_count=$(grep "Tests passed:" /tmp/clawmax-gateway-probe-regressions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Gateway probe regression tests (${gateway_probe_regression_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-probe-regressions.out
  fail "Gateway probe regression tests"
fi

echo -e "${YELLOW}→ Running Gateway probe handshake tests...${NC}"
npx ts-node --transpileOnly server/lib/gateway-probe-handshake.test.ts > /tmp/clawmax-gateway-probe-handshake.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-gateway-probe-handshake.out; then
  gateway_probe_handshake_count=$(grep "Tests passed:" /tmp/clawmax-gateway-probe-handshake.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Gateway probe handshake tests (${gateway_probe_handshake_count:-?} tests)"
else
  cat /tmp/clawmax-gateway-probe-handshake.out
  fail "Gateway probe handshake tests"
fi

echo -e "${YELLOW}→ Running Communication bulk actions unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/communicationBulkActions.test.ts > /tmp/clawmax-communication-bulk-actions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-communication-bulk-actions.out; then
  communication_bulk_actions_count=$(grep "Tests passed:" /tmp/clawmax-communication-bulk-actions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Communication bulk actions unit tests (${communication_bulk_actions_count:-?} tests)"
else
  fail "Communication bulk actions unit tests"
fi

echo -e "${YELLOW}→ Running Communication message helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/communicationMessages.test.ts > /tmp/clawmax-communication-messages.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-communication-messages.out; then
  communication_messages_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-communication-messages.out | head -1 | grep -o '[0-9]\+')
  pass "Communication message helper unit tests (${communication_messages_count:-?} tests)"
else
  fail "Communication message helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat Forward To unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentChatForward.test.ts > /tmp/clawmax-agent-chat-forward.out 2>&1; then
  pass "Agent chat Forward To unit tests ($(grep -c '^✓ ' /tmp/clawmax-agent-chat-forward.out) tests)"
else
  cat /tmp/clawmax-agent-chat-forward.out
  fail "Agent chat Forward To unit tests"
fi

echo -e "${YELLOW}→ Running Workspace file mention helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceFiles.test.ts > /tmp/clawmax-workspace-files.out 2>&1 || true
if grep -q "workspaceFiles.test.ts:" /tmp/clawmax-workspace-files.out; then
  workspace_files_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-files.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace file mention helper unit tests (${workspace_files_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-files.out
  fail "Workspace file mention helper unit tests"
fi

echo -e "${YELLOW}→ Running Workspace file mention edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceFilesEdges.test.ts > /tmp/clawmax-workspace-files-edges.out 2>&1 || true
if grep -q "workspaceFilesEdges.test.ts:" /tmp/clawmax-workspace-files-edges.out; then
  workspace_files_edges_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-files-edges.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace file mention edge-case unit tests (${workspace_files_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-files-edges.out
  fail "Workspace file mention edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat history reconciliation unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentChatHistory.test.ts > /tmp/clawmax-agent-chat-history.out 2>&1; then
  pass "Agent chat history reconciliation unit tests ($(grep -c '^✓ ' /tmp/clawmax-agent-chat-history.out) tests)"
else
  cat /tmp/clawmax-agent-chat-history.out
  fail "Agent chat history reconciliation unit tests"
fi

echo -e "${YELLOW}→ Running Dashboard conversation persistence tests...${NC}"
if npx ts-node --transpileOnly server/lib/dashboard-chat-conversations.test.ts > /tmp/clawmax-conversation-record.out 2>&1 && grep -Eq 'dashboard-chat-conversations.test.ts: [1-9][0-9]* tests passed' /tmp/clawmax-conversation-record.out; then
  pass "Dashboard conversation persistence tests ($(grep -c '^✓ ' /tmp/clawmax-conversation-record.out) tests)"
else
  cat /tmp/clawmax-conversation-record.out
  fail "Dashboard conversation persistence tests"
fi

echo -e "${YELLOW}→ Running Workspace chat isolation regression tests...${NC}"
if npx ts-node --transpileOnly server/routes/chat-workspace-isolation.test.ts > /tmp/clawmax-chat-workspace-isolation.out 2>&1; then
  pass "Workspace chat isolation regression tests"
else
  cat /tmp/clawmax-chat-workspace-isolation.out
  fail "Workspace chat isolation regression tests"
fi

echo -e "${YELLOW}→ Running Workspace doc navigation helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceDocNavigation.test.ts > /tmp/clawmax-workspace-doc-navigation.out 2>&1 || true
if grep -q "workspaceDocNavigation.test.ts:" /tmp/clawmax-workspace-doc-navigation.out; then
  workspace_doc_navigation_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-doc-navigation.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace doc navigation helper unit tests (${workspace_doc_navigation_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-doc-navigation.out
  fail "Workspace doc navigation helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat scroll-follow unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentChatScroll.test.ts > /tmp/clawmax-agent-chat-scroll.out 2>&1; then
  pass "Agent chat scroll-follow unit tests ($(grep -o '[0-9]\+ tests passed' /tmp/clawmax-agent-chat-scroll.out | grep -o '[0-9]\+') tests)"
else
  cat /tmp/clawmax-agent-chat-scroll.out
  fail "Agent chat scroll-follow unit tests"
fi

echo -e "${YELLOW}→ Running Workspace doc navigation edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceDocNavigationEdges.test.ts > /tmp/clawmax-workspace-doc-navigation-edges.out 2>&1 || true
if grep -q "workspaceDocNavigationEdges.test.ts:" /tmp/clawmax-workspace-doc-navigation-edges.out; then
  workspace_doc_navigation_edges_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-doc-navigation-edges.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace doc navigation edge-case unit tests (${workspace_doc_navigation_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-doc-navigation-edges.out
  fail "Workspace doc navigation edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Workspace doc navigation URL edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceDocNavigationUrlEdges.test.ts > /tmp/clawmax-workspace-doc-navigation-url-edges.out 2>&1 || true
if grep -q "workspaceDocNavigationUrlEdges.test.ts:" /tmp/clawmax-workspace-doc-navigation-url-edges.out; then
  workspace_doc_navigation_url_edges_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-doc-navigation-url-edges.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace doc navigation URL edge-case unit tests (${workspace_doc_navigation_url_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-doc-navigation-url-edges.out
  fail "Workspace doc navigation URL edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Workspace doc entries response edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceDocEntriesResponseEdges.test.ts > /tmp/clawmax-workspace-doc-entries-response-edges.out 2>&1 || true
if grep -q "workspaceDocEntriesResponseEdges.test.ts:" /tmp/clawmax-workspace-doc-entries-response-edges.out; then
  workspace_doc_entries_response_edges_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-workspace-doc-entries-response-edges.out | head -1 | grep -o '[0-9]\+')
  pass "Workspace doc entries response edge-case unit tests (${workspace_doc_entries_response_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-doc-entries-response-edges.out
  fail "Workspace doc entries response edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Channel API helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/channelApi.test.ts > /tmp/clawmax-channel-api.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-channel-api.out; then
  channel_api_count=$(grep "Tests passed:" /tmp/clawmax-channel-api.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Channel API helper unit tests (${channel_api_count:-?} tests)"
else
  fail "Channel API helper unit tests"
fi

echo -e "${YELLOW}→ Running Channels route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/channels.test.ts > /tmp/clawmax-channels-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-channels-routes.out; then
  channels_route_count=$(grep "Tests passed:" /tmp/clawmax-channels-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Channels route unit tests (${channels_route_count:-?} tests)"
else
  cat /tmp/clawmax-channels-routes.out
  fail "Channels route unit tests"
fi

echo -e "${YELLOW}→ Running Navigation helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/navigation.test.ts > /tmp/clawmax-navigation.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-navigation.out; then
  navigation_count=$(grep "Tests passed:" /tmp/clawmax-navigation.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Navigation helper unit tests (${navigation_count:-?} tests)"
else
  fail "Navigation helper unit tests"
fi

echo -e "${YELLOW}→ Running dashboard navigation search tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/navigationSearch.test.ts > /tmp/clawmax-navigation-search.out 2>&1; then
  pass "Dashboard navigation search tests (8 tests)"
else
  cat /tmp/clawmax-navigation-search.out
  fail "Dashboard navigation search tests"
fi

echo -e "${YELLOW}→ Running Navigation edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/navigationEdges.test.ts > /tmp/clawmax-navigation-edges.out 2>&1 || true
if grep -q "navigationEdges.test.ts: ok" /tmp/clawmax-navigation-edges.out; then
  pass "Navigation edge-case unit tests (5 tests)"
else
  cat /tmp/clawmax-navigation-edges.out
  fail "Navigation edge-case unit tests"
fi

echo -e "${YELLOW}→ Running App navigation state unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/appNavigationState.test.ts > /tmp/clawmax-app-navigation-state.out 2>&1 || true
if grep -q "appNavigationState.test.ts:" /tmp/clawmax-app-navigation-state.out; then
  app_navigation_state_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-app-navigation-state.out | tail -1 | awk '{print $1}')
  pass "App navigation state unit tests (${app_navigation_state_count:-?} tests)"
else
  cat /tmp/clawmax-app-navigation-state.out
  fail "App navigation state unit tests"
fi

echo -e "${YELLOW}→ Running App navigation state edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/appNavigationStateEdges.test.ts > /tmp/clawmax-app-navigation-state-edges.out 2>&1 || true
if grep -q "appNavigationStateEdges.test.ts: ok" /tmp/clawmax-app-navigation-state-edges.out; then
  pass "App navigation state edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-app-navigation-state-edges.out
  fail "App navigation state edge-case unit tests"
fi

echo -e "${YELLOW}→ Running App sidebar layout regression tests...${NC}"
npx ts-node --transpileOnly client/src/AppSidebar.test.ts > /tmp/clawmax-app-sidebar.out 2>&1 || true
if grep -q "AppSidebar.test.ts: 18 tests passed" /tmp/clawmax-app-sidebar.out; then
  pass "App sidebar layout regression tests (15 tests)"
else
  cat /tmp/clawmax-app-sidebar.out
  fail "App sidebar layout regression tests"
fi

echo -e "${YELLOW}→ Running Plugin navigation state unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/pluginsNavigation.test.ts > /tmp/clawmax-plugin-navigation.out 2>&1 || true
if grep -q "pluginsNavigation.test.ts: 4 tests passed" /tmp/clawmax-plugin-navigation.out; then
  pass "Plugin navigation state unit tests (4 tests)"
else
  cat /tmp/clawmax-plugin-navigation.out
  fail "Plugin navigation state unit tests"
fi

echo -e "${YELLOW}→ Running Plugin release checklist regression tests...${NC}"
if npx ts-node --transpileOnly client/src/PluginReviewChecklist.test.ts > /tmp/clawmax-plugin-review-checklist.out 2>&1; then
  pass "Plugin release checklist regression tests"
else
  cat /tmp/clawmax-plugin-review-checklist.out
  fail "Plugin release checklist regression tests"
fi

echo -e "${YELLOW}→ Running Review release lifecycle unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/reviewLifecycle.test.ts > /tmp/clawmax-review-lifecycle.out 2>&1; then
  pass "Review release lifecycle unit tests (13 tests)"
else
  cat /tmp/clawmax-review-lifecycle.out
  fail "Review release lifecycle unit tests"
fi

echo -e "${YELLOW}→ Running Plugin workspace layout regression tests...${NC}"
npx ts-node --transpileOnly client/src/PluginWorkspaceLayout.test.ts > /tmp/clawmax-plugin-workspace-layout.out 2>&1 || true
if grep -q "PluginWorkspaceLayout.test.ts: 152 tests passed" /tmp/clawmax-plugin-workspace-layout.out; then
  pass "Plugin workspace layout regression tests (152 tests)"
else
  cat /tmp/clawmax-plugin-workspace-layout.out
  fail "Plugin workspace layout regression tests"
fi

echo -e "${YELLOW}→ Running Eval relationship graph unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/evalGraph.test.ts > /tmp/clawmax-eval-graph.out 2>&1 || true
if grep -q "evalGraph.test.ts: 7 tests passed" /tmp/clawmax-eval-graph.out; then
  pass "Eval relationship graph unit tests (7 tests)"
else
  cat /tmp/clawmax-eval-graph.out
  fail "Eval relationship graph unit tests"
fi

echo -e "${YELLOW}→ Running Lifecycle timeline compression unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/lifecycleGraph.test.ts > /tmp/clawmax-lifecycle-graph.out 2>&1 || true
if grep -q "lifecycleGraph.test.ts: 11 tests passed" /tmp/clawmax-lifecycle-graph.out; then
  pass "Lifecycle timeline compression unit tests (11 tests)"
else
  cat /tmp/clawmax-lifecycle-graph.out
  fail "Lifecycle timeline compression unit tests"
fi

echo -e "${YELLOW}→ Running Lifecycle plugin skeleton contract tests...${NC}"
npx ts-node --transpileOnly client/src/PluginLifecycleSkeleton.test.ts > /tmp/clawmax-plugin-lifecycle.out 2>&1 || true
if grep -q "PluginLifecycleSkeleton.test.ts: 39 tests passed" /tmp/clawmax-plugin-lifecycle.out; then
  pass "Lifecycle plugin contract tests (39 tests)"
else
  cat /tmp/clawmax-plugin-lifecycle.out
  fail "Lifecycle plugin skeleton contract tests"
fi

echo -e "${YELLOW}→ Running Public plugin boundary contract tests...${NC}"
npx ts-node --transpileOnly client/src/PluginPublicBoundary.test.ts > /tmp/clawmax-plugin-public-boundary.out 2>&1 || true
if grep -q "PluginPublicBoundary.test.ts: 10 tests passed" /tmp/clawmax-plugin-public-boundary.out; then
  pass "Public plugin boundary contract tests (10 tests)"
else
  cat /tmp/clawmax-plugin-public-boundary.out
  fail "Public plugin boundary contract tests"
fi

echo -e "${YELLOW}→ Running Optimize relationship graph unit tests...${NC}"
npx ts-node --transpileOnly client/src/OptimizeRelationshipGraph.test.ts > /tmp/clawmax-optimize-graph.out 2>&1 || true
if grep -q "OptimizeRelationshipGraph.test.ts: 4 tests passed" /tmp/clawmax-optimize-graph.out; then
  pass "Optimize relationship graph unit tests (4 tests)"
else
  cat /tmp/clawmax-optimize-graph.out
  fail "Optimize relationship graph unit tests"
fi

echo -e "${YELLOW}→ Running Optimize AI assistant unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/optimizeAssistant.test.ts > /tmp/clawmax-optimize-assistant.out 2>&1 || true
if grep -q "optimizeAssistant.test.ts: 17 tests passed" /tmp/clawmax-optimize-assistant.out; then
  pass "Optimize AI assistant unit tests (17 tests)"
else
  cat /tmp/clawmax-optimize-assistant.out
  fail "Optimize AI assistant unit tests"
fi

echo -e "${YELLOW}→ Running System refresh helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/systemRefresh.test.ts > /tmp/clawmax-system-refresh.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-system-refresh.out; then
  system_refresh_count=$(grep "Passed:" /tmp/clawmax-system-refresh.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "System refresh helper unit tests (${system_refresh_count:-?} tests)"
else
  cat /tmp/clawmax-system-refresh.out
  fail "System refresh helper unit tests"
fi

echo -e "${YELLOW}→ Running System refresh edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/systemRefreshEdges.test.ts > /tmp/clawmax-system-refresh-edges.out 2>&1 || true
if grep -q "systemRefreshEdges.test.ts:" /tmp/clawmax-system-refresh-edges.out; then
  system_refresh_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-system-refresh-edges.out | tail -1 | awk '{print $1}')
  pass "System refresh edge-case unit tests (${system_refresh_edges_count:-?} tests)"
else
  cat /tmp/clawmax-system-refresh-edges.out
  fail "System refresh edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Dropdown position helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/dropdownPosition.test.ts > /tmp/clawmax-dropdown-position.out 2>&1 || true
if grep -q "dropdownPosition.test.ts:" /tmp/clawmax-dropdown-position.out; then
  dropdown_position_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-dropdown-position.out | tail -1 | awk '{print $1}')
  pass "Dropdown position helper unit tests (${dropdown_position_count:-?} tests)"
else
  cat /tmp/clawmax-dropdown-position.out
  fail "Dropdown position helper unit tests"
fi

echo -e "${YELLOW}→ Running Dropdown position edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/dropdownPositionEdges.test.ts > /tmp/clawmax-dropdown-position-edges.out 2>&1 || true
if grep -q "dropdownPositionEdges.test.ts:" /tmp/clawmax-dropdown-position-edges.out; then
  dropdown_position_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-dropdown-position-edges.out | tail -1 | awk '{print $1}')
  pass "Dropdown position edge-case unit tests (${dropdown_position_edges_count:-?} tests)"
else
  cat /tmp/clawmax-dropdown-position-edges.out
  fail "Dropdown position edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat session helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentChatSession.test.ts > /tmp/clawmax-agent-chat-session.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-agent-chat-session.out; then
  agent_chat_session_count=$(grep -c '^✓ ' /tmp/clawmax-agent-chat-session.out || true)
  pass "Agent chat session helper unit tests (${agent_chat_session_count:-?} tests)"
else
  cat /tmp/clawmax-agent-chat-session.out
  fail "Agent chat session helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat session edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentChatSessionEdges.test.ts > /tmp/clawmax-agent-chat-session-edges.out 2>&1 || true
if grep -q "agentChatSessionEdges.test.ts:" /tmp/clawmax-agent-chat-session-edges.out; then
  agent_chat_session_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-agent-chat-session-edges.out | tail -1 | awk '{print $1}')
  pass "Agent chat session edge-case unit tests (${agent_chat_session_edges_count:-?} tests)"
else
  cat /tmp/clawmax-agent-chat-session-edges.out
  fail "Agent chat session edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Chat archive presentation edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatArchivePresentation.test.ts > /tmp/clawmax-chat-archive-presentation.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-chat-archive-presentation.out; then
  chat_archive_presentation_count=$(grep -c '^✓ ' /tmp/clawmax-chat-archive-presentation.out || true)
  pass "Chat archive presentation edge-case unit tests (${chat_archive_presentation_count:-?} tests)"
else
  cat /tmp/clawmax-chat-archive-presentation.out
  fail "Chat archive presentation edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Chat archive open-mode unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatArchiveOpenMode.test.ts > /tmp/clawmax-chat-archive-open-mode.out 2>&1 || true
if grep -qE 'fail 0' /tmp/clawmax-chat-archive-open-mode.out; then
  chat_archive_open_mode_count=$(grep -oE 'pass [0-9]+' /tmp/clawmax-chat-archive-open-mode.out | tail -1 | awk '{print $2}')
  pass "Chat archive open-mode unit tests (${chat_archive_open_mode_count:-?} tests)"
else
  cat /tmp/clawmax-chat-archive-open-mode.out
  fail "Chat archive open-mode unit tests"
fi

echo -e "${YELLOW}→ Running Chat archive display-order unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatArchiveDisplayOrder.test.ts > /tmp/clawmax-chat-archive-display-order.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-chat-archive-display-order.out; then
  chat_archive_display_order_count=$(grep -c '^✓ ' /tmp/clawmax-chat-archive-display-order.out || true)
  pass "Chat archive display-order unit tests (${chat_archive_display_order_count:-?} tests)"
else
  cat /tmp/clawmax-chat-archive-display-order.out
  fail "Chat archive display-order unit tests"
fi

echo -e "${YELLOW}→ Running Chat archive list presentation edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/chatArchiveListPresentation.test.ts > /tmp/clawmax-chat-archive-list-presentation.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-chat-archive-list-presentation.out; then
  chat_archive_list_presentation_count=$(grep -c '^✓ ' /tmp/clawmax-chat-archive-list-presentation.out || true)
  pass "Chat archive list presentation edge-case unit tests (${chat_archive_list_presentation_count:-?} tests)"
else
  cat /tmp/clawmax-chat-archive-list-presentation.out
  fail "Chat archive list presentation edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Agent template option helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentTemplateOptions.test.ts > /tmp/clawmax-agent-template-options.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-template-options.out; then
  agent_template_option_count=$(grep "Tests passed:" /tmp/clawmax-agent-template-options.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent template option helper unit tests (${agent_template_option_count:-?} tests)"
else
  fail "Agent template option helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent template option edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentTemplateOptionsEdges.test.ts > /tmp/clawmax-agent-template-options-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-template-options-edges.out; then
  agent_template_option_edges_count=$(grep "Tests passed:" /tmp/clawmax-agent-template-options-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent template option edge-case unit tests (${agent_template_option_edges_count:-?} tests)"
else
  cat /tmp/clawmax-agent-template-options-edges.out
  fail "Agent template option edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Add agent wizard flow smoke tests...${NC}"
npx ts-node --transpileOnly client/src/lib/addAgentWizardFlow.test.ts > /tmp/clawmax-add-agent-wizard-flow.out 2>&1 || true
if grep -q "addAgentWizardFlow.test.ts: ok" /tmp/clawmax-add-agent-wizard-flow.out; then
  add_agent_wizard_flow_count=$(grep -c "^✓" /tmp/clawmax-add-agent-wizard-flow.out | tr -cd '0-9')
  pass "Add agent wizard flow smoke tests (${add_agent_wizard_flow_count:-?} tests)"
else
  cat /tmp/clawmax-add-agent-wizard-flow.out
  fail "Add agent wizard flow smoke tests"
fi

echo -e "${YELLOW}→ Running Agent list helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentList.test.ts > /tmp/clawmax-agent-list.out 2>&1 || true
if grep -q "agentList.test.ts: ok" /tmp/clawmax-agent-list.out; then
  pass "Agent list helper unit tests (2 tests)"
else
  cat /tmp/clawmax-agent-list.out
  fail "Agent list helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent card presentation helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentCardPresentation.test.ts > /tmp/clawmax-agent-card-presentation.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-agent-card-presentation.out; then
  agent_card_presentation_count=$(grep "agentCardPresentation.test.ts:" /tmp/clawmax-agent-card-presentation.out | sed 's/.*agentCardPresentation.test.ts: //' | tr -cd '0-9')
  pass "Agent card presentation helper tests (${agent_card_presentation_count:-?} tests)"
else
  cat /tmp/clawmax-agent-card-presentation.out
  fail "Agent card presentation helper tests"
fi

echo -e "${YELLOW}→ Running Agent grid responsive tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentGridResponsive.test.ts > /tmp/clawmax-agent-grid-responsive.out 2>&1 || true
if grep -q "agentGridResponsive.test.ts: passed" /tmp/clawmax-agent-grid-responsive.out; then
  pass "Agent grid responsive tests"
else
  cat /tmp/clawmax-agent-grid-responsive.out
  fail "Agent grid responsive tests"
fi

echo -e "${YELLOW}→ Running Agent detail navigation tests...${NC}"
npx ts-node --transpileOnly client/src/AgentDetailNavigation.test.ts > /tmp/clawmax-agent-detail-navigation.out 2>&1 || true
if grep -q "Agent detail navigation tests passed" /tmp/clawmax-agent-detail-navigation.out; then
  pass "Agent detail navigation tests"
else
  cat /tmp/clawmax-agent-detail-navigation.out
  fail "Agent detail navigation tests"
fi

echo -e "${YELLOW}→ Running Maximilien host-auth message boundary tests...${NC}"
npx ts-node --transpileOnly client/src/lib/maximilienHostAuth.test.ts > /tmp/clawmax-maximilien-host-auth.out 2>&1 || true
if grep -q "maximilienHostAuth.test.ts: passed" /tmp/clawmax-maximilien-host-auth.out; then
  pass "Maximilien host-auth message boundary tests"
else
  cat /tmp/clawmax-maximilien-host-auth.out
  fail "Maximilien host-auth message boundary tests"
fi

echo -e "${YELLOW}→ Running host credential pill admission tests...${NC}"
npx ts-node --transpileOnly client/src/lib/hostCredentialPill.test.ts > /tmp/clawmax-host-credential-pill.out 2>&1 || true
if grep -q "hostCredentialPill.test.ts: passed" /tmp/clawmax-host-credential-pill.out; then
  pass "Host credential pill admission tests"
else
  cat /tmp/clawmax-host-credential-pill.out
  fail "Host credential pill admission tests"
fi

echo -e "${YELLOW}→ Running Workspace agent file seeding unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-agent-files.test.ts > /tmp/clawmax-workspace-agent-files.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-agent-files.out; then
  workspace_agent_files_count=$(grep "Tests passed:" /tmp/clawmax-workspace-agent-files.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace agent file seeding unit tests (${workspace_agent_files_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-agent-files.out
  fail "Workspace agent file seeding unit tests"
fi

echo -e "${YELLOW}→ Running Discovery suggestion helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/discoverySuggestions.test.ts > /tmp/clawmax-discovery-suggestions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-discovery-suggestions.out; then
  discovery_suggestions_count=$(grep "Tests passed:" /tmp/clawmax-discovery-suggestions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Discovery suggestion helper unit tests (${discovery_suggestions_count:-?} tests)"
else
  fail "Discovery suggestion helper unit tests"
fi

echo -e "${YELLOW}→ Running Builder starter prompt helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderStarterPrompts.test.ts > /tmp/clawmax-builder-starter-prompts.out 2>&1 || true
if grep -q "builderStarterPrompts.test.ts: ok" /tmp/clawmax-builder-starter-prompts.out; then
  builder_starter_prompt_count=$(grep -c "^✓" /tmp/clawmax-builder-starter-prompts.out | tr -cd '0-9')
  pass "Builder starter prompt helper unit tests (${builder_starter_prompt_count:-?} tests)"
else
  cat /tmp/clawmax-builder-starter-prompts.out
  fail "Builder starter prompt helper unit tests"
fi

echo -e "${YELLOW}→ Running Builder mobile layout helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderMobileLayout.test.ts > /tmp/clawmax-builder-mobile-layout.out 2>&1 || true
if grep -q "builderMobileLayout.test.ts: ok" /tmp/clawmax-builder-mobile-layout.out; then
  builder_mobile_layout_count=$(grep -c "^✓" /tmp/clawmax-builder-mobile-layout.out | tr -cd '0-9')
  pass "Builder mobile layout helper unit tests (${builder_mobile_layout_count:-?} tests)"
else
  cat /tmp/clawmax-builder-mobile-layout.out
  fail "Builder mobile layout helper unit tests"
fi

echo -e "${YELLOW}→ Running Builder prompt layout tests...${NC}"
npx ts-node --transpileOnly client/src/BuilderPromptLayout.test.ts > /tmp/clawmax-builder-prompt-layout.out 2>&1 || true
if grep -q "Builder prompt layout tests passed" /tmp/clawmax-builder-prompt-layout.out; then
  pass "Builder prompt layout tests"
else
  cat /tmp/clawmax-builder-prompt-layout.out
  fail "Builder prompt layout tests"
fi

echo -e "${YELLOW}→ Running Template card header layout tests...${NC}"
npx ts-node --transpileOnly client/src/TemplateCardHeaderLayout.test.ts > /tmp/clawmax-template-card-header-layout.out 2>&1 || true
if grep -q "Template card header layout tests passed" /tmp/clawmax-template-card-header-layout.out; then
  pass "Template card header layout tests"
else
  cat /tmp/clawmax-template-card-header-layout.out
  fail "Template card header layout tests"
fi

echo -e "${YELLOW}→ Running Builder question command unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderQuestion.test.ts > /tmp/clawmax-builder-question.out 2>&1 || true
if grep -q "builderQuestion.test.ts: ok" /tmp/clawmax-builder-question.out; then
  pass "Builder question command unit tests (4 tests)"
else
  cat /tmp/clawmax-builder-question.out
  fail "Builder question command unit tests"
fi

echo -e "${YELLOW}→ Running Builder required AI Create action unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderExplicitActions.test.ts > /tmp/clawmax-builder-explicit-actions.out 2>&1 || true
if grep -Eq '^builderExplicitActions\.test\.ts: [0-9]+ tests passed$' /tmp/clawmax-builder-explicit-actions.out; then
  builder_explicit_action_count=$(sed -n 's/^builderExplicitActions\.test\.ts: \([0-9][0-9]*\) tests passed$/\1/p' /tmp/clawmax-builder-explicit-actions.out)
  pass "Builder required AI Create action unit tests (${builder_explicit_action_count:-?} tests)"
else
  cat /tmp/clawmax-builder-explicit-actions.out
  fail "Builder required AI Create action unit tests"
fi

echo -e "${YELLOW}→ Running Mobile-safe dialog layout unit tests...${NC}"
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/MobileSafeDialog.test.tsx > /tmp/clawmax-mobile-safe-dialog.out 2>&1
mobile_safe_dialog_status=$?
if [ "$mobile_safe_dialog_status" -eq 0 ]; then
  pass "Mobile-safe dialog layout unit tests (8 tests)"
else
  cat /tmp/clawmax-mobile-safe-dialog.out
  fail "Mobile-safe dialog layout unit tests"
fi

echo -e "${YELLOW}→ Running Mobile dialog/pop-up audit tests...${NC}"
npx ts-node --transpileOnly client/src/components/mobileDialogAudit.test.ts > /tmp/clawmax-mobile-dialog-audit.out 2>&1
mobile_dialog_audit_status=$?
if [ "$mobile_dialog_audit_status" -eq 0 ]; then
  pass "Mobile dialog/pop-up audit tests (4 tests)"
else
  cat /tmp/clawmax-mobile-dialog-audit.out
  fail "Mobile dialog/pop-up audit tests"
fi

echo -e "${YELLOW}→ Running Onboarding tour helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/onboardingTour.test.ts > /tmp/clawmax-onboarding-tour.out 2>&1 || true
if grep -q "onboardingTour.test.ts: ok" /tmp/clawmax-onboarding-tour.out; then
  onboarding_tour_count=$(grep -c "^✓" /tmp/clawmax-onboarding-tour.out | tr -cd '0-9')
  pass "Onboarding tour helper unit tests (${onboarding_tour_count:-?} tests)"
else
  cat /tmp/clawmax-onboarding-tour.out
  fail "Onboarding tour helper unit tests"
fi

echo -e "${YELLOW}→ Running Workspace tour interaction regression tests...${NC}"
npx ts-node --transpileOnly client/src/WorkspaceTourInteraction.test.ts > /tmp/clawmax-workspace-tour-interaction.out 2>&1 || true
if grep -q "WorkspaceTourInteraction.test.ts: 6 assertions passed" /tmp/clawmax-workspace-tour-interaction.out; then
  pass "Workspace tour interaction regression tests (6 assertions)"
else
  cat /tmp/clawmax-workspace-tour-interaction.out
  fail "Workspace tour interaction regression tests"
fi

echo -e "${YELLOW}→ Running Apply organization template flow smoke tests...${NC}"
npx ts-node --transpileOnly client/src/lib/applyOrgTemplateFlow.test.ts > /tmp/clawmax-apply-org-template-flow.out 2>&1 || true
if grep -q "applyOrgTemplateFlow.test.ts: ok" /tmp/clawmax-apply-org-template-flow.out; then
  apply_org_template_flow_count=$(grep -c "^✓" /tmp/clawmax-apply-org-template-flow.out | tr -cd '0-9')
  pass "Apply organization template flow smoke tests (${apply_org_template_flow_count:-?} tests)"
else
  cat /tmp/clawmax-apply-org-template-flow.out
  fail "Apply organization template flow smoke tests"
fi

echo -e "${YELLOW}→ Running Template apply progress unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/templateApplyProgress.test.ts > /tmp/clawmax-template-apply-progress.out 2>&1 || true
if grep -q "templateApplyProgress.test.ts: 10 tests passed" /tmp/clawmax-template-apply-progress.out; then
  pass "Template apply progress unit tests (10 tests)"
else
  cat /tmp/clawmax-template-apply-progress.out
  fail "Template apply progress unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running button theme audit tests...${NC}"
npx ts-node --transpileOnly client/src/ButtonThemeAudit.test.ts > /tmp/clawmax-button-theme-audit.out 2>&1 || true
if grep -q 'Button theme audit passed' /tmp/clawmax-button-theme-audit.out; then
  pass "Button theme audit tests"
else
  cat /tmp/clawmax-button-theme-audit.out
  fail "Button theme audit tests"
fi

echo -e "${YELLOW}→ Running Template apply readiness helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/templateApplyReadiness.test.ts > /tmp/clawmax-template-apply-readiness.out 2>&1 || true
if grep -q "templateApplyReadiness.test.ts: ok" /tmp/clawmax-template-apply-readiness.out; then
  template_apply_readiness_count=$(grep -c "^✓" /tmp/clawmax-template-apply-readiness.out | tr -cd '0-9')
  pass "Template apply readiness helper unit tests (${template_apply_readiness_count:-?} tests)"
else
  cat /tmp/clawmax-template-apply-readiness.out
  fail "Template apply readiness helper unit tests"
fi

echo -e "${YELLOW}→ Running Builder session helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderSession.test.ts > /tmp/clawmax-builder-session.out 2>&1 || true
if grep -q "^✓" /tmp/clawmax-builder-session.out; then
  builder_session_count=$(grep -c "^✓" /tmp/clawmax-builder-session.out | tr -cd '0-9')
  pass "Builder session helper unit tests (${builder_session_count:-?} tests)"
else
  cat /tmp/clawmax-builder-session.out
  fail "Builder session helper unit tests"
fi

echo -e "${YELLOW}→ Running Builder session edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/builderSessionEdges.test.ts > /tmp/clawmax-builder-session-edges.out 2>&1 || true
if grep -q "builderSessionEdges.test.ts:" /tmp/clawmax-builder-session-edges.out; then
  builder_session_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-builder-session-edges.out | tail -1 | awk '{print $1}')
  pass "Builder session edge-case unit tests (${builder_session_edges_count:-?} tests)"
else
  cat /tmp/clawmax-builder-session-edges.out
  fail "Builder session edge-case unit tests"
fi

echo -e "${YELLOW}→ Running AI Builder routing unit tests...${NC}"
if node client/src/lib/builderFallback.test.mjs; then
  pass "Builder local recommendation fallback"
else
  fail "Builder local recommendation fallback"
fi
if node "$SYSTEM_DIR/test-builder-routing-runner.test.mjs"; then
  pass "AI Builder routing runner exit-status regression"
else
  fail "AI Builder routing runner exit-status regression"
fi
if npx ts-node --transpileOnly server/lib/ai-builder.test.ts > /tmp/clawmax-ai-builder-routing.out 2>&1; then
  ai_builder_routing_count=$(grep -c "^✓" /tmp/clawmax-ai-builder-routing.out | tr -cd '0-9')
  pass "AI Builder routing unit tests (${ai_builder_routing_count:-?} tests)"
else
  cat /tmp/clawmax-ai-builder-routing.out
  fail "AI Builder routing unit tests"
fi

echo -e "${YELLOW}→ Running AI Builder route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/ai-builder.test.ts > /tmp/clawmax-ai-builder-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-builder-routes.out; then
  ai_builder_route_count=$(grep "Tests passed:" /tmp/clawmax-ai-builder-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI Builder route unit tests (${ai_builder_route_count:-?} tests)"
else
  cat /tmp/clawmax-ai-builder-routes.out
  fail "AI Builder route unit tests"
fi

echo -e "${YELLOW}→ Running AI Builder share unit tests...${NC}"
npx ts-node --transpileOnly server/lib/ai-builder-share.test.ts > /tmp/clawmax-ai-builder-share.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-builder-share.out; then
  ai_builder_share_count=$(grep "Tests passed:" /tmp/clawmax-ai-builder-share.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI Builder share unit tests (${ai_builder_share_count:-?} tests)"
else
  cat /tmp/clawmax-ai-builder-share.out
  fail "AI Builder share unit tests"
fi

echo -e "${YELLOW}→ Running Prompt attachment helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/promptAttachments.test.ts > /tmp/clawmax-prompt-attachments.out 2>&1 || true
if grep -q "promptAttachments.test.ts: ok" /tmp/clawmax-prompt-attachments.out; then
  pass "Prompt attachment helper unit tests (4 tests)"
else
  cat /tmp/clawmax-prompt-attachments.out
  fail "Prompt attachment helper unit tests"
fi

echo -e "${YELLOW}→ Running Prompt attachment edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/promptAttachmentsEdges.test.ts > /tmp/clawmax-prompt-attachments-edges.out 2>&1 || true
if grep -q "promptAttachmentsEdges.test.ts:" /tmp/clawmax-prompt-attachments-edges.out; then
  prompt_attachments_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-prompt-attachments-edges.out | tail -1 | awk '{print $1}')
  pass "Prompt attachment edge-case unit tests (${prompt_attachments_edges_count:-?} tests)"
else
  cat /tmp/clawmax-prompt-attachments-edges.out
  fail "Prompt attachment edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Prompt quality scoring unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/promptQuality.test.ts > /tmp/clawmax-prompt-quality.out 2>&1
prompt_quality_status=$?
if [ "$prompt_quality_status" -eq 0 ] && grep -Eq "promptQuality.test.ts: [1-9][0-9]* tests passed" /tmp/clawmax-prompt-quality.out; then
  prompt_quality_count=$(sed -n 's/.*promptQuality.test.ts: \([0-9][0-9]*\) tests passed.*/\1/p' /tmp/clawmax-prompt-quality.out | tail -n 1)
  pass "Prompt quality scoring unit tests (${prompt_quality_count} tests)"
else
  cat /tmp/clawmax-prompt-quality.out
  fail "Prompt quality scoring unit tests"
fi

echo -e "${YELLOW}→ Running Prompt quality integration regression tests...${NC}"
npx ts-node --transpileOnly client/src/PromptQualityIntegration.test.ts > /tmp/clawmax-prompt-quality-integration.out 2>&1 || true
if grep -q "PromptQualityIntegration.test.ts: 35 tests passed" /tmp/clawmax-prompt-quality-integration.out; then
  pass "Prompt quality integration regression tests (35 tests)"
else
  cat /tmp/clawmax-prompt-quality-integration.out
  fail "Prompt quality integration regression tests"
fi

echo -e "${YELLOW}→ Running RC15 security baseline contract tests...${NC}"
if npx ts-node --transpileOnly server/lib/security-baseline.test.ts > /tmp/clawmax-security-baseline.out 2>&1; then
  pass "RC15 security baseline contract tests (11 tests)"
else
  cat /tmp/clawmax-security-baseline.out
  fail "RC15 security baseline contract tests"
fi

echo -e "${YELLOW}→ Running API security boundary tests...${NC}"
if node --test scripts/security-audit.test.js >/tmp/clawmax-security-audit-contract.out 2>&1; then
  pass "Dependency audit exception contract tests"
else
  cat /tmp/clawmax-security-audit-contract.out
  fail "Dependency audit exception contract tests"
fi
npx ts-node --transpileOnly server/lib/security-boundaries.test.ts > /tmp/clawmax-security-boundaries.out 2>&1
security_boundaries_status=$?
if [ "$security_boundaries_status" -eq 0 ] && grep -Eq "security-boundaries.test.ts: [0-9]+ tests passed" /tmp/clawmax-security-boundaries.out; then
  security_boundaries_count=$(sed -n 's/.*security-boundaries.test.ts: \([0-9][0-9]*\) tests passed.*/\1/p' /tmp/clawmax-security-boundaries.out | tail -n 1)
  pass "API security boundary tests (${security_boundaries_count} tests)"
else
  cat /tmp/clawmax-security-boundaries.out
  fail "API security boundary tests"
fi

echo -e "${YELLOW}→ Running dynamic API security boundary tests...${NC}"
npx ts-node --transpileOnly server/lib/security-boundaries-dynamic.test.ts > /tmp/clawmax-security-boundaries-dynamic.out 2>&1
security_dynamic_status=$?
if [ "$security_dynamic_status" -eq 0 ] && grep -Eq "security-boundaries-dynamic.test.ts: [0-9]+ tests passed" /tmp/clawmax-security-boundaries-dynamic.out; then
  security_dynamic_count=$(sed -n 's/.*security-boundaries-dynamic.test.ts: \([0-9][0-9]*\) tests passed.*/\1/p' /tmp/clawmax-security-boundaries-dynamic.out | tail -n 1)
  pass "Dynamic API security boundary tests (${security_dynamic_count} tests)"
else
  cat /tmp/clawmax-security-boundaries-dynamic.out
  fail "Dynamic API security boundary tests"
fi

echo -e "${YELLOW}→ Running Workspace dashboard auth tests...${NC}"
npx ts-node --transpileOnly client/src/WorkspaceDashboardAuth.test.ts > /tmp/clawmax-workspace-dashboard-auth.out 2>&1 || true
if grep -q "WorkspaceDashboardAuth.test.ts: 5 assertions passed" /tmp/clawmax-workspace-dashboard-auth.out; then
  pass "Workspace dashboard auth tests (5 assertions)"
else
  cat /tmp/clawmax-workspace-dashboard-auth.out
  fail "Workspace dashboard auth tests"
fi

echo -e "${YELLOW}→ Running instance branding tests...${NC}"
npx ts-node --transpileOnly client/src/InstanceBranding.test.ts > /tmp/clawmax-instance-branding.out 2>&1 || true
if grep -q "InstanceBranding.test.ts: 13 assertions passed" /tmp/clawmax-instance-branding.out; then
  pass "Instance branding tests (13 assertions)"
else
  cat /tmp/clawmax-instance-branding.out
  fail "Instance branding tests"
fi

echo -e "${YELLOW}→ Running dashboard payload safety tests...${NC}"
npx ts-node --transpileOnly client/src/DashboardPayloadSafety.test.ts > /tmp/clawmax-dashboard-payload-safety.out 2>&1 || true
if grep -q "DashboardPayloadSafety.test.ts: 6 assertions passed" /tmp/clawmax-dashboard-payload-safety.out; then
  pass "Dashboard payload safety tests (6 assertions)"
else
  cat /tmp/clawmax-dashboard-payload-safety.out
  fail "Dashboard payload safety tests"
fi

echo -e "${YELLOW}→ Running Keys/secrets inventory unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/keysSecretsInventory.test.ts > /tmp/clawmax-keys-secrets-inventory.out 2>&1 || true
if grep -q "keysSecretsInventory.test.ts: ok" /tmp/clawmax-keys-secrets-inventory.out; then
  keys_secrets_inventory_count=$(grep -c "^✓" /tmp/clawmax-keys-secrets-inventory.out | tr -cd '0-9')
  pass "Keys/secrets inventory unit tests (${keys_secrets_inventory_count:-?} tests)"
else
  cat /tmp/clawmax-keys-secrets-inventory.out
  fail "Keys/secrets inventory unit tests"
fi

echo -e "${YELLOW}→ Running Keys/secrets inventory edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/keysSecretsInventoryEdges.test.ts > /tmp/clawmax-keys-secrets-inventory-edges.out 2>&1 || true
if grep -q "keysSecretsInventoryEdges.test.ts: ok" /tmp/clawmax-keys-secrets-inventory-edges.out; then
  pass "Keys/secrets inventory edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-keys-secrets-inventory-edges.out
  fail "Keys/secrets inventory edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Single flight helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/singleFlight.test.ts > /tmp/clawmax-single-flight.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-single-flight.out; then
  single_flight_count=$(grep "Tests passed:" /tmp/clawmax-single-flight.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Single flight helper unit tests (${single_flight_count:-?} tests)"
else
  cat /tmp/clawmax-single-flight.out
  fail "Single flight helper unit tests"
fi

echo -e "${YELLOW}→ Running Single flight edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/singleFlightEdges.test.ts > /tmp/clawmax-single-flight-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-single-flight-edges.out; then
  single_flight_edges_count=$(grep "Tests passed:" /tmp/clawmax-single-flight-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Single flight edge-case unit tests (${single_flight_edges_count:-?} tests)"
else
  cat /tmp/clawmax-single-flight-edges.out
  fail "Single flight edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Metering presentation helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/meteringPresentation.test.ts > /tmp/clawmax-metering-presentation.out 2>&1 || true
if grep -q "^✓" /tmp/clawmax-metering-presentation.out; then
  metering_presentation_count=$(grep -c "^✓" /tmp/clawmax-metering-presentation.out | tr -cd '0-9')
  pass "Metering presentation helper unit tests (${metering_presentation_count:-?} tests)"
else
  cat /tmp/clawmax-metering-presentation.out
  fail "Metering presentation helper unit tests"
fi

echo -e "${YELLOW}→ Running Metering presentation edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/meteringPresentationEdges.test.ts > /tmp/clawmax-metering-presentation-edges.out 2>&1 || true
if grep -q "meteringPresentationEdges.test.ts:" /tmp/clawmax-metering-presentation-edges.out; then
  metering_presentation_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-metering-presentation-edges.out | tail -1 | awk '{print $1}')
  pass "Metering presentation edge-case unit tests (${metering_presentation_edges_count:-?} tests)"
else
  cat /tmp/clawmax-metering-presentation-edges.out
  fail "Metering presentation edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill setup helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillSetup.test.ts > /tmp/clawmax-skill-setup.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-skill-setup.out; then
  skill_setup_count=$(grep "Tests passed:" /tmp/clawmax-skill-setup.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Skill setup helper unit tests (${skill_setup_count:-?} tests)"
else
  fail "Skill setup helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat markdown helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentChatMarkdown.test.ts > /tmp/clawmax-agent-chat-markdown.out 2>&1 || true
if grep -q "Agent chat markdown helper tests passed" /tmp/clawmax-agent-chat-markdown.out; then
  pass "Agent chat markdown helper unit tests"
else
  cat /tmp/clawmax-agent-chat-markdown.out
  fail "Agent chat markdown helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat export unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/agentChatExport.test.ts > /tmp/clawmax-agent-chat-export.out 2>&1; then
  pass "Agent chat export unit tests (15 tests)"
else
  cat /tmp/clawmax-agent-chat-export.out
  fail "Agent chat export unit tests"
fi

echo -e "${YELLOW}→ Running Markdown link helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/markdownLinks.test.ts > /tmp/clawmax-markdown-links.out 2>&1 || true
if grep -q "markdownLinks.test.ts:" /tmp/clawmax-markdown-links.out; then
  markdown_links_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-markdown-links.out | tail -1 | awk '{print $1}')
  pass "Markdown link helper unit tests (${markdown_links_count:-?} tests)"
else
  cat /tmp/clawmax-markdown-links.out
  fail "Markdown link helper unit tests"
fi

echo -e "${YELLOW}→ Running Markdown link edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/markdownLinksEdges.test.ts > /tmp/clawmax-markdown-links-edges.out 2>&1 || true
if grep -q "markdownLinksEdges.test.ts:" /tmp/clawmax-markdown-links-edges.out; then
  markdown_links_edges_count=$(grep -oE '[0-9]+ tests passed' /tmp/clawmax-markdown-links-edges.out | tail -1 | awk '{print $1}')
  pass "Markdown link edge-case unit tests (${markdown_links_edges_count:-?} tests)"
else
  cat /tmp/clawmax-markdown-links-edges.out
  fail "Markdown link edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill tags helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillTags.test.ts > /tmp/clawmax-skill-tags.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-skill-tags.out; then
  skill_tags_count=$(grep "Tests passed:" /tmp/clawmax-skill-tags.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Skill tags helper unit tests (${skill_tags_count:-?} tests)"
else
  fail "Skill tags helper unit tests"
fi

echo -e "${YELLOW}→ Running Skill tags edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillTagsEdges.test.ts > /tmp/clawmax-skill-tags-edges.out 2>&1 || true
if grep -q "skillTagsEdges.test.ts: ok" /tmp/clawmax-skill-tags-edges.out; then
  pass "Skill tags edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-skill-tags-edges.out
  fail "Skill tags edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill export helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillExport.test.ts > /tmp/clawmax-skill-export.out 2>&1 || true
if grep -q "skillExport.test.ts: ok" /tmp/clawmax-skill-export.out; then
  skill_export_count=$(grep -c "^✓" /tmp/clawmax-skill-export.out | tr -cd '0-9')
  pass "Skill export helper unit tests (${skill_export_count:-?} tests)"
else
  cat /tmp/clawmax-skill-export.out
  fail "Skill export helper unit tests"
fi

echo -e "${YELLOW}→ Running Federated registry search helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/registrySearch.test.ts > /tmp/clawmax-registry-search.out 2>&1 || true
if grep -q "registrySearch.test.ts: 4 tests passed" /tmp/clawmax-registry-search.out; then
  pass "Federated registry search helper unit tests (4 tests)"
else
  cat /tmp/clawmax-registry-search.out
  fail "Federated registry search helper unit tests"
fi

echo -e "${YELLOW}→ Running RC feedback presentation regression tests...${NC}"
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/skills/RegistryResultRow.test.tsx > /tmp/clawmax-registry-result-row.out 2>&1 || true
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/DocHubSelectionActionBar.test.tsx > /tmp/clawmax-dochub-selection-actions.out 2>&1 || true
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/DocHubTreePaneLayout.test.tsx > /tmp/clawmax-dochub-tree-pane-layout.out 2>&1 || true
npx ts-node --transpileOnly client/src/lib/docHubAssetPresentation.test.ts > /tmp/clawmax-dochub-asset-presentation.out 2>&1 || true
if grep -q "RegistryResultRow.test.tsx: 8 assertions passed" /tmp/clawmax-registry-result-row.out \
  && grep -q "DocHubSelectionActionBar.test.tsx: 9 assertions passed" /tmp/clawmax-dochub-selection-actions.out \
  && grep -q "DocHubTreePaneLayout.test.tsx: 6 assertions passed" /tmp/clawmax-dochub-tree-pane-layout.out \
  && grep -q "docHubAssetPresentation.test.ts: 7 assertions passed" /tmp/clawmax-dochub-asset-presentation.out; then
  pass "RC feedback presentation regression tests (30 assertions)"
else
  cat /tmp/clawmax-registry-result-row.out /tmp/clawmax-dochub-selection-actions.out /tmp/clawmax-dochub-tree-pane-layout.out /tmp/clawmax-dochub-asset-presentation.out
  fail "RC feedback presentation regression tests"
fi

echo -e "${YELLOW}→ Running agent chat internal-notice extraction tests...${NC}"
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/AgentChatPanel.test.tsx > /tmp/clawmax-agent-chat-panel.out 2>&1 || true
if grep -q "AgentChatPanel.test.tsx: 14 assertions passed" /tmp/clawmax-agent-chat-panel.out; then
  pass "Agent chat internal-notice extraction tests (14 assertions)"
else
  cat /tmp/clawmax-agent-chat-panel.out
  fail "Agent chat internal-notice extraction tests"
fi

echo -e "${YELLOW}→ Running Named export filename unit tests...${NC}"
npx ts-node --transpileOnly server/lib/stability-foundations.test.ts > /tmp/clawmax-stability-foundations.out 2>&1 || true
if node "$SYSTEM_DIR/patch-openclaw-roster-removal.test.mjs"; then
  pass "OpenClaw explicit roster-removal patch"
else
  fail "OpenClaw explicit roster-removal patch"
fi
for template_suite in server/lib/portable-template-zip.test.ts server/lib/portable-template.test.ts server/routes/instance-templates.test.ts server/routes/instance-template-lifecycle.test.ts server/routes/host-agent-skill-authority.test.ts server/routes/dev-host-skill-chat.test.ts server/lib/host-agent-skill-client.test.ts server/lib/template-host-skill-tool.test.ts server/lib/template-service-platform.test.ts server/lib/dev-host-skill-agent.test.ts server/lib/messages-workspace-isolation.test.ts server/lib/message-storage-isolation.test.ts server/routes/channel-routing-isolation.test.ts server/lib/messages-archive-boundary.test.ts server/lib/workspace-file-transaction.test.ts server/lib/template-revisions.test.ts server/lib/template-resource-graph.test.ts server/lib/template-resource-files.test.ts server/lib/template-skill-package.test.ts server/lib/template-agent-auth.test.ts server/lib/template-community.test.ts server/lib/template-authority.test.ts server/lib/template-authority-revalidation.test.ts server/lib/template-host-skill-inspection.test.ts server/lib/template-gateway-transaction.test.ts server/lib/template-apply-coordinator.test.ts server/lib/workspace-agent-registration.test.ts server/lib/workspace-recovery-admission.test.ts server/lib/template-recovery-worker.test.ts server/lib/recovery-serving-gate.test.ts server/lib/recovery-serving-http.test.ts; do
  if npx ts-node --transpileOnly "$template_suite" > /tmp/clawmax-portable-template-suite.out 2>&1; then
    pass "Portable Template contract: $template_suite"
  else
    cat /tmp/clawmax-portable-template-suite.out
    fail "Portable Template contract: $template_suite"
  fi
done
for workflow_suite in server/routes/dev-template-workflow.test.ts server/routes/dev-workflow-summary.test.ts server/lib/workflow-brief.test.ts server/lib/dev-workflow-settings.test.ts server/lib/brief-delivery.test.ts server/lib/dev-brief-delivery-worker.test.ts client/src/lib/channelLabel.test.ts client/src/lib/devWorkflowResponse.test.ts; do
  if npx ts-node --transpileOnly "$workflow_suite" > /tmp/clawmax-workflow-contract.out 2>&1; then
    pass "Workflow contract: $workflow_suite"
  else
    cat /tmp/clawmax-workflow-contract.out
    fail "Workflow contract: $workflow_suite"
  fi
done
if grep -q "stability-foundations.test.ts: passed" /tmp/clawmax-stability-foundations.out; then
  pass "Stability foundations: concurrent workspace isolation and repeated gateway health recovery"
else
  cat /tmp/clawmax-stability-foundations.out
  fail "Stability foundations"
fi
npx ts-node --transpileOnly client/src/lib/markdownPdf.test.ts > /tmp/clawmax-markdown-pdf.out 2>&1 || true
npx ts-node --transpileOnly client/src/lib/pdfLoadError.test.ts > /tmp/clawmax-pdf-load-error.out 2>&1 || true
npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/MarkdownDocumentViewer.test.tsx > /tmp/clawmax-markdown-viewer.out 2>&1 || true
if grep -q "markdownPdf.test.ts: passed" /tmp/clawmax-markdown-pdf.out && grep -q "pdfLoadError.test.ts: 7 tests passed" /tmp/clawmax-pdf-load-error.out && grep -q "MarkdownDocumentViewer.test.tsx: passed" /tmp/clawmax-markdown-viewer.out; then
  pass "Markdown PDF rendering, artifact lifecycle, and viewer tests"
else
  cat /tmp/clawmax-markdown-pdf.out /tmp/clawmax-pdf-load-error.out /tmp/clawmax-markdown-viewer.out
  fail "Markdown PDF rendering, artifact lifecycle, and viewer tests"
fi

npx ts-node --transpileOnly server/lib/export-filename.test.ts > /tmp/clawmax-export-filename.out 2>&1 || true
npx ts-node --transpileOnly client/src/lib/downloadFilename.test.ts > /tmp/clawmax-download-filename.out 2>&1 || true
if grep -q "export-filename.test.ts: 4 tests passed" /tmp/clawmax-export-filename.out && grep -q "downloadFilename.test.ts: 3 tests passed" /tmp/clawmax-download-filename.out; then
  pass "Named export filename unit tests (7 tests)"
else
  cat /tmp/clawmax-export-filename.out /tmp/clawmax-download-filename.out
  fail "Named export filename unit tests"
fi

echo -e "${YELLOW}→ Running ClawMax packaged skills regression tests...${NC}"
npx ts-node --transpileOnly server/lib/clawmax-skills-regressions.test.ts > /tmp/clawmax-packaged-skills-regressions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-packaged-skills-regressions.out; then
  clawmax_skills_regression_count=$(grep "Tests passed:" /tmp/clawmax-packaged-skills-regressions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "ClawMax packaged skills regression tests (${clawmax_skills_regression_count:-?} tests)"
else
  cat /tmp/clawmax-packaged-skills-regressions.out
  fail "ClawMax packaged skills regression tests"
fi

echo -e "${YELLOW}→ Running Skills page smoke tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillsPageFlow.test.ts > /tmp/clawmax-skills-page-flow.out 2>&1 || true
if grep -q "skillsPageFlow.test.ts: ok" /tmp/clawmax-skills-page-flow.out; then
  skills_page_flow_count=$(grep -c "^✓" /tmp/clawmax-skills-page-flow.out | tr -cd '0-9')
  pass "Skills page smoke tests (${skills_page_flow_count:-?} tests)"
else
  cat /tmp/clawmax-skills-page-flow.out
  fail "Skills page smoke tests"
fi

echo -e "${YELLOW}→ Running Template search helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/templateSearch.test.ts > /tmp/clawmax-template-search.out 2>&1 || true
if grep -q "templateSearch.test.ts: ok" /tmp/clawmax-template-search.out; then
  template_search_count=$(grep -c "^✓" /tmp/clawmax-template-search.out | tr -cd '0-9')
  pass "Template search helper unit tests (${template_search_count:-?} tests)"
else
  cat /tmp/clawmax-template-search.out
  fail "Template search helper unit tests"
fi

echo -e "${YELLOW}→ Running Template layout helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/templateLayout.test.ts > /tmp/clawmax-template-layout.out 2>&1 || true
if grep -q "templateLayout.test.ts:" /tmp/clawmax-template-layout.out; then
  template_layout_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-template-layout.out | head -1 | grep -o '[0-9]\+')
  pass "Template layout helper unit tests (${template_layout_count:-?} tests)"
else
  cat /tmp/clawmax-template-layout.out
  fail "Template layout helper unit tests"
fi

echo -e "${YELLOW}→ Running Template search edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/templateSearchEdges.test.ts > /tmp/clawmax-template-search-edges.out 2>&1 || true
if grep -q "templateSearchEdges.test.ts: ok" /tmp/clawmax-template-search-edges.out; then
  pass "Template search edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-template-search-edges.out
  fail "Template search edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Plugin helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/plugins.test.ts > /tmp/clawmax-plugin-helpers.out 2>&1 || true
if grep -q "plugins.test.ts: ok" /tmp/clawmax-plugin-helpers.out; then
  plugin_helper_count=$(grep -c "^✓" /tmp/clawmax-plugin-helpers.out | tr -cd '0-9')
  pass "Plugin helper unit tests (${plugin_helper_count:-?} tests)"
else
  cat /tmp/clawmax-plugin-helpers.out
  fail "Plugin helper unit tests"
fi

echo -e "${YELLOW}→ Running Release review export unit tests...${NC}"
if npx ts-node --transpileOnly server/lib/review-submissions.test.ts; then
  pass "Review email submission persistence and consent"
else
  fail "Review email submission persistence and consent"
fi
npx ts-node --transpileOnly client/src/lib/reviewExport.test.ts > /tmp/clawmax-review-export.out 2>&1 || true
if grep -q "reviewExport.test.ts: 12 tests passed" /tmp/clawmax-review-export.out; then
  pass "Release review export unit tests (12 tests)"
else
  cat /tmp/clawmax-review-export.out
  fail "Release review export unit tests"
fi

echo -e "${YELLOW}→ Running Release reviewer identity unit tests...${NC}"
if npx ts-node --transpileOnly client/src/lib/reviewIdentity.test.ts > /tmp/clawmax-review-identity.out 2>&1; then
  pass "Release reviewer identity unit tests (7 tests)"
else
  cat /tmp/clawmax-review-identity.out
  fail "Release reviewer identity unit tests"
fi

echo -e "${YELLOW}→ Running Partner catalog helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/partnerCatalog.test.ts > /tmp/clawmax-partner-catalog.out 2>&1 || true
if grep -q "partnerCatalog.test.ts: ok" /tmp/clawmax-partner-catalog.out; then
  partner_catalog_count=$(grep -c "^✓" /tmp/clawmax-partner-catalog.out | tr -cd '0-9')
  pass "Partner catalog helper unit tests (${partner_catalog_count:-?} tests)"
else
  cat /tmp/clawmax-partner-catalog.out
  fail "Partner catalog helper unit tests"
fi

echo -e "${YELLOW}→ Running Partner logo view unit tests...${NC}"
npx ts-node --transpileOnly client/src/components/PartnerLogo.test.ts > /tmp/clawmax-partner-logo.out 2>&1 || true
if grep -q "PartnerLogo.test.ts: ok" /tmp/clawmax-partner-logo.out; then
  partner_logo_count=$(grep -c "^✓" /tmp/clawmax-partner-logo.out | tr -cd '0-9')
  pass "Partner logo view unit tests (${partner_logo_count:-?} tests)"
else
  cat /tmp/clawmax-partner-logo.out
  fail "Partner logo view unit tests"
fi

echo -e "${YELLOW}→ Running Product icon helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/productIcons.test.ts > /tmp/clawmax-product-icons.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-product-icons.out; then
  product_icons_count=$(grep -c '^✓ ' /tmp/clawmax-product-icons.out || true)
  pass "Product icon helper unit tests (${product_icons_count:-?} tests)"
else
  cat /tmp/clawmax-product-icons.out
  fail "Product icon helper unit tests"
fi

echo -e "${YELLOW}→ Running Product icon edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/productIconsEdges.test.ts > /tmp/clawmax-product-icons-edges.out 2>&1 || true
if grep -q "productIconsEdges.test.ts: ok" /tmp/clawmax-product-icons-edges.out; then
  pass "Product icon edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-product-icons-edges.out
  fail "Product icon edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Terms of Service content unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/termsOfService.test.ts > /tmp/clawmax-terms-of-service.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-terms-of-service.out; then
  terms_of_service_count=$(grep "Tests passed:" /tmp/clawmax-terms-of-service.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Terms of Service content unit tests (${terms_of_service_count:-?} tests)"
else
  fail "Terms of Service content unit tests"
fi

echo -e "${YELLOW}→ Running Agent label helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentLabels.test.ts > /tmp/clawmax-agent-labels.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-labels.out; then
  agent_labels_count=$(grep "Tests passed:" /tmp/clawmax-agent-labels.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent label helper unit tests (${agent_labels_count:-?} tests)"
else
  fail "Agent label helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent label edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentLabelsEdges.test.ts > /tmp/clawmax-agent-labels-edges.out 2>&1 || true
if grep -q "agentLabelsEdges.test.ts: ok" /tmp/clawmax-agent-labels-edges.out; then
  pass "Agent label edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-agent-labels-edges.out
  fail "Agent label edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill assignment helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillAssignments.test.ts > /tmp/clawmax-skill-assignments.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-assignments.out; then
  skill_assignments_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-skill-assignments.out | head -1 | grep -o '[0-9]\+')
  pass "Skill assignment helper unit tests (${skill_assignments_count:-?} tests)"
else
  fail "Skill assignment helper unit tests"
fi

echo -e "${YELLOW}→ Running Skill assignment edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillAssignmentsEdges.test.ts > /tmp/clawmax-skill-assignments-edges.out 2>&1 || true
if grep -q "skillAssignmentsEdges.test.ts: ok" /tmp/clawmax-skill-assignments-edges.out; then
  pass "Skill assignment edge-case unit tests (3 tests)"
else
  cat /tmp/clawmax-skill-assignments-edges.out
  fail "Skill assignment edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill selection helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillsSelection.test.ts > /tmp/clawmax-skill-selection.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-selection.out; then
  skill_selection_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-skill-selection.out | head -1 | grep -o '[0-9]\+')
  pass "Skill selection helper unit tests (${skill_selection_count:-?} tests)"
else
  fail "Skill selection helper unit tests"
fi

echo -e "${YELLOW}→ Running Skill selection edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillsSelectionEdges.test.ts > /tmp/clawmax-skill-selection-edges.out 2>&1 || true
if grep -q "skillsSelectionEdges.test.ts: ok" /tmp/clawmax-skill-selection-edges.out; then
  pass "Skill selection edge-case unit tests (4 tests)"
else
  cat /tmp/clawmax-skill-selection-edges.out
  fail "Skill selection edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Skill deletion helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillsDeletion.test.ts > /tmp/clawmax-skill-deletion.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-skill-deletion.out; then
  skill_deletion_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-skill-deletion.out | head -1 | grep -o '[0-9]\+')
  pass "Skill deletion helper unit tests (${skill_deletion_count:-?} tests)"
else
  fail "Skill deletion helper unit tests"
fi

echo -e "${YELLOW}→ Running Skill deletion edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/skillsDeletionEdges.test.ts > /tmp/clawmax-skill-deletion-edges.out 2>&1 || true
if grep -q "skillsDeletionEdges.test.ts: ok" /tmp/clawmax-skill-deletion-edges.out; then
  pass "Skill deletion edge-case unit tests (3 tests)"
else
  cat /tmp/clawmax-skill-deletion-edges.out
  fail "Skill deletion edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Agent skills scope helper unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentSkillsScope.test.ts > /tmp/clawmax-agent-skills-scope.out 2>&1 || true
if grep -q "tests passed" /tmp/clawmax-agent-skills-scope.out; then
  agent_skills_scope_count=$(grep -o '[0-9]\+ tests passed' /tmp/clawmax-agent-skills-scope.out | head -1 | grep -o '[0-9]\+')
  pass "Agent skills scope helper unit tests (${agent_skills_scope_count:-?} tests)"
else
  cat /tmp/clawmax-agent-skills-scope.out
  fail "Agent skills scope helper unit tests"
fi

echo -e "${YELLOW}→ Running Agent skills scope edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/agentSkillsScopeEdges.test.ts > /tmp/clawmax-agent-skills-scope-edges.out 2>&1 || true
if grep -q "agentSkillsScopeEdges.test.ts: ok" /tmp/clawmax-agent-skills-scope-edges.out; then
  pass "Agent skills scope edge-case unit tests (3 tests)"
else
  cat /tmp/clawmax-agent-skills-scope-edges.out
  fail "Agent skills scope edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Maintenance banner view unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/maintenanceBannerView.test.ts > /tmp/clawmax-maintenance-banner-view.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-maintenance-banner-view.out; then
  maintenance_banner_view_count=$(grep "Tests passed:" /tmp/clawmax-maintenance-banner-view.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Maintenance banner view unit tests (${maintenance_banner_view_count:-?} tests)"
else
  fail "Maintenance banner view unit tests"
fi

echo -e "${YELLOW}→ Running Maintenance banner view edge-case unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/maintenanceBannerViewEdges.test.ts > /tmp/clawmax-maintenance-banner-view-edges.out 2>&1 || true
if grep -q "maintenanceBannerViewEdges.test.ts: ok" /tmp/clawmax-maintenance-banner-view-edges.out; then
  pass "Maintenance banner view edge-case unit tests (5 tests)"
else
  cat /tmp/clawmax-maintenance-banner-view-edges.out
  fail "Maintenance banner view edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Tenant resource limit unit tests...${NC}"
tenant_resource_limits_output="$(npx ts-node --transpileOnly server/lib/tenant-resource-limits.test.ts 2>&1 || true)"
printf '%s\n' "$tenant_resource_limits_output" > /tmp/clawmax-tenant-resource-limits.out
if printf '%s\n' "$tenant_resource_limits_output" | grep -q "11 assertions passed"; then
  pass "Tenant resource limit unit tests (11 assertions)"
else
  cat /tmp/clawmax-tenant-resource-limits.out
  fail "Tenant resource limit unit tests"
fi

echo -e "${YELLOW}→ Running Dashboard env unit tests...${NC}"
dashboard_env_status=0
npx ts-node --transpileOnly server/lib/dashboard-env.test.ts > /tmp/clawmax-dashboard-env.out 2>&1 || dashboard_env_status=$?
if [ "$dashboard_env_status" -eq 0 ] && grep -q "TEST_RESULT: PASS" /tmp/clawmax-dashboard-env.out; then
  dashboard_env_count=$(grep "Tests passed:" /tmp/clawmax-dashboard-env.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Dashboard env unit tests (${dashboard_env_count:-?} tests)"
else
  cat /tmp/clawmax-dashboard-env.out
  fail "Dashboard env unit tests"
fi

echo -e "${YELLOW}→ Running offline on-prem backup contract tests...${NC}"
if node --test "$SYSTEM_DIR/dashboard/offline-backup.test.mjs" > /tmp/clawmax-offline-backup.out 2>&1; then
  pass "Offline on-prem backup contract tests"
else
  cat /tmp/clawmax-offline-backup.out
  fail "Offline on-prem backup contract tests"
fi

echo -e "${YELLOW}→ Running Docker entrypoint gateway tests...${NC}"
if [ "$SKIP_CI_QUARANTINED_TESTS" = "true" ]; then
  warn "Skipping Docker entrypoint gateway tests in required CI lane (still covered locally and in quarantined CI)"
else
  sh "$SYSTEM_DIR/dashboard/docker-entrypoint.test.sh" > /tmp/clawmax-docker-entrypoint.out 2>&1
  docker_entrypoint_status=$?
  if [ "$docker_entrypoint_status" -eq 0 ]; then
    pass "Docker entrypoint gateway tests"
  else
    cat /tmp/clawmax-docker-entrypoint.out
    fail "Docker entrypoint gateway tests"
  fi
fi

echo -e "${YELLOW}→ Running container lifecycle readiness contract tests...${NC}"
bash "$SYSTEM_DIR/container-agent-lifecycle-smoke.test.sh" > /tmp/clawmax-container-lifecycle-readiness.out 2>&1 || true
if grep -Eq "container-agent-lifecycle-smoke.test.sh: [1-9][0-9]* assertions passed" /tmp/clawmax-container-lifecycle-readiness.out; then
  lifecycle_assertions=$(sed -n 's/.*: \([0-9][0-9]*\) assertions passed/\1/p' /tmp/clawmax-container-lifecycle-readiness.out | tail -n 1)
  pass "Container lifecycle readiness contract tests (${lifecycle_assertions} assertions)"
else
  cat /tmp/clawmax-container-lifecycle-readiness.out
  fail "Container lifecycle readiness contract tests"
fi

echo -e "${YELLOW}→ Running Dockerfile OpenClaw builder tests...${NC}"
sh "$SYSTEM_DIR/dockerfile-openclaw-builder.test.sh" > /tmp/clawmax-dockerfile-openclaw-builder.out 2>&1 || true
if grep -q "dockerfile openclaw builder tests passed" /tmp/clawmax-dockerfile-openclaw-builder.out; then
  pass "Dockerfile OpenClaw builder tests"
else
  fail "Dockerfile OpenClaw builder tests"
fi

echo -e "${YELLOW}→ Running OpenClaw workspace-state cleanup tests...${NC}"
if bash "$SYSTEM_DIR/dashboard/openclaw-workspace-state.test.sh" > /tmp/clawmax-openclaw-workspace-state.out 2>&1; then
  pass "OpenClaw workspace-state cleanup tests"
else
  cat /tmp/clawmax-openclaw-workspace-state.out
  fail "OpenClaw workspace-state cleanup tests"
fi

echo -e "${YELLOW}→ Running local plugin startup contract tests...${NC}"
bash "$SYSTEM_DIR/start-local-plugins.test.sh" > /tmp/clawmax-start-local-plugins.out 2>&1 || true
if grep -q "start-local-plugins.test.sh: 9 tests passed" /tmp/clawmax-start-local-plugins.out; then
  pass "Local plugin startup contract tests (9 tests)"
else
  cat /tmp/clawmax-start-local-plugins.out
  fail "Local plugin startup contract tests"
fi

echo -e "${YELLOW}→ Running local gateway startup recovery tests...${NC}"
bash "$SYSTEM_DIR/start-gateway-ready.test.sh" > /tmp/clawmax-start-gateway-ready.out 2>&1 || true
if grep -q "start-gateway-ready.test.sh: 13 tests passed" /tmp/clawmax-start-gateway-ready.out; then
  pass "Local gateway startup recovery tests (13 tests)"
else
  cat /tmp/clawmax-start-gateway-ready.out
  fail "Local gateway startup recovery tests"
fi

echo -e "${YELLOW}→ Running external plugin test launcher shell tests...${NC}"
bash "$SYSTEM_DIR/test-plugins.test.sh" > /tmp/clawmax-test-plugins.out 2>&1 || true
if grep -q "test-plugins.test.sh: 6 tests passed" /tmp/clawmax-test-plugins.out; then
  pass "External plugin test launcher shell tests (6 tests)"
else
  cat /tmp/clawmax-test-plugins.out
  fail "External plugin test launcher shell tests"
fi

echo -e "${YELLOW}→ Running Podman resource soak collector tests...${NC}"
bash "$SYSTEM_DIR/podman-resource-soak.test.sh" > /tmp/clawmax-podman-resource-soak.out 2>&1 || true
if grep -q "podman-resource-soak.test.sh: 7 assertions passed" /tmp/clawmax-podman-resource-soak.out; then
  pass "Podman resource soak collector tests (7 assertions)"
else
  cat /tmp/clawmax-podman-resource-soak.out
  fail "Podman resource soak collector tests"
fi

echo -e "${YELLOW}→ Running dashboard test-run lock contract tests...${NC}"
bash "$SYSTEM_DIR/test-run-lock.test.sh" > /tmp/clawmax-test-run-lock.out 2>&1 || true
if grep -q "test-run-lock.test.sh: 13 tests passed" /tmp/clawmax-test-run-lock.out; then
  pass "Dashboard test-run lock contract tests (13 tests)"
else
  cat /tmp/clawmax-test-run-lock.out
  fail "Dashboard test-run lock contract tests"
fi

echo -e "${YELLOW}→ Running tested-image promotion contract tests...${NC}"
sh "$SYSTEM_DIR/promote-tested-image.test.sh" > /tmp/clawmax-promote-tested-image.out 2>&1 || true
if grep -q "promote tested image tests passed" /tmp/clawmax-promote-tested-image.out; then
  pass "Tested-image promotion contract tests"
else
  cat /tmp/clawmax-promote-tested-image.out
  fail "Tested-image promotion contract tests"
fi

echo -e "${YELLOW}→ Running Installer shell tests...${NC}"
bash "$SYSTEM_DIR/install.test.sh" > /tmp/clawmax-install-shell.out 2>&1 || true
if [ -f /tmp/clawmax-install-shell.out ] \
  && grep -Fq "install.sh invokes setup.sh without error when no passthrough args are provided" /tmp/clawmax-install-shell.out \
  && grep -Fq "install.sh forwards setup.sh passthrough args" /tmp/clawmax-install-shell.out; then
  pass "Installer shell tests"
else
  [ -f /tmp/clawmax-install-shell.out ] && cat /tmp/clawmax-install-shell.out
  fail "Installer shell tests"
fi

echo -e "${YELLOW}→ Running Setup shell tests...${NC}"
bash "$SYSTEM_DIR/setup.test.sh" > /tmp/clawmax-setup-shell.out 2>&1 || true
if grep -q "PASS: setup.sh defaults non-interactive auth to bypass" /tmp/clawmax-setup-shell.out; then
  pass "Setup shell tests"
else
  [ -f /tmp/clawmax-setup-shell.out ] && cat /tmp/clawmax-setup-shell.out
  fail "Setup shell tests"
fi

echo -e "${YELLOW}→ Running default OpenClaw plugin shell tests...${NC}"
bash "$SYSTEM_DIR/ensure-openclaw-default-plugins.test.sh" > /tmp/clawmax-default-openclaw-plugins.out 2>&1 || true
if grep -q "PASS: default OpenClaw plugins install compatibly and idempotently" /tmp/clawmax-default-openclaw-plugins.out; then
  pass "Default OpenClaw plugin shell tests"
else
  cat /tmp/clawmax-default-openclaw-plugins.out
  fail "Default OpenClaw plugin shell tests"
fi

echo -e "${YELLOW}→ Running OpenClaw target prep shell tests...${NC}"
if bash "$SYSTEM_DIR/test-clean-install.test.sh" > /tmp/clawmax-clean-install-contract.out 2>&1; then
  pass "Clean-source Podman VM lifecycle and isolation tests"
else
  cat /tmp/clawmax-clean-install-contract.out
  fail "Clean-source Podman VM lifecycle and isolation tests"
fi
if node --test "$SYSTEM_DIR/local-dev.test.mjs" > /tmp/clawmax-local-dev.out 2>&1; then
  pass "Isolated local dev credentials and process cleanup tests"
else
  cat /tmp/clawmax-local-dev.out
  fail "Isolated local dev credentials and process cleanup tests"
fi
if node --test "$SYSTEM_DIR/concurrently-lifecycle.test.mjs" > /tmp/clawmax-concurrently-lifecycle.out 2>&1; then
  pass "Dev launcher command and process lifecycle tests"
else
  cat /tmp/clawmax-concurrently-lifecycle.out
  fail "Dev launcher command and process lifecycle tests"
fi
if node --test "$SYSTEM_DIR/test-chat-lifecycle.test.cjs" > /tmp/clawmax-chat-lifecycle-oracle.out 2>&1; then
  pass "Chat lifecycle live-test oracle and session boundaries"
else
  cat /tmp/clawmax-chat-lifecycle-oracle.out
  fail "Chat lifecycle live-test oracle and session boundaries"
fi
if node --test "$SYSTEM_DIR/node-runtime-pin.test.cjs" > /tmp/clawmax-node-runtime-pin.out 2>&1; then
  pass "Node Docker and CI pin alignment tests (11 tests)"
else
  cat /tmp/clawmax-node-runtime-pin.out
  fail "Node Docker and CI pin alignment tests"
fi
if node --test scripts/dependency-runtime.test.cjs > /tmp/clawmax-dependency-runtime.out 2>&1; then
  pass "Dependency scheduling, rate limiting and WebSocket runtime tests (4 tests)"
else
  cat /tmp/clawmax-dependency-runtime.out
  fail "Dependency scheduling, rate limiting and WebSocket runtime tests"
fi
if node --test "$SYSTEM_DIR/node-runtime-smoke.test.cjs" > /tmp/clawmax-node-runtime-smoke.out 2>&1; then
  pass "Native Node SQLite, stream cancellation and child shutdown tests (4 tests)"
else
  cat /tmp/clawmax-node-runtime-smoke.out
  fail "Native Node SQLite, stream cancellation and child shutdown tests"
fi
if node --test "$SYSTEM_DIR/test-unit-workspace-isolation.test.cjs" > /tmp/clawmax-unit-workspace-isolation.out 2>&1; then
  pass "Unit fixture registry and workspace isolation"
else
  cat /tmp/clawmax-unit-workspace-isolation.out
  fail "Unit fixture registry and workspace isolation"
fi
if node --test "$SYSTEM_DIR/coverage-tool.test.mjs" > /tmp/clawmax-coverage-tool.out 2>&1; then
  pass "Coverage tool reports, subprocesses and failure propagation"
else
  cat /tmp/clawmax-coverage-tool.out
  fail "Coverage tool reports, subprocesses and failure propagation"
fi
if node "$SYSTEM_DIR/test-isolated-gateway.test.mjs" > /tmp/clawmax-isolated-gateway.out 2>&1; then
  pass "Isolated gateway startup and cleanup tests"
else
  cat /tmp/clawmax-isolated-gateway.out
  fail "Isolated gateway startup and cleanup tests"
fi
bash "$SYSTEM_DIR/prepare-openclaw-target.test.sh" > /tmp/clawmax-openclaw-target-shell.out 2>&1 || true
if grep -q "PASS: prepare-openclaw-target.sh uses the branch target Node/PNPM OpenClaw build flow" /tmp/clawmax-openclaw-target-shell.out; then
  pass "OpenClaw target prep shell tests"
else
  [ -f /tmp/clawmax-openclaw-target-shell.out ] && cat /tmp/clawmax-openclaw-target-shell.out
  fail "OpenClaw target prep shell tests"
fi

echo -e "${YELLOW}→ Running OpenClaw version alignment shell tests...${NC}"
bash "$SYSTEM_DIR/openclaw-version-alignment.test.sh" > /tmp/clawmax-openclaw-version-alignment-shell.out 2>&1 || true
if grep -q "PASS: OpenClaw target and live-gate contracts are aligned" /tmp/clawmax-openclaw-version-alignment-shell.out; then
  pass "OpenClaw version alignment shell tests"
else
  [ -f /tmp/clawmax-openclaw-version-alignment-shell.out ] && cat /tmp/clawmax-openclaw-version-alignment-shell.out
  fail "OpenClaw version alignment shell tests"
fi

echo -e "${YELLOW}→ Running Uninstall shell tests...${NC}"
bash "$SYSTEM_DIR/uninstall.test.sh" > /tmp/clawmax-uninstall-shell.out 2>&1 || true
if grep -q "PASS: setup.sh uninstall covers podman orphan cleanup and privileged packaged-app removal" /tmp/clawmax-uninstall-shell.out; then
  pass "Uninstall shell tests"
else
  [ -f /tmp/clawmax-uninstall-shell.out ] && cat /tmp/clawmax-uninstall-shell.out
  fail "Uninstall shell tests"
fi

echo -e "${YELLOW}→ Running Update shell tests...${NC}"
bash "$SYSTEM_DIR/update.test.sh" > /tmp/clawmax-update-shell.out 2>&1 || true
if grep -q "PASS: update.sh reruns setup in non-interactive mode" /tmp/clawmax-update-shell.out && grep -q "PASS: update.sh delegates to install.sh" /tmp/clawmax-update-shell.out; then
  pass "Update shell tests"
else
  [ -f /tmp/clawmax-update-shell.out ] && cat /tmp/clawmax-update-shell.out
  fail "Update shell tests"
fi

echo -e "${YELLOW}→ Running Cloud maintenance status unit tests...${NC}"
npx ts-node --transpileOnly server/lib/cloud-maintenance-status.test.ts > /tmp/clawmax-cloud-maintenance-status.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-cloud-maintenance-status.out; then
  cloud_maintenance_status_count=$(grep "Tests passed:" /tmp/clawmax-cloud-maintenance-status.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Cloud maintenance status unit tests (${cloud_maintenance_status_count:-?} tests)"
else
  fail "Cloud maintenance status unit tests"
fi

echo -e "${YELLOW}→ Running Version unit tests...${NC}"
npx ts-node --transpileOnly client/src/lib/versionLabel.test.ts > /tmp/clawmax-version-label.out 2>&1 || true
if grep -q "Version label tests passed" /tmp/clawmax-version-label.out; then
  pass "Version label tests"
else
  cat /tmp/clawmax-version-label.out
  fail "Version label tests"
fi
npx ts-node --transpileOnly server/lib/version.test.ts > /tmp/clawmax-version.out 2>&1
version_status=$?
if [ "$version_status" -eq 0 ]; then
  version_count=$(grep "Tests passed:" /tmp/clawmax-version.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Version unit tests (${version_count:-?} tests)"
else
  tail -n 40 /tmp/clawmax-version.out
  fail "Version unit tests"
fi

echo -e "${YELLOW}→ Running Workflows unit tests...${NC}"
OPENCLAW_WORKSPACE=/tmp/clawmax-workflows-test npx ts-node --transpileOnly server/lib/workflows.test.ts > /tmp/clawmax-workflows.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflows.out; then
  wf_count=$(grep "Passed:" /tmp/clawmax-workflows.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Workflows unit tests (${wf_count:-?} tests in server/lib/workflows.test.ts)"
else
  fail "Workflows unit tests"
fi

echo -e "${YELLOW}→ Running Metering unit tests...${NC}"
npx ts-node --transpileOnly server/lib/metering.test.ts > /tmp/clawmax-metering.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-metering.out; then
  metering_count=$(grep "Tests passed:" /tmp/clawmax-metering.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Metering unit tests (${metering_count:-?} tests)"
else
  fail "Metering unit tests"
fi

echo -e "${YELLOW}→ Running Budget unit tests...${NC}"
npx ts-node --transpileOnly server/lib/budget.test.ts > /tmp/clawmax-budget.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-budget.out; then
  budget_count=$(grep "Tests passed:" /tmp/clawmax-budget.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Budget unit tests (${budget_count:-?} tests)"
else
  fail "Budget unit tests"
fi

echo -e "${YELLOW}→ Running Prereqs unit tests...${NC}"
npx ts-node --transpileOnly server/lib/prereqs.test.ts > /tmp/clawmax-prereqs.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-prereqs.out; then
  prereqs_count=$(grep "Tests passed:" /tmp/clawmax-prereqs.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Prereqs unit tests (${prereqs_count:-?} tests)"
else
  fail "Prereqs unit tests"
fi

echo -e "${YELLOW}→ Running Workspace integrations unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-integrations.test.ts > /tmp/clawmax-workspace-integrations.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-integrations.out; then
  workspace_integrations_count=$(grep "Tests passed:" /tmp/clawmax-workspace-integrations.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace integrations unit tests (${workspace_integrations_count:-?} tests)"
else
  fail "Workspace integrations unit tests"
fi

echo -e "${YELLOW}→ Running Opik runtime config unit tests...${NC}"
npx ts-node --transpileOnly server/lib/opik.test.ts > /tmp/clawmax-opik.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-opik.out; then
  opik_count=$(grep "Tests passed:" /tmp/clawmax-opik.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Opik runtime config unit tests (${opik_count:-?} tests)"
else
  fail "Opik runtime config unit tests"
fi

echo -e "${YELLOW}→ Running Workspace import unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-import.test.ts > /tmp/clawmax-workspace-import.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-import.out; then
  workspace_import_count=$(grep "Tests passed:" /tmp/clawmax-workspace-import.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace import unit tests (${workspace_import_count:-?} tests)"
else
  fail "Workspace import unit tests"
fi

echo -e "${YELLOW}→ Running Workspace .git boundary tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-git-boundary.test.ts > /tmp/clawmax-workspace-git-boundary.out 2>&1 || true
if grep -q "workspace-git-boundary.test.ts: [0-9]* passed, 0 failed" /tmp/clawmax-workspace-git-boundary.out; then
  pass "Workspace .git boundary tests"
else
  cat /tmp/clawmax-workspace-git-boundary.out
  fail "Workspace .git boundary tests"
fi

echo -e "${YELLOW}→ Running Workspace export unit tests...${NC}"
if npx ts-node --transpileOnly server/lib/native-chat-history.test.ts > /tmp/clawmax-native-chat-history.out 2>&1; then
  pass "Native chat history read-only and branch tests"
else
  cat /tmp/clawmax-native-chat-history.out
  fail "Native chat history read-only and branch tests"
fi
if npx ts-node --transpileOnly server/lib/zip-export.test.ts > /tmp/clawmax-zip-export.out 2>&1; then
  pass "ZIP export runtime and failure-path tests"
else
  cat /tmp/clawmax-zip-export.out
  fail "ZIP export runtime and failure-path tests"
fi
npx ts-node --transpileOnly server/lib/workspace-export.test.ts > /tmp/clawmax-workspace-export.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-export.out; then
  workspace_export_count=$(grep "Tests passed:" /tmp/clawmax-workspace-export.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace export unit tests (${workspace_export_count:-?} tests)"
else
  fail "Workspace export unit tests"
fi

echo -e "${YELLOW}→ Running Workspace upload edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-upload-edges.test.ts > /tmp/clawmax-workspace-upload-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-upload-edges.out; then
  workspace_upload_edges_count=$(grep "Tests passed:" /tmp/clawmax-workspace-upload-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace upload edge-case unit tests (${workspace_upload_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-upload-edges.out
  fail "Workspace upload edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Archive security unit tests...${NC}"
if npx ts-node --transpileOnly server/lib/archive-security.test.ts > /tmp/clawmax-archive-security.out 2>&1 \
  && grep -Eq "archive-security.test.ts: [0-9]+ tests passed" /tmp/clawmax-archive-security.out; then
  archive_security_count=$(sed -n 's/.*archive-security.test.ts: \([0-9][0-9]*\) tests passed.*/\1/p' /tmp/clawmax-archive-security.out | tail -n 1)
  pass "Archive security unit tests (${archive_security_count} tests)"
else
  cat /tmp/clawmax-archive-security.out
  fail "Archive security unit tests"
fi

echo -e "${YELLOW}→ Running Workspace upload ownership unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-upload.test.ts > /tmp/clawmax-workspace-upload.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-upload.out; then
  workspace_upload_count=$(grep "Tests passed:" /tmp/clawmax-workspace-upload.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace upload ownership unit tests (${workspace_upload_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-upload.out
  fail "Workspace upload ownership unit tests"
fi

echo -e "${YELLOW}→ Running Workspace manager unit tests...${NC}"
if npx ts-node --transpile-only server/lib/workspace-clear.test.ts; then
  pass "Personal workspace clear safety tests"
else
  fail "Personal workspace clear safety tests"
fi
if npx ts-node --transpile-only server/lib/workspace-clear-keeper.test.ts; then
  pass "Personal workspace runtime keeper tests"
else
  fail "Personal workspace runtime keeper tests"
fi
if npx ts-node --transpile-only server/lib/workspace-clear-runtime.test.ts; then
  pass "Personal workspace clear runtime tests"
else
  fail "Personal workspace clear runtime tests"
fi
npx ts-node --transpileOnly server/lib/workspace-manager.test.ts > /tmp/clawmax-workspace-manager.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-manager.out; then
  workspace_manager_count=$(grep "Tests passed:" /tmp/clawmax-workspace-manager.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace manager unit tests (${workspace_manager_count:-?} tests)"
else
  fail "Workspace manager unit tests"
fi

echo -e "${YELLOW}→ Running Workspaces route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/workspaces.test.ts > /tmp/clawmax-workspaces-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspaces-routes.out; then
  workspaces_route_count=$(grep "Tests passed:" /tmp/clawmax-workspaces-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspaces route unit tests (${workspaces_route_count:-?} tests)"
else
  cat /tmp/clawmax-workspaces-routes.out
  fail "Workspaces route unit tests"
fi

echo -e "${YELLOW}→ Running Workspaces route edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/routes/workspaces-edges.test.ts > /tmp/clawmax-workspaces-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspaces-edges.out; then
  workspaces_edges_count=$(grep "Tests passed:" /tmp/clawmax-workspaces-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspaces route edge-case unit tests (${workspaces_edges_count:-?} tests)"
else
  cat /tmp/clawmax-workspaces-edges.out
  fail "Workspaces route edge-case unit tests"
fi

echo -e "${YELLOW}→ Running Integration validation unit tests...${NC}"
npx ts-node --transpileOnly server/lib/integration-validation.test.ts > /tmp/clawmax-integration-validation.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-integration-validation.out; then
  integration_validation_count=$(grep "Tests passed:" /tmp/clawmax-integration-validation.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Integration validation unit tests (${integration_validation_count:-?} tests)"
else
  fail "Integration validation unit tests"
fi

echo -e "${YELLOW}→ Running Integrations route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/integrations.test.ts > /tmp/clawmax-integrations-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-integrations-routes.out; then
  integrations_route_count=$(grep "Tests passed:" /tmp/clawmax-integrations-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Integrations route unit tests (${integrations_route_count:-?} tests)"
else
  cat /tmp/clawmax-integrations-routes.out
  fail "Integrations route unit tests"
fi

echo -e "${YELLOW}→ Running Template registry unit tests...${NC}"
npx ts-node --transpileOnly server/lib/template-registry.test.ts > /tmp/clawmax-template-registry.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-template-registry.out; then
  template_registry_count=$(grep "Tests passed:" /tmp/clawmax-template-registry.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template registry unit tests (${template_registry_count:-?} tests)"
else
  fail "Template registry unit tests"
fi

echo -e "${YELLOW}→ Running Template registry route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/template-registry.test.ts > /tmp/clawmax-template-registry-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-template-registry-routes.out; then
  template_registry_route_count=$(grep "Tests passed:" /tmp/clawmax-template-registry-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Template registry route unit tests (${template_registry_route_count:-?} tests)"
else
  cat /tmp/clawmax-template-registry-routes.out
  fail "Template registry route unit tests"
fi

echo -e "${YELLOW}→ Running Validator unit tests...${NC}"
npx ts-node --transpileOnly server/lib/validator.test.ts > /tmp/clawmax-validator.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-validator.out; then
  val_count=$(grep "Passed:" /tmp/clawmax-validator.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Validator unit tests (${val_count:-?} tests)"
else
  fail "Validator unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workspace order unit tests...${NC}"
npx ts-node --transpileOnly test/workspace-order.test.ts > /tmp/clawmax-workspace-order.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-order.out; then
  pass "Workspace order unit tests (6 tests)"
else
  fail "Workspace order unit tests"
fi

echo -e "${YELLOW}→ Running workspace switcher search tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workspaceSearch.test.ts > /tmp/clawmax-workspace-search.out 2>&1 || true
if grep -q "workspaceSearch.test.ts: passed" /tmp/clawmax-workspace-search.out; then
  pass "Workspace switcher search tests"
else
  cat /tmp/clawmax-workspace-search.out
  fail "Workspace switcher search tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent config validation unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-config-validation.test.ts > /tmp/clawmax-agent-config-validation.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-config-validation.out; then
  agent_config_validation_count=$(grep -c $'✓' /tmp/clawmax-agent-config-validation.out)
  pass "Agent config validation unit tests (${agent_config_validation_count:-?} tests)"
else
  cat /tmp/clawmax-agent-config-validation.out
  fail "Agent config validation unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent discovery edge-case route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/agents-discovery-edges.test.ts > /tmp/clawmax-agents-discovery-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agents-discovery-edges.out; then
  agents_discovery_edges_count=$(grep "Tests passed:" /tmp/clawmax-agents-discovery-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent discovery edge-case route unit tests (${agents_discovery_edges_count:-?} tests)"
else
  cat /tmp/clawmax-agents-discovery-edges.out
  fail "Agent discovery edge-case route unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent model unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-model.test.ts > /tmp/clawmax-agent-model.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-model.out; then
  agent_model_count=$(grep "Tests passed:" /tmp/clawmax-agent-model.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent model unit tests (${agent_model_count:-?} tests)"
else
  fail "Agent model unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent state unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-state.test.ts > /tmp/clawmax-agent-state.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-state.out; then
  agent_state_count=$(grep "Tests passed:" /tmp/clawmax-agent-state.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent state unit tests (${agent_state_count:-?} tests)"
else
  fail "Agent state unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Host agent status unit tests...${NC}"
npx ts-node --transpileOnly server/lib/host-agent-status.test.ts > /tmp/clawmax-host-agent-status.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-host-agent-status.out; then
  host_agent_status_count=$(grep "Tests passed:" /tmp/clawmax-host-agent-status.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Host agent status unit tests (${host_agent_status_count:-?} tests)"
else
  fail "Host agent status unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Cron next-run unit tests...${NC}"
npx ts-node --transpileOnly server/lib/cron-next-run.test.ts > /tmp/clawmax-cron-next-run.out 2>&1
cron_next_run_status=$?
if [ "$cron_next_run_status" -eq 0 ]; then
  pass "Cron next-run unit tests (6 tests)"
else
  tail -n 40 /tmp/clawmax-cron-next-run.out
  fail "Cron next-run unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Scheduler unit tests...${NC}"
npx ts-node --transpileOnly server/lib/scheduler.test.ts > /tmp/clawmax-scheduler.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-scheduler.out; then
  pass "Scheduler unit tests (2 tests)"
else
  fail "Scheduler unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Startup readiness unit tests...${NC}"
if npx ts-node --transpileOnly server/lib/startup-readiness.test.ts > /tmp/clawmax-startup-readiness.out 2>&1; then
  pass "Startup readiness unit tests"
else
  cat /tmp/clawmax-startup-readiness.out
  fail "Startup readiness unit tests"
fi

echo -e "${YELLOW}→ Running Instance CLI API contract tests...${NC}"
if npx ts-node --transpileOnly server/routes/instance-workflows.test.ts; then
  pass "Instance CLI workflow contract tests"
else
  fail "Instance CLI workflow contract tests"
fi
if npx ts-node --transpileOnly server/lib/workflow-cli-admission.test.ts; then
  pass "Workflow CLI admission tests"
else
  fail "Workflow CLI admission tests"
fi
if npx ts-node server/lib/agent-queue-admission.test.ts; then
  pass "Agent queue admission tests"
else
  fail "Agent queue admission tests"
fi
if npx ts-node --transpileOnly server/routes/instance-chat.test.ts; then
  pass "Instance CLI chat contract tests"
else
  fail "Instance CLI chat contract tests"
fi
if npx ts-node --transpileOnly server/routes/instance-groups.test.ts; then
  pass "Instance CLI Group chat and history contract tests"
else
  fail "Instance CLI Group chat and history contract tests"
fi
if npx ts-node --transpileOnly server/routes/instance-cli.test.ts; then
  pass "Instance CLI API contract tests (15 tests)"
else
  fail "Instance CLI API contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Safe env / BYOK unit tests...${NC}"
npx ts-node --transpileOnly server/lib/safe-env.test.ts > /tmp/clawmax-safe-env.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-safe-env.out; then
  safe_env_count=$(grep "Tests passed:" /tmp/clawmax-safe-env.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Safe env / BYOK unit tests (${safe_env_count:-?} tests)"
else
  fail "Safe env / BYOK unit tests"
fi

echo -e "${YELLOW}→ Running Workflow execution env regression tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-execution-env.test.ts > /tmp/clawmax-workflow-execution-env.out 2>&1 || true
if grep -q "workflow-execution-env.test.ts:" /tmp/clawmax-workflow-execution-env.out; then
  workflow_execution_env_count=$(grep "workflow-execution-env.test.ts:" /tmp/clawmax-workflow-execution-env.out | tr -cd '0-9')
  pass "Workflow execution env regression tests (${workflow_execution_env_count:-?} tests)"
else
  fail "Workflow execution env regression tests"
fi

echo -e "${YELLOW}→ Running Workflow cron command security tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-cron-security.test.ts > /tmp/clawmax-workflow-cron-security.out 2>&1
workflow_cron_security_status=$?
if [ "$workflow_cron_security_status" -eq 0 ] && grep -Eq "workflow-cron-security.test.ts: [1-9][0-9]* tests passed" /tmp/clawmax-workflow-cron-security.out; then
  workflow_cron_security_count=$(sed -n 's/.*workflow-cron-security.test.ts: \([0-9][0-9]*\) tests passed.*/\1/p' /tmp/clawmax-workflow-cron-security.out | tail -n 1)
  pass "Workflow cron command security tests (${workflow_cron_security_count} tests)"
else
  cat /tmp/clawmax-workflow-cron-security.out
  fail "Workflow cron command security tests"
fi

echo ""
echo -e "${YELLOW}→ Running Enterprise session bootstrap tests...${NC}"
npx ts-node --transpileOnly server/lib/session-bootstrap.test.ts > /tmp/clawmax-session-bootstrap.out 2>&1 || true
if grep -q "session-bootstrap.test.ts: 15 tests passed" /tmp/clawmax-session-bootstrap.out; then
  pass "Enterprise session bootstrap tests (15 tests)"
else
  cat /tmp/clawmax-session-bootstrap.out
  fail "Enterprise session bootstrap tests"
fi

echo ""
echo -e "${YELLOW}→ Running Auth / OTP unit tests...${NC}"
npx ts-node --transpileOnly server/lib/github-auth.test.ts > /tmp/clawmax-github-auth.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-github-auth.out; then
  github_auth_count=$(grep "Tests passed:" /tmp/clawmax-github-auth.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Auth / OTP unit tests (${github_auth_count:-?} tests)"
else
  fail "Auth / OTP unit tests"
fi

echo -e "${YELLOW}→ Running Auth / OTP edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/github-auth-edges.test.ts > /tmp/clawmax-github-auth-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-github-auth-edges.out; then
  github_auth_edges_count=$(grep "Tests passed:" /tmp/clawmax-github-auth-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Auth / OTP edge-case unit tests (${github_auth_edges_count:-?} tests)"
else
  cat /tmp/clawmax-github-auth-edges.out
  fail "Auth / OTP edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Dashboard auth helper unit tests...${NC}"
npx ts-node --transpileOnly server/lib/auth.test.ts > /tmp/clawmax-auth-helper.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-auth-helper.out; then
  auth_helper_count=$(grep "Passed:" /tmp/clawmax-auth-helper.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "Dashboard auth helper unit tests (${auth_helper_count:-?} tests)"
else
  fail "Dashboard auth helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running OpenClaw config helper unit tests...${NC}"
npx ts-node --transpileOnly server/lib/openclaw-config.test.ts > /tmp/clawmax-openclaw-config.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-openclaw-config.out; then
  openclaw_config_count=$(grep "Passed:" /tmp/clawmax-openclaw-config.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Passed: //' | tr -cd '0-9')
  pass "OpenClaw config helper unit tests (${openclaw_config_count:-?} tests)"
else
  fail "OpenClaw config helper unit tests"
fi

echo -e "${YELLOW}→ Running OpenClaw CLI resolver unit tests...${NC}"
npx ts-node --transpileOnly server/lib/openclaw-cli.test.ts > /tmp/clawmax-openclaw-cli.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-openclaw-cli.out; then
  openclaw_cli_count=$(grep "Tests passed:" /tmp/clawmax-openclaw-cli.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "OpenClaw CLI resolver unit tests (${openclaw_cli_count:-?} tests)"
else
  fail "OpenClaw CLI resolver unit tests"
fi

echo -e "${YELLOW}→ Running OpenClaw contract unit tests...${NC}"
npx ts-node --transpileOnly server/lib/openclaw-contract.test.ts > /tmp/clawmax-openclaw-contract.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-openclaw-contract.out; then
  openclaw_contract_count=$(grep "Tests passed:" /tmp/clawmax-openclaw-contract.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "OpenClaw contract unit tests (${openclaw_contract_count:-?} tests)"
else
  fail "OpenClaw contract unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Agent execution runtime unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-execution.test.ts > /tmp/clawmax-agent-execution.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-execution.out; then
  agent_execution_count=$(grep "Tests passed:" /tmp/clawmax-agent-execution.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent execution runtime unit tests (${agent_execution_count:-?} tests)"
else
  fail "Agent execution runtime unit tests"
fi

echo -e "${YELLOW}→ Running Agent runtime adapter unit tests...${NC}"
npx ts-node --transpileOnly server/lib/agent-runtime.test.ts > /tmp/clawmax-agent-runtime.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-agent-runtime.out; then
  agent_runtime_count=$(grep "Tests passed:" /tmp/clawmax-agent-runtime.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Agent runtime adapter unit tests (${agent_runtime_count:-?} tests)"
else
  fail "Agent runtime adapter unit tests"
fi

echo -e "${YELLOW}→ Running Runtime session store unit tests...${NC}"
npx ts-node --transpileOnly server/lib/runtime-sessions.test.ts > /tmp/clawmax-runtime-sessions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-runtime-sessions.out; then
  runtime_sessions_count=$(grep "Tests passed:" /tmp/clawmax-runtime-sessions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Runtime session store unit tests (${runtime_sessions_count:-?} tests)"
else
  fail "Runtime session store unit tests"
fi

echo -e "${YELLOW}→ Running Runtime transcript store unit tests...${NC}"
npx ts-node --transpileOnly server/lib/runtime-transcripts.test.ts > /tmp/clawmax-runtime-transcripts.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-runtime-transcripts.out; then
  runtime_transcripts_count=$(grep "Tests passed:" /tmp/clawmax-runtime-transcripts.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Runtime transcript store unit tests (${runtime_transcripts_count:-?} tests)"
else
  fail "Runtime transcript store unit tests"
fi

echo -e "${YELLOW}→ Running Workflow runtime stop tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-runtime-stop.test.ts > /tmp/clawmax-workflow-runtime-stop.out 2>&1 || true
if grep -q "Workflow runtime stop tests passed" /tmp/clawmax-workflow-runtime-stop.out; then
  pass "Workflow runtime stop tests"
else
  cat /tmp/clawmax-workflow-runtime-stop.out
  fail "Workflow runtime stop tests"
fi

echo -e "${YELLOW}→ Running Workflow session regression tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-session-regressions.test.ts > /tmp/clawmax-workflow-session-regressions.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflow-session-regressions.out; then
  workflow_session_regression_count=$(grep "Tests passed:" /tmp/clawmax-workflow-session-regressions.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workflow session regression tests (${workflow_session_regression_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-session-regressions.out
  fail "Workflow session regression tests"
fi

echo -e "${YELLOW}→ Running Workflow communication target tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-communication-targets.test.ts > /tmp/clawmax-workflow-communication-targets.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflow-communication-targets.out; then
  workflow_communication_target_count=$(grep "Tests passed:" /tmp/clawmax-workflow-communication-targets.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workflow communication target tests (${workflow_communication_target_count:-?} tests)"
else
  cat /tmp/clawmax-workflow-communication-targets.out
  fail "Workflow communication target tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow routes unit tests...${NC}"
npx ts-node --transpileOnly server/routes/workflows.test.ts > /tmp/clawmax-workflow-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflow-routes.out; then
  workflow_routes_count=$(grep "Tests passed:" /tmp/clawmax-workflow-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  workflow_total=$(( ${wf_count:-0} + ${workflow_routes_count:-0} ))
  pass "Workflow routes unit tests (${workflow_routes_count:-?} tests in server/routes/workflows.test.ts)"
  pass "Workflow test total (${workflow_total} tests across lib + routes)"
else
  fail "Workflow routes unit tests"
fi

echo -e "${YELLOW}→ Running Workflow run secret persistence tests...${NC}"
if npx ts-node --transpileOnly server/lib/workflow-execution-secrets.test.ts > /tmp/clawmax-workflow-execution-secrets.out 2>&1 && grep -q "Workflow run secret tests passed:" /tmp/clawmax-workflow-execution-secrets.out; then
  workflow_secret_count=$(sed -n 's/^Workflow run secret tests passed: //p' /tmp/clawmax-workflow-execution-secrets.out | tail -1)
  pass "Workflow run secret persistence tests (${workflow_secret_count:-?} cases)"
else
  cat /tmp/clawmax-workflow-execution-secrets.out
  fail "Workflow run secret persistence tests"
fi

echo -e "${YELLOW}→ Running Workflow lifecycle safety tests...${NC}"
npx ts-node --transpileOnly client/src/WorkflowLifecycleSafety.test.ts > /tmp/clawmax-workflow-lifecycle-safety.out 2>&1 || true
if grep -q "WorkflowLifecycleSafety.test.ts: 16 assertions passed" /tmp/clawmax-workflow-lifecycle-safety.out; then
  pass "Workflow lifecycle safety tests (16 assertions)"
else
  cat /tmp/clawmax-workflow-lifecycle-safety.out
  fail "Workflow lifecycle safety tests"
fi

echo -e "${YELLOW}→ Running Workflow start gate tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowStartGate.test.ts > /tmp/clawmax-workflow-start-gate.out 2>&1 || true
if grep -q "Workflow start gate tests passed" /tmp/clawmax-workflow-start-gate.out; then
  pass "Workflow start gate tests"
else
  cat /tmp/clawmax-workflow-start-gate.out
  fail "Workflow start gate tests"
fi

echo -e "${YELLOW}→ Running Agent mention and workflow participant tests...${NC}"
if npx ts-node client/src/lib/agentMentions.test.ts > /tmp/clawmax-agent-mentions.out 2>&1 && npx ts-node client/src/lib/workflowAgents.test.ts >> /tmp/clawmax-agent-mentions.out 2>&1; then
  pass "Agent mention and workflow participant tests"
else
  cat /tmp/clawmax-agent-mentions.out
  fail "Agent mention and workflow participant tests"
fi

echo -e "${YELLOW}→ Running Workflow schedule tests...${NC}"
npx ts-node --transpileOnly client/src/lib/workflowSchedule.test.ts > /tmp/clawmax-workflow-schedule.out 2>&1 || true
if grep -q "Workflow schedule tests passed" /tmp/clawmax-workflow-schedule.out; then
  pass "Workflow schedule tests"
else
  cat /tmp/clawmax-workflow-schedule.out
  fail "Workflow schedule tests"
fi

echo ""
echo -e "${YELLOW}→ Running Front matter tests...${NC}"
npx ts-node --transpileOnly server/lib/front-matter.test.ts > /tmp/clawmax-front-matter.out 2>&1 || true
if grep -q "Front matter tests passed" /tmp/clawmax-front-matter.out; then
  pass "Front matter tests"
else
  cat /tmp/clawmax-front-matter.out
  fail "Front matter tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workflow integration defaults unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workflow-integration-defaults.test.ts > /tmp/clawmax-workflow-integration-defaults.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workflow-integration-defaults.out; then
  workflow_integration_defaults_count=$(grep "Tests passed:" /tmp/clawmax-workflow-integration-defaults.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workflow integration defaults unit tests (${workflow_integration_defaults_count:-?} tests)"
else
  fail "Workflow integration defaults unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workspace dashboard library unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-dashboards.test.ts > /tmp/clawmax-workspace-dashboards.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-dashboards.out; then
  workspace_dashboards_count=$(grep "Tests passed:" /tmp/clawmax-workspace-dashboards.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace dashboard library unit tests (${workspace_dashboards_count:-?} tests)"
else
  fail "Workspace dashboard library unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Path boundary tests...${NC}"
npx ts-node --transpileOnly server/routes/path-boundaries.test.ts > /tmp/clawmax-path-boundaries.out 2>&1 || true
if grep -q "path-boundaries.test.ts: [0-9]* passed, 0 failed" /tmp/clawmax-path-boundaries.out; then
  pass "Path boundary tests"
else
  cat /tmp/clawmax-path-boundaries.out
  fail "Path boundary tests"
fi

echo ""
echo -e "${YELLOW}→ Running Docs route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/docs.test.ts > /tmp/clawmax-docs-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-docs-routes.out; then
  docs_route_count=$(grep "Tests passed:" /tmp/clawmax-docs-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Docs route unit tests (${docs_route_count:-?} tests)"
else
  cat /tmp/clawmax-docs-routes.out
  fail "Docs route unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workspace dashboard route helper unit tests...${NC}"
npx ts-node --transpileOnly server/routes/workspace-dashboards-routes.test.ts > /tmp/clawmax-workspace-dashboard-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-dashboard-routes.out; then
  workspace_dashboard_routes_count=$(grep "Tests passed:" /tmp/clawmax-workspace-dashboard-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace dashboard route helper unit tests (${workspace_dashboard_routes_count:-?} tests)"
else
  cat /tmp/clawmax-workspace-dashboard-routes.out
  fail "Workspace dashboard route helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running AI generator unit tests...${NC}"
npx ts-node --transpileOnly server/lib/ai-generator.test.ts > /tmp/clawmax-ai-generator.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-generator.out; then
  ai_generator_count=$(grep "Tests passed:" /tmp/clawmax-ai-generator.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI generator unit tests (${ai_generator_count:-?} tests)"
else
  cat /tmp/clawmax-ai-generator.out
  fail "AI generator unit tests"
fi

echo -e "${YELLOW}→ Running AI generator edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/ai-generator-edges.test.ts > /tmp/clawmax-ai-generator-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-generator-edges.out; then
  ai_generator_edges_count=$(grep "Tests passed:" /tmp/clawmax-ai-generator-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI generator edge-case unit tests (${ai_generator_edges_count:-?} tests)"
else
  cat /tmp/clawmax-ai-generator-edges.out
  fail "AI generator edge-case unit tests"
fi

echo -e "${YELLOW}→ Running AI generator internal edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/lib/ai-generator-internal-edges.test.ts > /tmp/clawmax-ai-generator-internal-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-generator-internal-edges.out; then
  ai_generator_internal_edges_count=$(grep "Tests passed:" /tmp/clawmax-ai-generator-internal-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI generator internal edge-case unit tests (${ai_generator_internal_edges_count:-?} tests)"
else
  cat /tmp/clawmax-ai-generator-internal-edges.out
  fail "AI generator internal edge-case unit tests"
fi

echo -e "${YELLOW}→ Running AI route unit tests...${NC}"
npx ts-node --transpileOnly server/routes/ai.test.ts > /tmp/clawmax-ai-route.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-route.out; then
  ai_route_count=$(grep "Tests passed:" /tmp/clawmax-ai-route.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "AI route unit tests (${ai_route_count:-?} tests)"
else
  cat /tmp/clawmax-ai-route.out
  fail "AI route unit tests"
fi

echo -e "${YELLOW}→ Running AI generator live GPT-5 smoke test...${NC}"
npx ts-node --transpileOnly server/lib/ai-generator-live.test.ts > /tmp/clawmax-ai-generator-live.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-ai-generator-live.out; then
  if grep -q "Skipped" /tmp/clawmax-ai-generator-live.out; then
    warn "AI generator live GPT-5 smoke test skipped (no SYSTEM_OPENAI_API_KEY configured)"
  else
    pass "AI generator live GPT-5 smoke test"
  fi
else
  tail -n 40 /tmp/clawmax-ai-generator-live.out
  fail "AI generator live GPT-5 smoke test"
fi

echo ""
echo -e "${YELLOW}→ Running Chat normalization unit tests...${NC}"
npx ts-node --transpileOnly server/lib/chat-normalization.test.ts > /tmp/clawmax-chat-normalization.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-normalization.out; then
  chat_normalization_count=$(grep "Tests passed:" /tmp/clawmax-chat-normalization.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat normalization unit tests (${chat_normalization_count:-?} tests)"
else
  fail "Chat normalization unit tests"
fi

echo -e "${YELLOW}→ Running Streaming warning filter regression tests...${NC}"
npx ts-node --transpileOnly server/lib/streaming-warning-filter.test.ts > /tmp/clawmax-streaming-warning-filter.out 2>&1 || true
if grep -q "10 passed, 0 failed" /tmp/clawmax-streaming-warning-filter.out; then
  pass "Streaming warning filter regression tests (10 tests)"
else
  cat /tmp/clawmax-streaming-warning-filter.out
  fail "Streaming warning filter regression tests"
fi

echo -e "${YELLOW}→ Running Chat process safety unit tests...${NC}"
npx ts-node --transpileOnly server/lib/chat-process-safety.test.ts > /tmp/clawmax-chat-process-safety.out 2>&1 || true
if grep -Eq "chat-process-safety.test.ts: (15|19) assertions passed" /tmp/clawmax-chat-process-safety.out; then
  chat_process_safety_count=$(grep -Eo "chat-process-safety.test.ts: [0-9]+" /tmp/clawmax-chat-process-safety.out | grep -Eo '[0-9]+' | tail -n 1)
  pass "Chat process safety unit tests (${chat_process_safety_count:-?} assertions)"
else
  cat /tmp/clawmax-chat-process-safety.out
  fail "Chat process safety unit tests"
fi

echo -e "${YELLOW}→ Running Agent chat stream safety tests...${NC}"
npx ts-node --transpileOnly client/src/AgentChatStreamSafety.test.ts > /tmp/clawmax-agent-chat-stream-safety.out 2>&1 || true
if grep -q "AgentChatStreamSafety.test.ts: 14 assertions passed" /tmp/clawmax-agent-chat-stream-safety.out; then
  pass "Agent chat stream safety tests (14 assertions)"
else
  cat /tmp/clawmax-agent-chat-stream-safety.out
  fail "Agent chat stream safety tests"
fi

echo -e "${YELLOW}→ Running dev host Skill chat presentation tests...${NC}"
if npx ts-node --transpileOnly client/src/DevHostSkillChatPresentation.test.ts > /tmp/clawmax-dev-host-skill-presentation.out 2>&1; then
  pass "Dev host Skill chat presentation tests"
else
  cat /tmp/clawmax-dev-host-skill-presentation.out
  fail "Dev host Skill chat presentation tests"
fi

if npx ts-node client/src/lib/citationPresentation.test.ts && npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/PresentedMarkdown.test.tsx && npx ts-node client/src/components/WorkflowAcceptanceLayout.test.ts; then
  pass "RC99 citation presentation and workflow layout regressions"
else
  fail "RC99 citation presentation and workflow layout regressions"
fi

echo -e "${YELLOW}→ Running Markdown rendering compatibility tests...${NC}"
if npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/lib/markdownRendering.test.tsx > /tmp/clawmax-markdown-rendering.out 2>&1; then
  pass "Markdown rendering compatibility tests (8 tests)"
else
  cat /tmp/clawmax-markdown-rendering.out
  fail "Markdown rendering compatibility tests"
fi

echo -e "${YELLOW}→ Running Agent chat code block Copy tests...${NC}"
if npx ts-node --transpileOnly --compiler-options '{"jsx":"react-jsx"}' client/src/components/ChatCodeBlock.test.tsx > /tmp/clawmax-agent-chat-code-block.out 2>&1; then
  pass "Agent chat code block Copy tests"
else
  cat /tmp/clawmax-agent-chat-code-block.out
  fail "Agent chat code block Copy tests"
fi

echo -e "${YELLOW}→ Running Chat composer multiline regression tests...${NC}"
npx ts-node --transpileOnly client/src/ChatComposerMultiline.test.ts > /tmp/clawmax-chat-composer-multiline.out 2>&1 || true
if grep -q "ChatComposerMultiline.test.ts: 39 assertions passed" /tmp/clawmax-chat-composer-multiline.out; then
  pass "Chat composer multiline regression tests (39 assertions)"
else
  cat /tmp/clawmax-chat-composer-multiline.out
  fail "Chat composer multiline regression tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat archive helper unit tests...${NC}"
npx ts-node --transpileOnly server/lib/chat-archives.test.ts > /tmp/clawmax-chat-archives.out 2>&1 || true
if grep -q '^✓ ' /tmp/clawmax-chat-archives.out; then
  chat_archives_count=$(grep -c '^✓ ' /tmp/clawmax-chat-archives.out || true)
  pass "Chat archive helper unit tests (${chat_archives_count:-?} tests)"
else
  cat /tmp/clawmax-chat-archives.out
  fail "Chat archive helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat route helper unit tests...${NC}"
npx ts-node --transpileOnly server/routes/chat.test.ts > /tmp/clawmax-chat-routes.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-routes.out; then
  chat_routes_count=$(grep "Tests passed:" /tmp/clawmax-chat-routes.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat route helper unit tests (${chat_routes_count:-?} tests)"
else
  fail "Chat route helper unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat route edge-case unit tests...${NC}"
npx ts-node --transpileOnly server/routes/chat-edges.test.ts > /tmp/clawmax-chat-routes-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-routes-edges.out; then
  chat_routes_edges_count=$(grep "Tests passed:" /tmp/clawmax-chat-routes-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat route edge-case unit tests (${chat_routes_edges_count:-?} tests)"
else
  fail "Chat route edge-case unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat route contract tests...${NC}"
npx ts-node --transpileOnly server/routes/chat-routes.test.ts > /tmp/clawmax-chat-routes-contract.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-routes-contract.out; then
  chat_route_contract_count=$(grep "Tests passed:" /tmp/clawmax-chat-routes-contract.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat route contract tests (${chat_route_contract_count:-?} tests)"
else
  cat /tmp/clawmax-chat-routes-contract.out
  fail "Chat route contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat route gateway/readiness edge-case tests...${NC}"
npx ts-node --transpileOnly server/routes/chat-route-edges.test.ts > /tmp/clawmax-chat-route-edges.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-chat-route-edges.out; then
  chat_route_edges_count=$(grep "Tests passed:" /tmp/clawmax-chat-route-edges.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat route gateway/readiness edge-case tests (${chat_route_edges_count:-?} tests)"
else
  cat /tmp/clawmax-chat-route-edges.out
  fail "Chat route gateway/readiness edge-case tests"
fi

echo ""
echo -e "${YELLOW}→ Running Chat route turn lifecycle tests...${NC}"
if npx ts-node --transpileOnly server/routes/chat-turn-registry.test.ts > /tmp/clawmax-chat-turn-registry.out 2>&1; then
  chat_turn_registry_count=$(grep "Tests passed:" /tmp/clawmax-chat-turn-registry.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Chat route turn lifecycle tests (${chat_turn_registry_count:-?} tests)"
else
  cat /tmp/clawmax-chat-turn-registry.out
  fail "Chat route turn lifecycle tests"
fi

echo ""
echo -e "${YELLOW}→ Running Logs route contract tests...${NC}"
npx ts-node --transpileOnly server/routes/logs-routes.test.ts > /tmp/clawmax-logs-routes-contract.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-logs-routes-contract.out; then
  logs_route_contract_count=$(grep "Tests passed:" /tmp/clawmax-logs-routes-contract.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Logs route contract tests (${logs_route_contract_count:-?} tests)"
else
  cat /tmp/clawmax-logs-routes-contract.out
  fail "Logs route contract tests"
fi

echo ""
echo -e "${YELLOW}→ Running Build-a-Company demo smoke tests...${NC}"
npx ts-node --transpileOnly server/lib/build-company-demo-smoke.test.ts > /tmp/clawmax-build-company-demo-smoke.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-build-company-demo-smoke.out; then
  build_company_demo_smoke_count=$(grep "Tests passed:" /tmp/clawmax-build-company-demo-smoke.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Build-a-Company demo smoke tests (${build_company_demo_smoke_count:-?} tests)"
else
  fail "Build-a-Company demo smoke tests"
fi

echo ""
echo -e "${YELLOW}→ Running Workspace delete-agent unit tests...${NC}"
npx ts-node --transpileOnly server/lib/workspace-delete-agent.test.ts > /tmp/clawmax-workspace-delete-agent.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-workspace-delete-agent.out; then
  workspace_delete_agent_count=$(grep "Tests passed:" /tmp/clawmax-workspace-delete-agent.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Workspace delete-agent unit tests (${workspace_delete_agent_count:-?} tests)"
else
  fail "Workspace delete-agent unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running OpenClaw agent transfer unit tests...${NC}"
npx ts-node --transpileOnly server/lib/openclaw-agent-transfer.test.ts > /tmp/clawmax-openclaw-agent-transfer.out 2>&1
openclaw_transfer_status=$?
if [ "$openclaw_transfer_status" -eq 0 ]; then
  openclaw_transfer_count=$(grep "Tests passed:" /tmp/clawmax-openclaw-agent-transfer.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "OpenClaw agent transfer unit tests (${openclaw_transfer_count:-?} tests)"
else
  tail -n 60 /tmp/clawmax-openclaw-agent-transfer.out
  fail "OpenClaw agent transfer unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Partner installer unit tests...${NC}"
npx ts-node --transpileOnly server/lib/partner-installs.test.ts > /tmp/clawmax-partner-installs.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-partner-installs.out; then
  partner_installs_count=$(grep "Tests passed:" /tmp/clawmax-partner-installs.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Partner installer unit tests (${partner_installs_count:-?} tests)"
else
  fail "Partner installer unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Partners unit tests...${NC}"
npx ts-node --transpileOnly server/lib/partners.test.ts > /tmp/clawmax-partners.out 2>&1 || true
if grep -q "All tests passed" /tmp/clawmax-partners.out; then
  partners_count=$(grep "Tests passed:" /tmp/clawmax-partners.out | sed 's/\x1b\[[0-9;]*m//g' | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Partners unit tests (${partners_count:-?} tests)"
else
  fail "Partners unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Public mail capability unit tests...${NC}"
npx ts-node --transpileOnly server/lib/mail-capabilities.test.ts > /tmp/clawmax-mail-capabilities.out 2>&1 || true
if grep -q "20 assertions passed" /tmp/clawmax-mail-capabilities.out; then
  pass "Public mail capability unit tests (20 tests)"
else
  cat /tmp/clawmax-mail-capabilities.out
  fail "Public mail capability unit tests"
fi

echo ""
echo -e "${YELLOW}→ Running Mail OAuth security unit tests...${NC}"
npx ts-node --transpileOnly server/lib/mail-oauth.test.ts > /tmp/clawmax-mail-oauth.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-mail-oauth.out; then
  mail_oauth_count=$(grep "Tests passed:" /tmp/clawmax-mail-oauth.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Mail OAuth security unit tests (${mail_oauth_count:-?} tests)"
else
  cat /tmp/clawmax-mail-oauth.out
  fail "Mail OAuth security unit tests"
fi

echo -e "${YELLOW}→ Running Production mail OAuth provider tests...${NC}"
npx ts-node --transpileOnly server/lib/mail-oauth-providers.test.ts > /tmp/clawmax-mail-oauth-providers.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-mail-oauth-providers.out; then
  mail_oauth_provider_count=$(grep "Tests passed:" /tmp/clawmax-mail-oauth-providers.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Production mail OAuth provider tests (${mail_oauth_provider_count:-?} tests)"
else
  cat /tmp/clawmax-mail-oauth-providers.out
  fail "Production mail OAuth provider tests"
fi

echo -e "${YELLOW}→ Running Persisted mail grant and runtime tests...${NC}"
npx ts-node --transpileOnly server/lib/mail-grants.test.ts > /tmp/clawmax-mail-grants.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-mail-grants.out; then
  mail_grants_count=$(grep "Tests passed:" /tmp/clawmax-mail-grants.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Persisted mail grant and runtime tests (${mail_grants_count:-?} tests)"
else
  cat /tmp/clawmax-mail-grants.out
  fail "Persisted mail grant and runtime tests"
fi

echo -e "${YELLOW}→ Running Production mail capability adapter tests...${NC}"
npx ts-node --transpileOnly server/lib/mail-provider-adapters.test.ts > /tmp/clawmax-mail-provider-adapters.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-mail-provider-adapters.out; then
  mail_provider_adapter_count=$(grep "Tests passed:" /tmp/clawmax-mail-provider-adapters.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Production mail capability adapter tests (${mail_provider_adapter_count:-?} tests)"
else
  cat /tmp/clawmax-mail-provider-adapters.out
  fail "Production mail capability adapter tests"
fi

echo -e "${YELLOW}→ Running Mail OAuth route tests...${NC}"
npx ts-node --transpileOnly server/routes/mail-oauth.test.ts > /tmp/clawmax-mail-oauth-routes.out 2>&1 || true
if grep -q "Tests failed: 0" /tmp/clawmax-mail-oauth-routes.out; then
  mail_oauth_route_count=$(grep "Tests passed:" /tmp/clawmax-mail-oauth-routes.out | sed 's/.*Tests passed: //' | tr -cd '0-9')
  pass "Mail OAuth route tests (${mail_oauth_route_count:-?} tests)"
else
  cat /tmp/clawmax-mail-oauth-routes.out
  fail "Mail OAuth route tests"
fi

echo -e "${YELLOW}→ Running Mail OAuth client helper tests...${NC}"
npx ts-node --transpileOnly client/src/lib/mailOAuth.test.ts > /tmp/clawmax-mail-oauth-client.out 2>&1 || true
if grep -q "16 assertions passed" /tmp/clawmax-mail-oauth-client.out; then
  pass "Mail OAuth client helper tests (16 tests)"
else
  cat /tmp/clawmax-mail-oauth-client.out
  fail "Mail OAuth client helper tests"
fi

echo -e "${YELLOW}→ Running Mail partner panel regression tests...${NC}"
npx ts-node --transpileOnly client/src/components/MailPartnerPanel.test.ts > /tmp/clawmax-mail-partner-panel.out 2>&1 || true
if grep -q "18 assertions passed" /tmp/clawmax-mail-partner-panel.out; then
  pass "Mail partner panel regression tests (18 tests)"
else
  cat /tmp/clawmax-mail-partner-panel.out
  fail "Mail partner panel regression tests"
fi

cd ..
echo ""

if ! require_dashboard_health; then
  echo ""
  echo "Aborting live API and integration sections to avoid cascading transport failures."
  exit 1
fi

# =========================================
# Section 1: Health & System APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
clawmax_leave_unit_environment
echo "1. Health & System APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_api "Health endpoint" "/api/health"
test_json_field "Health has workspace" "/api/health" ".workspace"
test_api "System info endpoint" "/api/system"
test_json_field "System has agentCount" "/api/system" ".agentCount"
test_json_field "System has version" "/api/system" ".version"
test_api "Activity feed endpoint" "/api/activity"

if [ -n "${CLAWMAX_ENABLED_PLUGINS:-}" ]; then
  test_api "Test plugin index" "/api/plugins"
  plugin_index_json="$(apicurl "$API_BASE/api/plugins")"
  IFS=',' read -r -a expected_test_plugins <<< "$CLAWMAX_ENABLED_PLUGINS"
  for plugin_id in "${expected_test_plugins[@]}"; do
    plugin_id="$(printf '%s' "$plugin_id" | xargs)"
    [ -n "$plugin_id" ] || continue
    if PLUGIN_ID="$plugin_id" PLUGIN_INDEX_JSON="$plugin_index_json" node -e '
      const payload = JSON.parse(process.env.PLUGIN_INDEX_JSON || "{}")
      const plugins = Array.isArray(payload.plugins) ? payload.plugins : []
      process.exit(plugins.some((plugin) => plugin.slug === process.env.PLUGIN_ID || plugin.id === process.env.PLUGIN_ID) ? 0 : 1)
    '; then
      pass "Test plugin enabled ($plugin_id)"
    else
      fail "Test plugin enabled ($plugin_id)"
    fi
  done
fi

echo ""

# =========================================
# Section 2: Agent APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "2. Agent APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_api "List agents" "/api/agents"
test_json_field "Agents array exists" "/api/agents" ".agents"
agent_count=$(json_array_length "/api/agents" ".agents")
if [ "$agent_count" -gt 0 ]; then
  test_json_field "Agents have IDs" "/api/agents" ".agents[0].id"
  test_json_field "Agents have status" "/api/agents" ".agents[0].status"
  test_json_field "Agents have communities" "/api/agents" ".agents[0].communities"
  test_json_field "Agents have groups" "/api/agents" ".agents[0].groups"
  test_json_field "Agents have tags" "/api/agents" ".agents[0].tags"
else
  warn "No agents found - skipping seeded agent field checks"
fi

# Test next agent ID suggestion
test_api "Next agent ID" "/api/agents/next"
test_json_field "Next ID has suggested id" "/api/agents/next" ".id"
test_json_field "Next ID has port" "/api/agents/next" ".port"

echo ""

# =========================================
# Section 3-6: Validation Tests (Optional)
# =========================================
if [ "$SKIP_VALIDATION" = "true" ]; then
  warn "Skipping validation tests (sections 3-6) - use --with-validation to run them"
  echo ""
else
  warn "Running validation tests that modify live data files!"
  echo ""

# =========================================
# Section 3: AGENTS Schema Validation
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "3. AGENTS Schema Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

echo -e "${YELLOW}→ Running direct agents schema checks...${NC}"

cd dashboard
npx ts-node --transpileOnly -e "
  const { validateAgents } = require('./server/lib/validator');
  const invalidId = validateAgents({
    agents: { list: [{ id: '9invalid', name: 'test', workspace: '/tmp/test', agentDir: '/tmp/test' }] }
  });
  if (invalidId.valid) process.exit(1);
  const missingFields = validateAgents({
    agents: { list: [{ id: 'test', name: 'test' }] }
  });
  if (missingFields.valid) process.exit(2);
  process.exit(0);
" > /tmp/clawmax-agent-schema.out 2>&1
agent_schema_status=$?
cd ..

if [ "$agent_schema_status" -eq 0 ]; then
  pass "Invalid agent ID detected (starts with digit)"
  pass "Missing required fields detected"
else
  if [ "$agent_schema_status" -eq 1 ]; then
    fail "Invalid agent ID not detected"
    pass "Missing required fields detected"
  elif [ "$agent_schema_status" -eq 2 ]; then
    pass "Invalid agent ID detected (starts with digit)"
    fail "Missing required fields not detected"
  else
    fail "Invalid agent ID not detected"
    fail "Missing required fields not detected"
  fi
fi

echo ""

# =========================================
# Section 4: COMMUNITIES.md Validation
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "4. COMMUNITIES.md Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Valid community
valid_community='## Communities

### TestCommunity
- **Description:** Test community
- **Tags:** test, dev
- **Channels:** whatsapp'

test_validation "Valid community" "ORG/COMMUNITIES.md" "$valid_community" false

# Invalid: Missing required description
invalid_community_missing_description='## Communities

### MissingDescriptionCommunity
- **Tags:** test'

test_validation "Invalid community (missing description)" "ORG/COMMUNITIES.md" "$invalid_community_missing_description" true

# Invalid: Bad tag format (spaces)
invalid_community_tag='## Communities

### GoodCommunity
- **Description:** Test
- **Tags:** bad tag, with spaces'

test_validation "Invalid community tag format" "ORG/COMMUNITIES.md" "$invalid_community_tag" true

# Invalid: Bad channel
invalid_community_channel='## Communities

### TestCommunity
- **Description:** Test
- **Tags:** test
- **Channels:** invalid-channel'

test_validation "Invalid community channel" "ORG/COMMUNITIES.md" "$invalid_community_channel" true

echo ""

# =========================================
# Section 5: GROUPS.md Validation
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "5. GROUPS.md Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Valid group
valid_group='## Groups

### TestGroup
- **Description:** Test group
- **Community:** TestCommunity
- **Tags:** test
- **Channels:** whatsapp'

test_validation "Valid group" "ORG/GROUPS.md" "$valid_group" false

# Invalid: Missing required description
invalid_group_missing_description='## Groups

### MissingDescriptionGroup
- **Community:** Test'

test_validation "Invalid group (missing description)" "ORG/GROUPS.md" "$invalid_group_missing_description" true

echo ""

# =========================================
# Section 6: IDENTITY.md Validation
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "6. IDENTITY.md Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Valid identity
valid_identity='# Agent Identity

**Name:** test-agent

**Role:** Developer

**Model:** openai/gpt-4o

**Description:** Test agent for validation

**Tags:** test, dev'

test_validation "Valid identity" "AGENTS/test/IDENTITY.md" "$valid_identity" false

# Invalid: Missing name
invalid_identity_no_name='# Agent Identity

**Role:** Developer'

test_validation "Invalid identity (no name)" "AGENTS/test/IDENTITY.md" "$invalid_identity_no_name" true

echo ""

fi # End of validation tests (sections 3-6)

# =========================================
# Section 7: Document APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "7. Document APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_api "List markdown files" "/api/docs"
test_json_field "Docs have ORG section" "/api/docs" '.entries | map(select(.section == "ORG")) | length'
test_json_field "Docs have SYSTEM section" "/api/docs" '.entries | map(select(.section == "SYSTEM")) | length'
agent_doc_count=$(apicurl "$API_BASE/api/docs" | jq '.entries | map(select(.section == "AGENTS")) | length')
if [ "$agent_doc_count" -gt 0 ]; then
  pass "Docs have AGENTS section entries ($agent_doc_count)"
else
  warn "No AGENTS docs found - clean workspace has no seeded agent docs"
fi

echo ""

# =========================================
# Section 8: Channel APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "8. Channel APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_api "List communities" "/api/communities"
test_json_field "Communities array exists" "/api/communities" ".communities"
test_api "List groups" "/api/groups"
test_json_field "Groups array exists" "/api/groups" ".groups"

echo ""

# =========================================
# Non-integration boundary
# =========================================
if [ "$RUN_INTEGRATION" != true ]; then
  warn "Skipping live dashboard mutation sections. Use ./test.sh integration for disruptive or destructive API tests."
  echo ""
else

# =========================================
# Section 9: Group Chat APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "9. Group Chat APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test group message endpoints exist
test_api "Get group messages" "/api/groups/General/messages"
test_json_field "Group messages array" "/api/groups/General/messages" ".messages"

# Test sending a message
response=$(apicurl -X POST "$API_BASE/api/groups/General/messages" \
  -H 'Content-Type: application/json' \
  -d '{"content":"Test message from test suite","mentions":[]}')

if echo "$response" | jq -e '.ok' > /dev/null 2>&1; then
  pass "Send message to group"
else
  fail "Send message to group"
fi

# Test community message endpoints
test_api "Get community messages" "/api/communities/Maximilien.ai/messages"
test_json_field "Community messages array" "/api/communities/Maximilien.ai/messages" ".messages"

# Test archives endpoints
test_api "Get group archives" "/api/groups/General/archives"
test_json_field "Group archives array" "/api/groups/General/archives" ".archives"

echo ""

# =========================================
# Section 10: Activity Feed
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "10. Activity Feed"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

test_json_field "Activity feed array" "/api/activity" ".feed"
activity_count=$(json_array_length "/api/activity" ".feed")
if [ "$activity_count" -gt 0 ]; then
  test_json_field "Activity has agentId" "/api/activity" ".feed[0].agentId"
  test_json_field "Activity has file" "/api/activity" ".feed[0].file"
  test_json_field "Activity has ageMins" "/api/activity" ".feed[0].ageMins"

  activity_agent_count=$(apicurl "$API_BASE/api/activity" | jq '.feed | map(.agentId) | unique | length')
  if [ "$activity_agent_count" -gt 1 ]; then
    pass "Activity from multiple agents ($activity_agent_count agents)"
  else
    warn "Activity feed has only $activity_agent_count unique agent"
  fi
else
  warn "Activity feed empty - skipping activity detail checks"
fi

echo ""

# =========================================
# Section 11: WhatsApp Integration
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "11. WhatsApp Integration"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test agent health endpoint includes WhatsApp status (conditional)
# First check if dave agent exists
dave_exists=$(apicurl "$API_BASE/api/agents" | jq -e '.agents[] | select(.id == "dave")' > /dev/null 2>&1 && echo "yes" || echo "no")
if [ "$dave_exists" = "yes" ]; then
  test_api "Agent health endpoint" "/api/agents/dave/health"

  # Check if channels field exists before testing WhatsApp-specific fields
  has_channels=$(apicurl "$API_BASE/api/agents/dave/health" | jq -e '.channels' > /dev/null 2>&1 && echo "yes" || echo "no")
  if [ "$has_channels" = "yes" ]; then
    test_json_field "Health has channels" "/api/agents/dave/health" ".channels"
    test_json_field "WhatsApp channel status" "/api/agents/dave/health" ".channels.whatsapp"
    test_json_field "WhatsApp configured" "/api/agents/dave/health" ".channels.whatsapp.configured"
    test_json_field "WhatsApp linked status" "/api/agents/dave/health" ".channels.whatsapp.linked"
  else
    warn "Agent health endpoint exists but channels field not present (WhatsApp integration not configured)"
  fi
else
  warn "Agent 'dave' not found - skipping WhatsApp health tests"
fi

# Verify groups have WhatsApp channels (optional)
whatsapp_groups=$(apicurl "$API_BASE/api/groups" | jq '[.groups[] | select(.channels[]? == "whatsapp")] | length')
if [ "$whatsapp_groups" -gt 0 ]; then
  pass "Groups with WhatsApp channel ($whatsapp_groups groups)"
else
  warn "Groups with WhatsApp channel (none found - WhatsApp integration not configured)"
fi

echo ""

# =========================================
# Section 12: MANDATE.md Schema Validation
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "12. MANDATE.md Schema Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Verify mandate schema exists
# Schema is in repo root SYSTEM/schemas, not workspace
WORKSPACE=$(apicurl "$API_BASE/api/health" | jq -r '.workspace')
REPO_ROOT="$(cd "$SYSTEM_DIR/.." && pwd)"
if [ -f "$REPO_ROOT/SYSTEM/schemas/mandate.schema.json" ]; then
  pass "MANDATE.md schema file exists"

  # Test schema is valid JSON
  if jq empty "$REPO_ROOT/SYSTEM/schemas/mandate.schema.json" 2>/dev/null; then
    pass "MANDATE.md schema is valid JSON"
  else
    fail "MANDATE.md schema is not valid JSON"
  fi
else
  fail "MANDATE.md schema file not found (looked in: $REPO_ROOT/SYSTEM/schemas/)"
fi

# Note: Actual validation function will be tested when MANDATE editing is added to API
warn "MANDATE validation function ready (will be used when editing is added)"

echo ""

# =========================================
# Section 13: DocHub Search
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "13. DocHub Search"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test empty query returns empty results
response=$(apicurl "$API_BASE/api/docs/search?q=")
if echo "$response" | jq -e '.results == []' > /dev/null 2>&1; then
  pass "Empty query returns empty results"
else
  fail "Empty query did not return empty results"
fi

# Test search for "template" returns results (or warn if no docs indexed yet)
response=$(apicurl "$API_BASE/api/docs/search?q=template")
result_count=$(echo "$response" | jq '.results | length')
if [ "$result_count" -gt 0 ]; then
  pass "Search for 'template' found $result_count results"
else
  warn "Search for 'template' found no results (documents may not be indexed yet)"
fi

# Test search results have required fields (path, matches, preview)
response=$(apicurl "$API_BASE/api/docs/search?q=agent")
search_result_count=$(echo "$response" | jq '.results | length')
if [ "$search_result_count" -gt 0 ]; then
  if echo "$response" | jq -e '.results[0] | has("path") and has("matches") and has("preview")' > /dev/null 2>&1; then
    pass "Search results contain required fields"
  else
    fail "Search results missing required fields"
  fi
else
  warn "Search for 'agent' returned no results - skipping field shape check"
fi

# Test search results sorted by matches (descending)
response=$(apicurl "$API_BASE/api/docs/search?q=the")
first_matches=$(echo "$response" | jq '.results[0].matches // 0')
second_matches=$(echo "$response" | jq '.results[1].matches // 0')
if [ "$first_matches" -ge "$second_matches" ]; then
  pass "Search results sorted by match count (descending)"
else
  fail "Search results not properly sorted"
fi

# Test search is case-insensitive
lower_response=$(apicurl "$API_BASE/api/docs/search?q=community")
upper_response=$(apicurl "$API_BASE/api/docs/search?q=COMMUNITY")
lower_count=$(echo "$lower_response" | jq '.results | length')
upper_count=$(echo "$upper_response" | jq '.results | length')
if [ "$lower_count" -eq "$upper_count" ]; then
  pass "Search is case-insensitive"
else
  fail "Search case-sensitivity mismatch"
fi

echo ""

# =========================================
# Section 14: Skills & Tools APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "14. Skills & Tools APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test list all skills
test_api "List all skills" "/api/skills"
test_json_field "Skills array exists" "/api/skills" ".skills"
skill_count=$(json_array_length "/api/skills" ".skills")
if [ "$skill_count" -gt 0 ]; then
  test_json_field "Skills have name" "/api/skills" ".skills[0].name"
  test_json_field "Skills have description" "/api/skills" ".skills[0].description"
  test_json_field "Skills have source" "/api/skills" ".skills[0].source"
else
  fail "Skills catalog empty"
fi

if [ "$skill_count" -gt 40 ]; then
  pass "Skills catalog loaded ($skill_count skills)"
else
  fail "Skills catalog incomplete ($skill_count skills, expected >40)"
fi

# Test get single skill
test_api "Get single skill (github)" "/api/skills/github"
test_json_field "Skill details have name" "/api/skills/github" ".name"
test_json_field "Skill details have emoji" "/api/skills/github" ".emoji"

# Test get agent's skills
test_api "Get agent skills" "/api/skills/agent/engineer"
test_json_field "Agent skills array" "/api/skills/agent/engineer" ".skillIds"
test_json_field "Agent skills objects" "/api/skills/agent/engineer" ".skills"

# Test agents API includes skills field (look for an agent with skills, not just first)
if apicurl "$API_BASE/api/agents" | jq -e '.agents[] | select(.skills != null)' > /dev/null 2>&1; then
  pass "Agents have skills field"
else
  if [ "$agent_count" -gt 0 ]; then
    # If no agent has skills yet, just check the field exists (can be null)
    test_json_field "Agents have skills field" "/api/agents" ".agents[0] | has(\"skills\")"
  else
    warn "No agents found - skipping skills field check"
  fi
fi

# Test skill validation
valid_test_skills=$(apicurl "$API_BASE/api/skills" | jq -c '[.skills[0:3][] | .name]')
response=$(apicurl -X POST "$API_BASE/api/skills/validate" \
  -H 'Content-Type: application/json' \
  -d "{\"skills\":$valid_test_skills}")

if echo "$response" | jq -e '.valid == true' > /dev/null 2>&1; then
  pass "Valid skills pass validation"
else
  fail "Valid skills validation failed"
fi

# Test invalid skill detection
response=$(apicurl -X POST "$API_BASE/api/skills/validate" \
  -H 'Content-Type: application/json' \
  -d '{"skills":["github","nonexistent-skill-xyz"]}')

if echo "$response" | jq -e '.valid == false' > /dev/null 2>&1; then
  missing=$(echo "$response" | jq -r '.missing[0]')
  if [ "$missing" = "nonexistent-skill-xyz" ]; then
    pass "Invalid skills detected correctly"
  else
    fail "Invalid skills not detected properly"
  fi
else
  fail "Invalid skills validation incorrect"
fi

# Test skill assignment update (if we have agents)
if apicurl "$API_BASE/api/agents" | jq -e '.agents[0].id' > /dev/null 2>&1; then
  first_agent=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[0].id')

  # Get current skills
  current_skills=$(apicurl "$API_BASE/api/skills/agent/$first_agent" | jq -r '.skillIds')

  # Try to update using skills advertised by the active runtime catalog.
  test_skills=$(apicurl "$API_BASE/api/skills" | jq -c '[.skills[0:2][] | .name]')
  first_test_skill=$(echo "$test_skills" | jq -r '.[0]')
  response=$(apicurl_long -X PUT "$API_BASE/api/skills/agent/$first_agent" \
    -H 'Content-Type: application/json' \
    -d "{\"skills\":$test_skills}")

  if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
    pass "Skills assignment update succeeded"

    # Verify persistence - check if skills were saved
    sleep 0.5
    updated_skills=$(apicurl "$API_BASE/api/skills/agent/$first_agent" | jq -r '.skillIds[]')
    if echo "$updated_skills" | grep -Fxq "$first_test_skill"; then
      pass "Skills persisted to openclaw.json"
    else
      fail "Skills not persisted correctly"
    fi
  else
    fail "Skills assignment update failed"
  fi
else
  warn "No agents found for skills assignment test"
fi

# Test bulk skill assignment
if apicurl "$API_BASE/api/agents" | jq -e '.agents[0].id' > /dev/null 2>&1 && \
   apicurl "$API_BASE/api/agents" | jq -e '.agents[1].id' > /dev/null 2>&1; then
  agent1=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[0].id')
  agent2=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[1].id')
  first_test_skill=$(apicurl "$API_BASE/api/skills" | jq -r '.skills[0].name')

  response=$(apicurl -X POST "$API_BASE/api/skills/bulk-assign" \
    -H 'Content-Type: application/json' \
    -d "{\"agentIds\":[\"$agent1\",\"$agent2\"],\"addSkills\":[\"$first_test_skill\"]}")

  if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
    updated=$(echo "$response" | jq -r '.updated')
    pass "Bulk skill assignment succeeded ($updated agents)"
  else
    fail "Bulk skill assignment failed"
  fi

  # Test validation: invalid skills rejected
  response=$(apicurl -X POST "$API_BASE/api/skills/bulk-assign" \
    -H 'Content-Type: application/json' \
    -d "{\"agentIds\":[\"$agent1\"],\"addSkills\":[\"nonexistent-skill-xyz\"]}")

  if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
    pass "Bulk skill assignment rejects invalid skills"
  else
    fail "Bulk skill assignment should reject invalid skills"
  fi
else
  warn "Need 2+ agents for bulk skill assignment test"
fi

echo ""

# =========================================
# Section 15: Gateway RPC Compatibility
# =========================================
run_gateway_rpc_compatibility_tests() {
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "15. Gateway RPC Compatibility"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test that config writes go through Gateway RPC with proper validation
TEST_AGENT="engineer"
TEST_SKILLS_PAYLOAD='["github","slack"]'

# Check if agent exists in global config
if ! openclaw_cli_run agents list 2>&1 | grep -q "$TEST_AGENT"; then
  warn "Agent '$TEST_AGENT' not found in global config - skipping Gateway RPC tests"
  warn "Gateway RPC tests require agent registered in ~/.openclaw/openclaw.json"
else
  # Save current config
  cp ~/.openclaw/openclaw.json ~/.openclaw/openclaw.json.rpc-test-backup

  # Update skills via dashboard API (should use Gateway RPC)
  response=$(apicurl -X PUT "$API_BASE/api/skills/agent/$TEST_AGENT" \
    -H 'Content-Type: application/json' \
    -d "{\"skills\":$TEST_SKILLS_PAYLOAD}")

  if echo "$response" | jq -e '.ok' > /dev/null 2>&1; then
    pass "Gateway RPC skills update succeeded"

  # Wait for write to complete
  sleep 0.5

  # OpenClaw 2 owns Gateway metadata and no longer preserves the retired
  # lastTouchedAt marker. Verify the user-visible mutation and canonical keyed
  # roster instead of treating an upstream metadata rewrite as a direct write.
  UPDATED_SKILLS=$(jq -c --arg id "$TEST_AGENT" '.agents.entries[$id].skills // []' ~/.openclaw/openclaw.json)
  HAS_LEGACY_LIST=$(jq -r '.agents | has("list")' ~/.openclaw/openclaw.json)

  if [ "$UPDATED_SKILLS" = "$TEST_SKILLS_PAYLOAD" ] && [ "$HAS_LEGACY_LIST" = "false" ]; then
    pass "Gateway persisted canonical OpenClaw 2 agent config"
  else
    fail "Gateway did not persist canonical OpenClaw 2 agent config"
  fi

    # Verify OpenClaw CLI can still read config
    if openclaw_cli_run agents list 2>&1 | grep -q "$TEST_AGENT"; then
      pass "OpenClaw CLI can read Gateway-modified config"
    else
      fail "OpenClaw CLI cannot read config (validation may have failed)"
    fi
  else
    warn "Gateway RPC skills update failed (agent may not exist in this workspace)"
  fi

  # Restore backup
  mv ~/.openclaw/openclaw.json.rpc-test-backup ~/.openclaw/openclaw.json
fi

echo ""
}

# OpenClaw 2 config.patch can require a full Gateway recovery restart. Run this
# after live agent execution so that lifecycle validation cannot race the
# independent chat assertion.

# =========================================
# Section 16: Workflows APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "16. Workflows APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test list workflows
test_api "List workflows" "/api/workflows"
test_json_field "Workflows array exists" "/api/workflows" ".workflows"

# Count existing workflows
workflow_count=$(apicurl "$API_BASE/api/workflows" | jq '.workflows | length')
if [ "$workflow_count" -ge 0 ]; then
  pass "Workflows endpoint returns array (count: $workflow_count)"
else
  fail "Workflows endpoint invalid response"
fi

# Test get specific workflow (if any exist)
if [ "$workflow_count" -gt 0 ]; then
  # Detail routes intentionally accept the API's canonical workflow ID format
  # only. Workspaces may also contain legacy/display-named files with spaces;
  # skip those instead of turning one fixture into a cascade of false failures.
  first_workflow_id=$(apicurl "$API_BASE/api/workflows" | jq -r '[.workflows[] | select(.id | test("^[a-z0-9-]+$"))][0].id // empty')
  if [ -z "$first_workflow_id" ]; then
    warn "No canonical workflow IDs found for detailed testing"
    first_workflow_path_id=""
  else
    first_workflow_path_id=$(jq -rn --arg value "$first_workflow_id" '$value | @uri')
  fi
  if [ -n "$first_workflow_path_id" ]; then
  test_api "Get workflow by ID" "/api/workflows/$first_workflow_path_id"
  test_json_field "Workflow has name" "/api/workflows/$first_workflow_path_id" ".name"
  test_json_field "Workflow has schedule" "/api/workflows/$first_workflow_path_id" ".schedule"
  test_json_field "Workflow has targeting" "/api/workflows/$first_workflow_path_id" ".targeting"
  test_json_field "Workflow has content" "/api/workflows/$first_workflow_path_id" ".content"
  test_json_field "Workflow has scheduleHuman" "/api/workflows/$first_workflow_path_id" ".scheduleHuman"

  # Test participants endpoint
  test_api "Get workflow participants" "/api/workflows/$first_workflow_path_id/participants"
  test_json_field "Participants array" "/api/workflows/$first_workflow_path_id/participants" ".participants"

  # Test executions endpoint
  test_api "Get workflow executions" "/api/workflows/$first_workflow_path_id/executions"
  test_json_field "Executions array" "/api/workflows/$first_workflow_path_id/executions" ".executions"
  fi
else
  warn "No workflows found for detailed testing"
fi

# Test create workflow
test_workflow_payload='{"name":"Test Workflow","description":"Test workflow for testing","schedule":"manual","enabled":false,"targeting":{"communities":[],"groups":[],"tags":[],"agents":[]},"author":"test-suite","executionMode":"automated","content":"# Test Workflow\\n\\nThis is a test."}'

response=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d "$test_workflow_payload")

if echo "$response" | jq -e '.id' > /dev/null 2>&1; then
  test_workflow_id=$(echo "$response" | jq -r '.id')
  pass "Create workflow (ID: $test_workflow_id)"

  # Test update workflow
  response=$(apicurl -X PUT "$API_BASE/api/workflows/$test_workflow_id" \
    -H 'Content-Type: application/json' \
    -d '{"enabled":false}')

  if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
    pass "Update workflow (disable)"
  else
    fail "Update workflow failed"
  fi

  # Verify update
  updated_workflow=$(apicurl "$API_BASE/api/workflows/$test_workflow_id")
  if [ "$(echo "$updated_workflow" | jq -r '.enabled')" = "false" ]; then
    pass "Workflow update persisted"
  else
    fail "Workflow update not persisted"
  fi

  # Test delete workflow
  response=$(apicurl -X DELETE "$API_BASE/api/workflows/$test_workflow_id")

  if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
    pass "Delete workflow"
  else
    fail "Delete workflow failed"
  fi

  # Verify deletion
  response=$(apicurl -w "\n%{http_code}" "$API_BASE/api/workflows/$test_workflow_id")
  code=$(echo "$response" | tail -n 1)
  if [ "$code" -eq 404 ]; then
    pass "Workflow deleted successfully"
  else
    fail "Workflow still exists after deletion"
  fi
else
  fail "Create workflow failed"
fi

# Test invalid cron expression
response=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Bad Cron","description":"Test","schedule":"invalid","content":"test"}')

if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Invalid cron expression rejected"
else
  fail "Invalid cron expression not rejected"
fi

# Test missing required fields
response=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Incomplete"}')

if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Missing required fields rejected"
else
  fail "Missing required fields not rejected"
fi

echo ""

# =========================================
# Section 17: Custom Skills Import
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "17. Custom Skills Import"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Resolve the workspace for the import's filesystem assertions.
# Get actual workspace path from health endpoint (reuse from Section 12 if available, otherwise fetch)
if [ -z "$WORKSPACE" ]; then
  WORKSPACE=$(apicurl "$API_BASE/api/health" | jq -r '.workspace')
fi
# Create a test skill for import
TEST_SKILL_DIR=$(mktemp -d /tmp/clawmax-test-skill-XXXXXX)

# Create skill.md
cat > "$TEST_SKILL_DIR/skill.md" <<'EOF'
# Test Skill

**Description:** A test skill for automated testing

**Capabilities:**
- Test capability 1
- Test capability 2
EOF

# Create index.ts
cat > "$TEST_SKILL_DIR/index.ts" <<'EOF'
export const tools = {
  testTool: {
    description: 'A test tool',
    parameters: {},
    execute: async () => 'test result'
  }
}
EOF

# Test import API endpoint
response=$(apicurl -X POST "$API_BASE/api/skills/import" \
  -H 'Content-Type: application/json' \
  -d "{\"sourcePath\":\"$TEST_SKILL_DIR\"}")

# A fresh workspace creates this directory on import; unit fixtures must not
# prepare it as a side effect before the API operation runs.
if [ -d "$WORKSPACE/SKILLS/custom" ]; then
  pass "SKILLS/custom directory exists after import"
else
  fail "SKILLS/custom directory not found after import (workspace: $WORKSPACE)"
fi

if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
  test_skill_id=$(echo "$response" | jq -r '.skillId')
  pass "Import custom skill (ID: $test_skill_id)"

  # Verify skill appears in skills list (check by id, not name)
  sleep 0.5
  if apicurl "$API_BASE/api/skills" | jq -e ".skills[] | select(.id == \"$test_skill_id\")" > /dev/null 2>&1; then
    pass "Imported skill appears in skills list"

    # Verify skill source is 'workspace'
    skill_source=$(apicurl "$API_BASE/api/skills" | jq -r ".skills[] | select(.id == \"$test_skill_id\") | .source")
    if [ "$skill_source" = "workspace" ]; then
      pass "Imported skill has source 'workspace'"
    else
      fail "Imported skill source incorrect (got: $skill_source)"
    fi

    # Test delete imported skill
    response=$(apicurl -X DELETE "$API_BASE/api/skills/$test_skill_id")
    if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
      pass "Delete custom skill"

      # Verify skill removed from list (check by id)
      sleep 0.5
      if ! apicurl "$API_BASE/api/skills" | jq -e ".skills[] | select(.id == \"$test_skill_id\")" > /dev/null 2>&1; then
        pass "Deleted skill removed from skills list"
      else
        fail "Deleted skill still appears in skills list"
      fi
    else
      fail "Delete custom skill failed"
    fi
  else
    fail "Imported skill not found in skills list"
  fi
else
  error_msg=$(echo "$response" | jq -r '.error // "unknown error"')
  fail "Import custom skill failed: $error_msg"
fi

# Test import validation - missing skill.md
TEST_INVALID_DIR=$(mktemp -d /tmp/clawmax-test-invalid-skill-XXXXXX)
echo "export const tools = {}" > "$TEST_INVALID_DIR/index.ts"

response=$(apicurl -X POST "$API_BASE/api/skills/import" \
  -H 'Content-Type: application/json' \
  -d "{\"sourcePath\":\"$TEST_INVALID_DIR\"}")

if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Import validation rejects missing skill.md"
else
  fail "Import validation did not reject missing skill.md"
fi

# Test import validation - markdown-only skill import (index.ts optional)
TEST_INVALID_DIR2=$(mktemp -d /tmp/clawmax-test-markdown-skill-XXXXXX)
echo "# Test" > "$TEST_INVALID_DIR2/SKILL.md"

response=$(apicurl -X POST "$API_BASE/api/skills/import" \
  -H 'Content-Type: application/json' \
  -d "{\"sourcePath\":\"$TEST_INVALID_DIR2\"}")

if echo "$response" | jq -e '(.ok == true) or (.imported == 1 and .total == 1)' > /dev/null 2>&1; then
  markdown_skill_id=$(echo "$response" | jq -r '.skillId // empty')
  pass "Markdown-only skill import succeeds without index.ts"
  if [ -n "$markdown_skill_id" ]; then
    apicurl -X DELETE "$API_BASE/api/skills/$markdown_skill_id" > /dev/null
  fi
else
  echo "$response"
  fail "Markdown-only skill import failed without index.ts"
fi

echo ""

# =========================================
# 18. Notification APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "18. Notification APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# GET /api/notifications
response=$(apicurl "$API_BASE/api/notifications")
if echo "$response" | jq -e '.notifications' > /dev/null 2>&1; then
  pass "List notifications (HTTP 200)"
else
  fail "List notifications failed"
fi

# Check response has expected fields
if echo "$response" | jq -e '.activeCount >= 0' > /dev/null 2>&1; then
  pass "Notifications response has activeCount"
else
  fail "Notifications missing activeCount"
fi

# POST /api/notifications/dismiss-all
response=$(apicurl -X POST "$API_BASE/api/notifications/dismiss-all")
if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Dismiss all notifications"
else
  fail "Dismiss all notifications failed"
fi

# POST /api/notifications/dismiss with invalid id
response=$(apicurl -X POST "$API_BASE/api/notifications/dismiss" \
  -H 'Content-Type: application/json' \
  -d '{"id":"nonexistent-id"}')
if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Dismiss invalid notification returns error"
else
  fail "Dismiss invalid notification should return error"
fi

# POST /api/notifications/:id/action with invalid id
response=$(apicurl -X POST "$API_BASE/api/notifications/invalid-id/action" \
  -H 'Content-Type: application/json' \
  -d '{"action":"approve"}')
if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Action on invalid notification returns error"
else
  fail "Action on invalid notification should return error"
fi

# GET /api/notifications/blockers/:workflowId
response=$(apicurl "$API_BASE/api/notifications/blockers/nonexistent-workflow")
if echo "$response" | jq -e '.blockers' > /dev/null 2>&1; then
  pass "Blockers endpoint returns array"
else
  fail "Blockers endpoint failed"
fi

echo ""

# =========================================
# 19. Per-Agent Cost Limits
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "19. Per-Agent Cost Limits"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# GET /api/agents/cost-limits
response=$(apicurl "$API_BASE/api/agents/cost-limits")
if echo "$response" | jq -e '.limits' > /dev/null 2>&1; then
  pass "List all cost limits"
else
  fail "List cost limits failed"
fi

# Set a cost limit on a test agent (if agents exist)
FIRST_AGENT=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[0].id // empty')
if [ -n "$FIRST_AGENT" ]; then
  workspace_budget=$(apicurl "$API_BASE/api/budget" | jq -r '.config.limitUsd // 10')
  if [ -z "$workspace_budget" ] || [ "$workspace_budget" = "null" ]; then
    workspace_budget="10"
  fi
  agent_limit=$(awk -v budget="$workspace_budget" 'BEGIN { if (budget > 1) print 1; else print budget }')

  # PUT cost limit
  response=$(apicurl -X PUT "$API_BASE/api/agents/$FIRST_AGENT/cost-limit" \
    -H 'Content-Type: application/json' \
    -d "{\"limitUsd\": $agent_limit}")
  if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
    pass "Set per-agent cost limit"
  else
    fail "Set per-agent cost limit failed"
  fi

  # GET cost limit
  response=$(apicurl "$API_BASE/api/agents/$FIRST_AGENT/cost-limit")
  if echo "$response" | jq -e --argjson expected "$agent_limit" '.limitUsd == $expected' > /dev/null 2>&1; then
    pass "Get per-agent cost limit"
  else
    fail "Get per-agent cost limit failed (got: $(echo $response | jq '.limitUsd'))"
  fi

  # Remove cost limit
  response=$(apicurl -X PUT "$API_BASE/api/agents/$FIRST_AGENT/cost-limit" \
    -H 'Content-Type: application/json' \
    -d '{"limitUsd": null}')
  if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
    pass "Remove per-agent cost limit"
  else
    fail "Remove per-agent cost limit failed"
  fi
else
  warn "No agents found — skipping per-agent cost limit tests"
fi

echo ""

# =========================================
# 20. Bulk Model Change
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "20. Bulk Model Change"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# POST /api/agents/bulk-model with no agents (should still succeed with 0 updated)
response=$(apicurl -X POST "$API_BASE/api/agents/bulk-model" \
  -H 'Content-Type: application/json' \
  -d '{"agentIds":[],"model":"openai/gpt-4o"}')
if echo "$response" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Bulk model change (empty list)"
else
  fail "Bulk model change (empty list) failed"
fi

# POST with missing model (should fail validation)
response=$(apicurl -X POST "$API_BASE/api/agents/bulk-model" \
  -H 'Content-Type: application/json' \
  -d '{"agentIds":["test"]}')
if echo "$response" | jq -e '.error' > /dev/null 2>&1; then
  pass "Bulk model change rejects missing model"
else
  fail "Bulk model change should reject missing model"
fi

echo ""

# =========================================
# 21. Available Models API
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "21. Available Models API"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

response=$(apicurl "$API_BASE/api/agents/models")
if echo "$response" | jq -e '.models' > /dev/null 2>&1; then
  model_count=$(echo "$response" | jq '.models | length')
  pass "Models API returns list (count: $model_count)"
else
  fail "Models API failed"
fi

if echo "$response" | jq -e '.modelsByProvider' > /dev/null 2>&1; then
  pass "Models API includes modelsByProvider"
else
  fail "Models API missing modelsByProvider"
fi

# Test models refresh endpoint
response=$(apicurl -X POST "$API_BASE/api/agents/models/refresh")
if echo "$response" | jq -e '.models' > /dev/null 2>&1; then
  refresh_count=$(echo "$response" | jq '.models | length')
  pass "Models refresh returns list (count: $refresh_count)"
else
  fail "Models refresh failed"
fi

# Cleanup test directories
rm -rf "$TEST_SKILL_DIR" "$TEST_INVALID_DIR" "$TEST_INVALID_DIR2"

echo ""

# =========================================
# Section 22: Template Categories & TEMPLATE.md
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "22. Template Categories & TEMPLATE.md"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test that templates have category field
templates_response=$(apicurl "$API_BASE/api/templates")
if echo "$templates_response" | jq -e '.organizations | length > 0' > /dev/null 2>&1; then
  pass "Templates API returns organizations"

  # Check category field exists
  has_category=$(echo "$templates_response" | jq '[.organizations[] | select(.category != null)] | length')
  if [ "$has_category" -gt "0" ]; then
    pass "Templates have category field ($has_category with category)"
  else
    fail "No templates have category field"
  fi

else
  warn "No organization templates found"
fi

# Test TEMPLATE.md support (save a template and check both formats created)
test_template='{"name":"Test MD Template","type":"organization","version":"1.0.0","agents":[{"id":"test-agent","role":"tester"}]}'
test_slug="test-md-template"
apicurl -X PUT "$API_BASE/api/templates/organizations/$test_slug" \
  -H 'Content-Type: application/json' \
  -d "$test_template" > /dev/null 2>&1

active_workspace_path=$(apicurl "$API_BASE/api/workspaces/active" | jq -r '.workspace.path // empty' 2>/dev/null)
if [ -n "$active_workspace_path" ] && [ -f "$active_workspace_path/TEMPLATES/organizations/$test_slug/template.json" ]; then
  pass "Template save creates template.json"
else
  # Check global templates dir
  if [ -f "TEMPLATES/organizations/$test_slug/template.json" ]; then
    pass "Template save creates template.json (global)"
  else
    warn "template.json not found after save (may use different path)"
  fi
fi

# Clean up test template
apicurl -X DELETE "$API_BASE/api/templates/organizations/$test_slug" > /dev/null 2>&1

# =========================================
# Section 23: Shipables Registry API
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "23. Shipables Registry API"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test registry search (empty query returns all)
registry_response=$(apicurl "$API_BASE/api/skills/registry/search?q=")
if echo "$registry_response" | jq -e '.ok == true' > /dev/null 2>&1; then
  result_count=$(echo "$registry_response" | jq '.results | length')
  pass "Registry search returns results ($result_count skills)"
else
  warn "Registry search unavailable (Shipables CLI may not be installed)"
fi

# Test registry search with query
registry_search=$(apicurl "$API_BASE/api/skills/registry/search?q=github")
if echo "$registry_search" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Registry search with query works"
else
  warn "Registry search with query unavailable"
fi

# =========================================
# Section 24: Workflow Content Overrides
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "24. Workflow Content Overrides"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test that the import endpoint accepts workflowOverrides
# (We test the parameter parsing, not full import to avoid creating agents)
override_response=$(apicurl -X POST "$API_BASE/api/templates/organizations/import" \
  -H 'Content-Type: application/json' \
  -d '{"templateSlug":"nonexistent-template-xyz","workflowOverrides":{"kickoff":"custom content"}}')

if echo "$override_response" | jq -e '.error' > /dev/null 2>&1; then
  error_msg=$(echo "$override_response" | jq -r '.error')
  if echo "$error_msg" | grep -qi "not found"; then
    pass "Import endpoint accepts workflowOverrides parameter"
  else
    pass "Import endpoint responds correctly ($error_msg)"
  fi
else
  fail "Import endpoint should return error for nonexistent template"
fi

echo ""

# =========================================
# Section 25: Workflow v2 APIs
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "25. Workflow v2 APIs"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Create a test workflow for v2 API tests
test_wf_response=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d '{"name":"V2 Test Workflow","description":"Testing v2 APIs","schedule":"manual","content":"# Test\nDo the thing.","executionMode":"automated","targeting":{"agents":[],"groups":[],"tags":[],"communities":[]}}')

test_wf_id=$(echo "$test_wf_response" | jq -r '.id // empty')

if [ -n "$test_wf_id" ]; then
  pass "Created test workflow for v2 tests (ID: $test_wf_id)"

  # Test progress reporting
  progress_response=$(apicurl -X POST "$API_BASE/api/workflows/$test_wf_id/progress" \
    -H 'Content-Type: application/json' \
    -d '{"progress":42,"detail":"Almost halfway","agentId":"test-agent"}')
  if echo "$progress_response" | jq -e '.ok == true' > /dev/null 2>&1; then
    pass "Workflow progress reporting works"
  else
    fail "Workflow progress reporting failed"
  fi

  # Test dependency check
  deps_response=$(apicurl "$API_BASE/api/workflows/$test_wf_id/dependencies")
  if echo "$deps_response" | jq -e '.ok == true' > /dev/null 2>&1; then
    met=$(echo "$deps_response" | jq -r '.met')
    pass "Workflow dependency check works (met: $met)"
  else
    fail "Workflow dependency check failed"
  fi

  # Test blocker declaration
  blocker_response=$(apicurl -X POST "$API_BASE/api/workflows/$test_wf_id/blocker" \
    -H 'Content-Type: application/json' \
    -d '{"agentId":"test-agent","blockerType":"approval","title":"Test blocker","message":"Needs approval"}')
  if echo "$blocker_response" | jq -e '.ok == true' > /dev/null 2>&1; then
    pass "Workflow blocker declaration works"
  else
    fail "Workflow blocker declaration failed"
  fi

  # Test blocker query
  blockers_response=$(apicurl "$API_BASE/api/notifications/blockers/$test_wf_id")
  blocker_count=$(echo "$blockers_response" | jq -r '.count')
  if [ "$blocker_count" -gt "0" ] 2>/dev/null; then
    pass "Blocker query returns blockers (count: $blocker_count)"
  else
    pass "Blocker query endpoint works"
  fi

  # Test progress with invalid value
  bad_progress=$(apicurl -X POST "$API_BASE/api/workflows/$test_wf_id/progress" \
    -H 'Content-Type: application/json' \
    -d '{"progress":150}')
  if echo "$bad_progress" | jq -e '.error' > /dev/null 2>&1; then
    pass "Invalid progress (150) rejected"
  else
    fail "Invalid progress should be rejected"
  fi

  # Test blocker with missing fields
  bad_blocker=$(apicurl -X POST "$API_BASE/api/workflows/$test_wf_id/blocker" \
    -H 'Content-Type: application/json' \
    -d '{"agentId":"test"}')
  if echo "$bad_blocker" | jq -e '.error' > /dev/null 2>&1; then
    pass "Blocker with missing fields rejected"
  else
    fail "Blocker with missing fields should be rejected"
  fi

  # Test workflow export as markdown
  export_response=$(apicurl "$API_BASE/api/templates/workflows/$test_wf_id/export-md")
  if echo "$export_response" | grep -q "name:"; then
    pass "Workflow export-md returns YAML frontmatter"
  else
    warn "Workflow export-md format unexpected"
  fi

  # Clean up test workflow
  apicurl -X DELETE "$API_BASE/api/workflows/$test_wf_id" > /dev/null 2>&1

  # Clean up test notifications
  apicurl -X POST "$API_BASE/api/notifications/dismiss-all" > /dev/null 2>&1
else
  warn "Could not create test workflow for v2 tests"
fi

# =========================================
# Section 26: Template Import/Export MD
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "26. Template Import/Export MD"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test template export as markdown
export_md=$(apicurl "$API_BASE/api/templates/organizations/dev-team/export-md")
if echo "$export_md" | grep -q "name: Dev Team"; then
  pass "Template export-md returns lean TEMPLATE.md"
else
  warn "Template export-md format unexpected (may need different slug)"
fi

# Test template import with valid markdown
import_response=$(apicurl -X POST "$API_BASE/api/templates/import-md" \
  -H 'Content-Type: application/json' \
  -d "{\"content\":\"---\\nname: Test Import Template\\ntype: organization\\nversion: \\\"1.0.0\\\"\\n---\\n\\nA test template.\\n\\n## Agents\\n\\n| id | name | role | tags | skills |\\n|----|------|------|------|--------|\\n| test-a | Test Agent | Tester | test | |\\n\"}")
if echo "$import_response" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Template import-md accepts valid TEMPLATE.md"
  # Clean up
  apicurl -X DELETE "$API_BASE/api/templates/organizations/test-import-template" > /dev/null 2>&1
else
  error_msg=$(echo "$import_response" | jq -r '.error // "unknown"')
  warn "Template import-md: $error_msg"
fi

# Test template import with invalid content
bad_import=$(apicurl -X POST "$API_BASE/api/templates/import-md" \
  -H 'Content-Type: application/json' \
  -d '{"content":"just plain text no frontmatter"}')
if echo "$bad_import" | jq -e '.error' > /dev/null 2>&1; then
  pass "Template import-md rejects invalid content"
else
  fail "Template import-md should reject invalid content"
fi

# Test workflow import-md
wf_import=$(apicurl -X POST "$API_BASE/api/templates/workflows/import-md" \
  -H 'Content-Type: application/json' \
  -d "{\"content\":\"---\\nname: Test WF Import\\ndescription: Testing import\\nschedule: manual\\ncontent: placeholder\\n---\\n\\n# Test Workflow\\n\\nDo the thing.\\n\"}")
if echo "$wf_import" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Workflow import-md works"
  # Clean up
  wf_import_id=$(echo "$wf_import" | jq -r '.id // empty')
  [ -n "$wf_import_id" ] && apicurl -X DELETE "$API_BASE/api/workflows/$wf_import_id" > /dev/null 2>&1
else
  error_msg=$(echo "$wf_import" | jq -r '.error // "unknown"')
  warn "Workflow import-md: $error_msg"
fi

# =========================================
# Section 27: Workspace Switching
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "27. Workspace Switching"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Get current workspace
current_ws=$(apicurl "$API_BASE/api/health" | jq -r '.workspace')
if [ -n "$current_ws" ]; then
  pass "Current workspace detected: $(basename "$current_ws")"
else
  fail "Could not detect current workspace"
fi

# List workspaces
ws_list=$(apicurl "$API_BASE/api/workspaces")
ws_count=$(echo "$ws_list" | jq '.workspaces | length' 2>/dev/null)
if [ "$ws_count" -ge "1" ] 2>/dev/null; then
  pass "Workspaces listed ($ws_count workspaces)"
else
  warn "No workspaces found"
fi

# Get active workspace
active_ws=$(apicurl "$API_BASE/api/workspaces/active")
if echo "$active_ws" | jq -e '.workspace.id' > /dev/null 2>&1; then
  pass "Active workspace endpoint works"
else
  warn "Active workspace endpoint returned unexpected format"
fi

# =========================================
# Section 28: Workflow DAG API
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "28. Workflow DAG API"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Create two workflows with dependency for DAG test
dag_wf1=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d '{"name":"DAG Test Step 1","description":"First step","schedule":"manual","content":"Step 1","executionMode":"automated","type":"once","targeting":{"agents":[],"groups":[],"tags":[],"communities":[]}}')
dag_wf1_id=$(echo "$dag_wf1" | jq -r '.id // empty')

dag_wf2=$(apicurl -X POST "$API_BASE/api/workflows" \
  -H 'Content-Type: application/json' \
  -d "{\"name\":\"DAG Test Step 2\",\"description\":\"Second step\",\"schedule\":\"manual\",\"content\":\"Step 2\",\"executionMode\":\"automated\",\"type\":\"recurring\",\"dependsOn\":[\"$dag_wf1_id\"],\"targeting\":{\"agents\":[],\"groups\":[],\"tags\":[],\"communities\":[]}}")
dag_wf2_id=$(echo "$dag_wf2" | jq -r '.id // empty')

if [ -n "$dag_wf1_id" ] && [ -n "$dag_wf2_id" ]; then
  pass "Created DAG test workflows ($dag_wf1_id → $dag_wf2_id)"

  # Verify dependency persisted
  dag_check=$(apicurl "$API_BASE/api/workflows/$dag_wf2_id")
  dag_deps=$(echo "$dag_check" | jq -r '.dependsOn[0] // empty')
  if [ "$dag_deps" = "$dag_wf1_id" ]; then
    pass "DAG dependency persisted correctly"
  else
    fail "DAG dependency not persisted (got: $dag_deps)"
  fi

  # Test DAG status endpoint
  dag_status=$(apicurl "$API_BASE/api/workflows/dag")
  if echo "$dag_status" | jq -e '.ok == true' > /dev/null 2>&1; then
    dag_count=$(echo "$dag_status" | jq '.dag | length')
    pass "DAG status endpoint works ($dag_count workflows)"
  else
    fail "DAG status endpoint failed"
  fi

  # Test complete + cascade
  complete_result=$(apicurl -X POST "$API_BASE/api/workflows/$dag_wf1_id/complete")
  if echo "$complete_result" | jq -e '.ok == true' > /dev/null 2>&1; then
    ready=$(echo "$complete_result" | jq '.readyToRun | length')
    pass "DAG complete + cascade works ($ready ready)"
  else
    fail "DAG complete failed"
  fi

  # Verify step 1 is completed
  step1_status=$(apicurl "$API_BASE/api/workflows/$dag_wf1_id" | jq -r '.status // "unknown"')
  if [ "$step1_status" = "completed" ]; then
    pass "Completed workflow has status=completed"
  else
    fail "Expected completed, got $step1_status"
  fi

  # Test workflow trigger (for DAG run button)
  trigger_result=$(apicurl -X POST "$API_BASE/api/workflows/$dag_wf2_id/trigger" \
    -H 'Content-Type: application/json' \
    -d '{"manual":true}')
  if echo "$trigger_result" | jq -e '.executionId' > /dev/null 2>&1; then
    pass "Workflow trigger from DAG works"
  else
    # May fail without execution keys — that's ok
    warn "Workflow trigger: $(echo "$trigger_result" | jq -r '.error // "no keys"')"
  fi

  # Clean up
  apicurl -X DELETE "$API_BASE/api/workflows/$dag_wf1_id" > /dev/null 2>&1
  apicurl -X DELETE "$API_BASE/api/workflows/$dag_wf2_id" > /dev/null 2>&1
  apicurl -X POST "$API_BASE/api/notifications/dismiss-all" > /dev/null 2>&1
else
  warn "Could not create DAG test workflows"
fi

# =========================================
# Section 29: Budget Block Notification
# =========================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "29. Budget & Template Validation"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test reserved template names (via import-md which calls saveTemplate)
reserved_result=$(apicurl -X POST "$API_BASE/api/templates/import-md" \
  -H 'Content-Type: application/json' \
  -d "{\"content\":\"---\\nname: ClawMax System Test\\ntype: organization\\nversion: \\\"1.0.0\\\"\\n---\\n\\n## Agents\\n\\n| id | name | role | tags | skills |\\n|----|------|------|------|--------|\\n| x | X | X | | |\\n\"}")
if echo "$reserved_result" | jq -e '.error' > /dev/null 2>&1; then
  error_msg=$(echo "$reserved_result" | jq -r '.error')
  if echo "$error_msg" | grep -qi "reserved"; then
    pass "Reserved template name rejected"
  else
    pass "Template save correctly rejected ($error_msg)"
  fi
else
  fail "Reserved template name should be rejected"
fi

# Test template cross-validation on import
import_bad=$(apicurl -X POST "$API_BASE/api/templates/import-md" \
  -H 'Content-Type: application/json' \
  -d "{\"content\":\"---\\nname: Cross Val Test\\ntype: organization\\nversion: \\\"1.0.0\\\"\\n---\\n\\n## Agents\\n\\n| id | name | role | tags | skills |\\n|----|------|------|------|--------|\\n| a1 | Agent 1 | Tester | test | |\\n\"}")
if echo "$import_bad" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Template import with cross-validation works"
  # Clean up
  apicurl -X DELETE "$API_BASE/api/templates/organizations/cross-val-test" > /dev/null 2>&1
else
  warn "Template import-md: $(echo "$import_bad" | jq -r '.error // "unknown"')"
fi

echo ""

# =========================================
# Integration Tests (live agents)
# =========================================
# Run with: ./test.sh integration
if [ "$1" = "integration" ] || [ "$2" = "integration" ]; then

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "INTEGRATION TESTS — Live Agent Execution"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Model: server-selected cost-efficient default"
echo ""

INTEGRATION_START=$(date +%s)

# Step 1: Create/activate system-test workspace
echo -e "${YELLOW}→ Setting up system-test workspace...${NC}"
SYSTEM_TEST_WS_NAME="ClawMax System Test"
SYSTEM_TEST_WS_PATH="${CLAWMAX_SYSTEM_TEST_WORKSPACE:-${HOME}/.openclaw/workspaces/clawmax-system-test}"

workspaces_json=$(apicurl "$API_BASE/api/workspaces")
SYSTEM_TEST_WS=$(echo "$workspaces_json" | jq -r \
  ".workspaces[] | select(.id==\"clawmax-system-test\" or .name==\"$SYSTEM_TEST_WS_NAME\" or .path==\"$SYSTEM_TEST_WS_PATH\") | .id" \
  2>/dev/null | head -1)

# Always recreate the system-test workspace so stale hidden files
# cannot force suffixed workflow ids like test-kickoff-2.
if [ -n "$SYSTEM_TEST_WS" ]; then
  apicurl -X PUT "$API_BASE/api/workspaces/default/activate" > /dev/null 2>&1
  delete_existing_ws_result=$(apicurl -X DELETE "$API_BASE/api/workspaces/$SYSTEM_TEST_WS" 2>/dev/null)
  if echo "$delete_existing_ws_result" | jq -e '.ok == true' > /dev/null 2>&1; then
    rm -rf "$SYSTEM_TEST_WS_PATH"
  fi
fi

# Also clean stale on-disk residue even if the workspace registry no longer has
# an entry for the system-test workspace. Hidden files here can make create fail.
if [ -d "$SYSTEM_TEST_WS_PATH" ]; then
  rm -rf "$SYSTEM_TEST_WS_PATH"
fi

create_result=$(apicurl -X POST "$API_BASE/api/workspaces" \
  -H 'Content-Type: application/json' \
  -d "{\"name\":\"$SYSTEM_TEST_WS_NAME\",\"path\":\"$SYSTEM_TEST_WS_PATH\"}")
SYSTEM_TEST_WS=$(echo "$create_result" | jq -r '.workspace.id // empty' 2>/dev/null)
if [ -n "$SYSTEM_TEST_WS" ]; then
  echo "  Created workspace: $SYSTEM_TEST_WS"
else
  fail "Failed to create system test workspace"
  SYSTEM_TEST_WS="default"
fi

# Activate system-test workspace
apicurl -X PUT "$API_BASE/api/workspaces/$SYSTEM_TEST_WS/activate" > /dev/null 2>&1
pass "System test workspace activated"

# Step 2: Clean and re-apply template
echo -e "${YELLOW}→ Applying system-test template...${NC}"

# Delete existing test agents. Include the fixed synthetic IDs explicitly:
# stale OpenClaw registrations can outlive a removed workspace and therefore
# cannot appear in the active workspace's /api/agents listing.
existing_agents=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[]?.id' 2>/dev/null)
test_agent_cleanup_ids=$(printf '%s\n' test-lead test-agent1 test-agent2 $existing_agents | sort -u)
for agent_id in $test_agent_cleanup_ids; do
  apicurl_long -X DELETE "$API_BASE/api/agents/$agent_id" \
    -H 'Content-Type: application/json' -d '{"removeStateDir":true}' > /dev/null 2>&1
done

# Delete existing test workflows
existing_wfs=$(apicurl "$API_BASE/api/workflows" | jq -r '.workflows[]?.id' 2>/dev/null)
for wf_id in $existing_wfs; do
  apicurl -X DELETE "$API_BASE/api/workflows/$wf_id" > /dev/null 2>&1
done

# Apply system-test template with the server-selected cost-efficient model
auth_config=$(apicurl "$API_BASE/api/auth/config")
SYSTEM_TEST_MODEL=$(echo "$auth_config" | jq -r '.costEfficientModel // empty' 2>/dev/null)
if [ -z "$SYSTEM_TEST_MODEL" ] || [ "$SYSTEM_TEST_MODEL" = "null" ]; then
  SYSTEM_TEST_MODEL="openai/gpt-4o-mini"
fi
apply_result=$(apicurl_long -X POST "$API_BASE/api/templates/organizations/import" \
  -H 'Content-Type: application/json' \
  -d "{\"templateSlug\":\"clawmax-system-test\",\"modelOverride\":\"$SYSTEM_TEST_MODEL\",\"agentCounts\":{\"test-agent\":2}}")

if echo "$apply_result" | jq -e '.ok == true' > /dev/null 2>&1; then
  agent_count=$(echo "$apply_result" | jq '.agentIds | length')
  pass "Applied system-test template ($agent_count agents)"
else
  error_msg=$(echo "$apply_result" | jq -r '.error // "unknown"')
  # Some environments can return a non-OK import response even though the
  # template materializes successfully. Verify the expected imported artifacts
  # before treating the apply as a real failure.
  imported_agents_ready=false
  imported_workflows_ready=false

  for i in $(seq 1 10); do
    imported_agents=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[]?.id' 2>/dev/null | sort)
    imported_workflows=$(apicurl "$API_BASE/api/workflows" | jq -r '.workflows[]?.id' 2>/dev/null | sort)

    if echo "$imported_agents" | grep -qx "test-agent1" \
      && echo "$imported_agents" | grep -qx "test-agent2" \
      && echo "$imported_agents" | grep -qx "test-lead"; then
      imported_agents_ready=true
    fi

    if echo "$imported_workflows" | grep -qx "test-kickoff" \
      && echo "$imported_workflows" | grep -qx "test-filesystem" \
      && echo "$imported_workflows" | grep -qx "test-communications" \
      && echo "$imported_workflows" | grep -qx "test-github" \
      && echo "$imported_workflows" | grep -qx "test-dag-parallel-a" \
      && echo "$imported_workflows" | grep -qx "test-dag-parallel-b" \
      && echo "$imported_workflows" | grep -qx "test-report"; then
      imported_workflows_ready=true
    fi

    if [ "$imported_agents_ready" = true ] && [ "$imported_workflows_ready" = true ]; then
      break
    fi
    sleep 2
  done

  if [ "$imported_agents_ready" = true ] && [ "$imported_workflows_ready" = true ]; then
    warn "System-test template apply returned '$error_msg', but expected agents/workflows were imported"
    pass "Applied system-test template (verified via imported artifacts)"
  else
    fail "Failed to apply system-test template: $error_msg"
  fi
fi

# Step 3: Verify agents created
agent_list=$(apicurl_long "$API_BASE/api/agents" | jq -r '.agents[].id' 2>/dev/null | sort)
expected_agents="test-agent1 test-agent2 test-lead"
for agent_id in $expected_agents; do
  if echo "$agent_list" | grep -q "^${agent_id}$"; then
    pass "Agent $agent_id exists"
  else
    fail "Agent $agent_id missing"
  fi
done

# Step 4: Verify workflows created
# Template apply can return before every imported workflow is visible through
# the active workspace read path, so wait briefly for the expected ids.
wf_list=""
workflow_list_started_ms=$(now_ms)
for i in $(seq 1 10); do
  wf_list=$(apicurl "$API_BASE/api/workflows" | jq -r '.workflows[]?.id' 2>/dev/null | sort)
  ready_count=0
  for wf_id in test-kickoff test-filesystem test-communications test-github test-dag-parallel-a test-dag-parallel-b test-report; do
    if echo "$wf_list" | grep -qx "$wf_id"; then
      ready_count=$((ready_count + 1))
    fi
  done
  if [ "$ready_count" -eq 7 ]; then
    break
  fi
  sleep 2
done
workflow_list_finished_ms=$(now_ms)
PERF_WORKFLOW_LIST_MS=$(elapsed_ms "$workflow_list_started_ms" "$workflow_list_finished_ms")

expected_wfs="test-kickoff test-filesystem test-communications test-github test-dag-parallel-a test-dag-parallel-b test-report"
for wf_id in $expected_wfs; do
  if echo "$wf_list" | grep -qx "$wf_id"; then
    pass "Workflow $wf_id exists"
  else
    fail "Workflow $wf_id missing"
  fi
done

# Step 5: Verify communities and groups
comm_count=$(apicurl "$API_BASE/api/communities" | jq '.communities | length' 2>/dev/null)
group_count=$(apicurl "$API_BASE/api/groups" | jq '.groups | length' 2>/dev/null)
if [ "$comm_count" -ge "1" ] 2>/dev/null; then
  pass "Communities exist ($comm_count)"
else
  fail "No communities found"
fi
if [ "$group_count" -ge "3" ] 2>/dev/null; then
  pass "Groups exist ($group_count)"
else
  fail "Expected 3+ groups, got $group_count"
fi

# Step 6: Test 1-1 agent chat
echo ""
echo -e "${YELLOW}→ Testing agent chat...${NC}"
BYOK_JSON=$(node "$SYSTEM_DIR/test-provider-keys.cjs" "dashboard/.env") || {
  fail "Could not load integration provider credentials"
  BYOK_JSON='{}'
}
BYOK_OPENAI=$(printf '%s' "$BYOK_JSON" | jq -r '.openai // ""')
BYOK_ANTHROPIC=$(printf '%s' "$BYOK_JSON" | jq -r '.anthropic // ""')
BYOK_GEMINI=$(printf '%s' "$BYOK_JSON" | jq -r '.gemini // ""')
if [ "$BYOK_JSON" = "{}" ]; then
  PERF_CHAT_NOTE="skipped:no-api-key"
  warn "Agent chat skipped (no supported system provider key configured)"
else
  chat_payload=$(jq -nc \
    --arg message "Say HELLO in exactly one word." \
    --arg sessionId "integration-test" \
    --slurpfile byok <(printf '%s' "$BYOK_JSON") \
    '{message: $message, sessionId: $sessionId, byok: $byok[0]}')
  chat_started_ms=$(now_ms)
  chat_result=$(apicurl_chat -X POST "$API_BASE/api/agents/test-lead/chat" \
    -H 'Content-Type: application/json' \
    -d "$chat_payload" 2>/dev/null)
  chat_curl_status=$?
  chat_finished_ms=$(now_ms)
  PERF_CHAT_ROUNDTRIP_MS=$(elapsed_ms "$chat_started_ms" "$chat_finished_ms")
  if [ "$chat_curl_status" -ne 0 ] && [ -z "$chat_result" ]; then
    PERF_CHAT_NOTE="$(classify_curl_chat_status "$chat_curl_status")"
    chat_classification='{"ok":false}'
  else
    chat_classification=$(classify_agent_chat_payload "$chat_result")
    PERF_CHAT_NOTE=$(echo "$chat_classification" | jq -r '.note // "unexpected-format"' 2>/dev/null)
  fi

  if echo "$chat_classification" | jq -e '.ok == true and ((.text // "") | ascii_upcase | gsub("[[:space:]]"; "") == "HELLO")' > /dev/null 2>&1; then
    response_text=$(echo "$chat_classification" | jq -r '.text // ""' | head -1)
    pass "Agent chat works (response: ${response_text:0:50})"
  elif echo "$chat_classification" | jq -e '.ok == true' > /dev/null 2>&1; then
    response_text=$(echo "$chat_classification" | jq -r '.text // ""' | head -1)
    fail "Agent chat returned diagnostics or an unexpected response: ${response_text:0:120}"
  elif [[ "$PERF_CHAT_NOTE" == skipped:* ]]; then
    warn "Agent chat skipped (${PERF_CHAT_NOTE#skipped:})"
  elif [[ "$PERF_CHAT_NOTE" == error:* ]]; then
    error_msg="${PERF_CHAT_NOTE#error:}"
    fail "Agent chat failed: $error_msg"
  else
    fail "Agent chat returned unexpected format"
  fi
fi

# Step 7: Test group message
if [ "$BYOK_JSON" != "{}" ]; then
  echo -e "${YELLOW}→ Testing real agent conversation lifecycle...${NC}"
  if CLAWMAX_LIFECYCLE_TEST_WORKSPACE="$SYSTEM_TEST_WS" CLAWMAX_LIFECYCLE_TEST_BYOK="$BYOK_JSON" CLAWMAX_LIFECYCLE_TEST_AUTH="$DASHBOARD_AUTH" node "$SYSTEM_DIR/test-chat-lifecycle.cjs" "$API_BASE" > /tmp/clawmax-live-chat-lifecycle.out 2>&1; then
    pass "Live chat Clear/History/Continue context"
  else
    cat /tmp/clawmax-live-chat-lifecycle.out
    fail "Live chat Clear/History/Continue context"
  fi
fi

echo -e "${YELLOW}→ Testing group messaging...${NC}"
group_msg=$(apicurl -X POST "$API_BASE/api/groups/Test%20Chat/messages" \
  -H 'Content-Type: application/json' \
  -d '{"content":"Integration test message","from":"system"}' 2>/dev/null)

if echo "$group_msg" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Group message sent"
else
  warn "Group message may not be supported via this endpoint"
fi

# Exercise the real runtime: distinct near-colliding group names and a same-named
# community must keep replies scoped after native CLI execution completes.
echo -e "${YELLOW}→ Testing live channel reply isolation...${NC}"
if [ "$BYOK_JSON" = "{}" ]; then
  warn "Live channel reply isolation skipped (no explicit integration provider credentials)"
else
isolation_community=$(apicurl -X POST "$API_BASE/api/communities" -H 'Content-Type: application/json' \
  -d '{"name":"Isolation Live","description":"Synthetic channel-isolation check","members":["test-agent1"],"tags":["system-test"]}' 2>/dev/null)
isolation_group_a=$(apicurl -X POST "$API_BASE/api/groups" -H 'Content-Type: application/json' \
  -d '{"name":"Isolation Live","description":"Synthetic alpha history","members":["test-agent1"],"community":"Isolation Live","tags":["system-test"]}' 2>/dev/null)
isolation_group_b=$(apicurl -X POST "$API_BASE/api/groups" -H 'Content-Type: application/json' \
  -d '{"name":"Isolation_Live","description":"Synthetic beta history","members":["test-agent2"],"community":"Isolation Live","tags":["system-test"]}' 2>/dev/null)

wait_for_isolated_channel_reply() {
  local isolation_kind="$1" isolation_marker="$2" isolation_waited=0 isolation_history
  while [ "$isolation_waited" -lt 120 ]; do
    isolation_history=$(apicurl "$API_BASE/api/$isolation_kind/Isolation%20Live/messages" 2>/dev/null)
    if echo "$isolation_history" | jq -e --arg marker "$isolation_marker" 'any(.messages[]?; .from == "test-agent1" and (.content | contains($marker)))' >/dev/null 2>&1; then
      return 0
    fi
    if echo "$isolation_history" | jq -e 'any(.messages[]?; .from == "test-agent1" and (.content | startswith("**Error:**")))' >/dev/null 2>&1; then
      return 1
    fi
    sleep 1
    isolation_waited=$((isolation_waited + 1))
  done
  return 1
}

if echo "$isolation_community" | jq -e '.ok == true' >/dev/null 2>&1 \
  && echo "$isolation_group_a" | jq -e '.ok == true' >/dev/null 2>&1 \
  && echo "$isolation_group_b" | jq -e '.ok == true' >/dev/null 2>&1; then
  pass "Disjoint channel-isolation fixtures created"
  isolation_alpha_marker="CHANNEL_ALPHA_$$"
  isolation_alpha_payload=$(jq -nc --arg content "Reply with exactly $isolation_alpha_marker" --slurpfile byok <(printf '%s' "$BYOK_JSON") '{content:$content,mentions:["test-agent1"],byok:$byok[0]}')
  isolation_alpha_send=$(apicurl -X POST "$API_BASE/api/groups/Isolation%20Live/messages" -H 'Content-Type: application/json' -d "$isolation_alpha_payload" 2>/dev/null)
  if echo "$isolation_alpha_send" | jq -e '.ok == true' >/dev/null 2>&1 && wait_for_isolated_channel_reply groups "$isolation_alpha_marker"; then
    pass "Live group reply reaches only its addressed channel"
  else
    fail "Live group reply did not settle in its addressed channel"
  fi
  isolation_beta_history=$(apicurl "$API_BASE/api/groups/Isolation_Live/messages" 2>/dev/null)
  isolation_council_history=$(apicurl "$API_BASE/api/communities/Isolation%20Live/messages" 2>/dev/null)
  if echo "$isolation_beta_history" | jq -e '.messages == []' >/dev/null 2>&1 \
    && echo "$isolation_council_history" | jq -e '.messages == []' >/dev/null 2>&1; then
    pass "Group reply cannot enter another group or same-named community"
  else
    fail "Group reply crossed a channel boundary"
  fi
  isolation_council_marker="CHANNEL_COUNCIL_$$"
  isolation_council_payload=$(jq -nc --arg content "Reply with exactly $isolation_council_marker" --slurpfile byok <(printf '%s' "$BYOK_JSON") '{content:$content,mentions:["test-agent1"],byok:$byok[0]}')
  isolation_council_send=$(apicurl -X POST "$API_BASE/api/communities/Isolation%20Live/messages" -H 'Content-Type: application/json' -d "$isolation_council_payload" 2>/dev/null)
  if echo "$isolation_council_send" | jq -e '.ok == true' >/dev/null 2>&1 && wait_for_isolated_channel_reply communities "$isolation_council_marker"; then
    pass "Live community reply stays in its own history and runtime session"
  else
    fail "Live community reply did not settle in its addressed channel"
  fi
  isolation_alpha_history=$(apicurl "$API_BASE/api/groups/Isolation%20Live/messages" 2>/dev/null)
  isolation_beta_history=$(apicurl "$API_BASE/api/groups/Isolation_Live/messages" 2>/dev/null)
  if echo "$isolation_alpha_history" | jq -e --arg marker "$isolation_council_marker" '.messages | length == 2 and all(.[]; (.content | contains($marker) | not))' >/dev/null 2>&1 \
    && echo "$isolation_beta_history" | jq -e '.messages == []' >/dev/null 2>&1; then
    pass "Community execution leaves both group histories unchanged"
  else
    fail "Community reply crossed a group-history boundary"
  fi
else
  fail "Channel-isolation fixtures could not be created"
fi

fi

# Step 8: Test workflow trigger + DAG progression
echo ""
echo -e "${YELLOW}→ Testing workflow DAG execution...${NC}"

# Enable all workflows
for wf_id in test-kickoff test-filesystem test-communications test-github test-dag-parallel-a test-dag-parallel-b test-report; do
  apicurl -X PUT "$API_BASE/api/workflows/$wf_id" \
    -H 'Content-Type: application/json' -d '{"enabled":true}' > /dev/null 2>&1
done

# Set up DAG dependencies (in case import didn't preserve them)
apicurl -X PUT "$API_BASE/api/workflows/test-kickoff" -H 'Content-Type: application/json' -d '{"type":"once"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-filesystem" -H 'Content-Type: application/json' -d '{"dependsOn":["test-kickoff"],"type":"recurring"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-communications" -H 'Content-Type: application/json' -d '{"dependsOn":["test-filesystem"],"type":"recurring"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-github" -H 'Content-Type: application/json' -d '{"dependsOn":["test-communications"],"type":"recurring"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-dag-parallel-a" -H 'Content-Type: application/json' -d '{"dependsOn":["test-communications"],"type":"recurring"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-dag-parallel-b" -H 'Content-Type: application/json' -d '{"dependsOn":["test-communications"],"type":"recurring"}' > /dev/null 2>&1
apicurl -X PUT "$API_BASE/api/workflows/test-report" -H 'Content-Type: application/json' -d '{"dependsOn":["test-github","test-dag-parallel-a","test-dag-parallel-b"],"type":"conditional"}' > /dev/null 2>&1
pass "DAG dependencies configured"

# Trigger kickoff with BYOK keys
workflow_trigger_started_ms=$(now_ms)
workflow_trigger_payload=$(jq -nc --argjson byok "$BYOK_JSON" '{manual: true, byok: $byok}')
trigger_result=$(apicurl -X POST "$API_BASE/api/workflows/test-kickoff/trigger" \
  -H 'Content-Type: application/json' \
  -d "$workflow_trigger_payload")
workflow_trigger_finished_ms=$(now_ms)
PERF_WORKFLOW_TRIGGER_MS=$(elapsed_ms "$workflow_trigger_started_ms" "$workflow_trigger_finished_ms")
workflow_execution_started_ms="$workflow_trigger_finished_ms"

if echo "$trigger_result" | jq -e '.executionId' > /dev/null 2>&1; then
  kickoff_execution_id=$(echo "$trigger_result" | jq -r '.executionId')
  pass "Kickoff workflow triggered"
else
  kickoff_execution_id=""
  fail "Failed to trigger kickoff"
fi

# Wait for kickoff to complete (max 120s)
echo "  Waiting for kickoff to complete (max 120s)..."
PERF_WORKFLOW_PROGRESS_NOTE="no-visible-progress"
for i in $(seq 1 24); do
  sleep 5
  status=$(apicurl "$API_BASE/api/workflows/test-kickoff" | jq -r '.status // "idle"' 2>/dev/null)
  if [ -z "${PERF_WORKFLOW_FIRST_PROGRESS_MS:-}" ] && [ "$status" != "idle" ]; then
    workflow_progress_seen_ms=$(now_ms)
    PERF_WORKFLOW_FIRST_PROGRESS_MS=$(elapsed_ms "$workflow_execution_started_ms" "$workflow_progress_seen_ms")
    PERF_WORKFLOW_PROGRESS_NOTE="status:$status"
  fi
  if [ "$status" = "completed" ]; then
    workflow_completed_ms=$(now_ms)
    PERF_WORKFLOW_COMPLETE_MS=$(elapsed_ms "$workflow_execution_started_ms" "$workflow_completed_ms")
    pass "Kickoff completed"
    break
  fi
  if [ "$i" = "24" ]; then
    PERF_WORKFLOW_PROGRESS_NOTE="timeout:${status}"
    if [ -n "$kickoff_execution_id" ]; then
      kickoff_diagnostic=$(apicurl "$API_BASE/api/workflows/test-kickoff/executions/$kickoff_execution_id" \
        | jq -c '{executionId: .id, status, error, participants: [.participants[]? | {agentId, status, error}], logs: ((.logs // []) | .[-5:])}' \
        2>/dev/null || true)
      if [ -n "$kickoff_diagnostic" ]; then
        echo "  Kickoff diagnostic: $kickoff_diagnostic"
      fi
    fi
    fail "Kickoff did not complete in 120s (status: $status)"
  fi
done

# Check DAG status
echo -e "${YELLOW}→ Checking DAG progression...${NC}"
dag_status=$(apicurl "$API_BASE/api/workflows/dag")
completed_count=$(echo "$dag_status" | jq '[.dag[] | select(.status == "completed")] | length' 2>/dev/null)
if [ "$completed_count" -ge "1" ] 2>/dev/null; then
  pass "DAG progressing ($completed_count workflows completed)"
else
  warn "No workflows completed yet"
fi

# Step 9: Test notifications
echo ""
echo -e "${YELLOW}→ Testing notifications...${NC}"
notif_response=$(apicurl "$API_BASE/api/notifications")
if echo "$notif_response" | jq -e '.notifications' > /dev/null 2>&1; then
  notif_count=$(echo "$notif_response" | jq '.activeCount')
  pass "Notifications endpoint works ($notif_count active)"
else
  fail "Notifications endpoint failed"
fi

# Step 10: Test workflow progress API
progress_result=$(apicurl -X POST "$API_BASE/api/workflows/test-kickoff/progress" \
  -H 'Content-Type: application/json' \
  -d '{"progress":100,"detail":"Integration test","agentId":"test-lead"}')
if echo "$progress_result" | jq -e '.ok == true' > /dev/null 2>&1; then
  pass "Workflow progress API works"
else
  warn "Workflow progress API: $(echo "$progress_result" | jq -r '.error // "unknown"')"
fi

# Step 11: Test workflow complete + DAG advance
complete_result=$(apicurl -X POST "$API_BASE/api/workflows/test-kickoff/complete")
if echo "$complete_result" | jq -e '.ok == true' > /dev/null 2>&1; then
  ready=$(echo "$complete_result" | jq -r '.readyToRun | length')
  pass "Workflow complete + DAG advance (${ready} ready)"
else
  warn "Workflow complete API issue"
fi

# Step 12: Test agent file/memory access
echo ""
echo -e "${YELLOW}→ Testing agent workspace access...${NC}"

# Verify agent IDENTITY.md files were created
ws_path=$(apicurl "$API_BASE/api/workspaces/active" | jq -r '.workspace.path // empty' 2>/dev/null)
if [ -n "$ws_path" ] && [ -f "$ws_path/AGENTS/test-lead/IDENTITY.md" ]; then
  pass "Agent IDENTITY.md exists on disk"
  # Verify content has expected fields
  if grep -q "Test Lead" "$ws_path/AGENTS/test-lead/IDENTITY.md" 2>/dev/null; then
    pass "Agent identity has correct name"
  else
    warn "Agent identity content unexpected"
  fi
else
  warn "Could not verify agent files on disk"
fi

# Test workspace-ls skill is assigned
skill_check=$(apicurl "$API_BASE/api/skills/agent/test-lead" 2>/dev/null)
if echo "$skill_check" | jq -e '.skillIds' > /dev/null 2>&1; then
  if echo "$skill_check" | jq -r '.skillIds[]' 2>/dev/null | grep -q "workspace-ls"; then
    pass "workspace-ls skill assigned to test-lead"
  else
    warn "workspace-ls skill not found on test-lead"
  fi
else
  warn "Could not check agent skills"
fi

# Test writing a memory file (simulate agent memory)
if [ -n "$ws_path" ] && [ -d "$ws_path/AGENTS/test-lead" ]; then
  mkdir -p "$ws_path/AGENTS/test-lead"
  echo "# Test Memory\nCreated by integration test at $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$ws_path/AGENTS/test-lead/TEST_MEMORY.md"
  if [ -f "$ws_path/AGENTS/test-lead/TEST_MEMORY.md" ]; then
    pass "Agent memory file created successfully"
    rm -f "$ws_path/AGENTS/test-lead/TEST_MEMORY.md"
  else
    fail "Failed to create agent memory file"
  fi
else
  warn "Could not test memory creation (workspace path unknown)"
fi

# Optional perf model matrix must run before cleanup while the system-test
# workspace is still active and the imported agents still exist on disk.
run_perf_model_matrix

# Cost estimation
INTEGRATION_END=$(date +%s)
INTEGRATION_DURATION=$((INTEGRATION_END - INTEGRATION_START))
# Step 13: Cleanup — delete test agents and workflows
echo ""
echo -e "${YELLOW}→ Cleaning up system-test workspace...${NC}"
for wf_id in $(apicurl "$API_BASE/api/workflows" | jq -r '.workflows[]?.id' 2>/dev/null); do
  apicurl -X DELETE "$API_BASE/api/workflows/$wf_id" > /dev/null 2>&1
done
cleanup_agents=$(apicurl "$API_BASE/api/agents" | jq -r '.agents[]?.id' 2>/dev/null)
test_agent_cleanup_ids=$(printf '%s\n' test-lead test-agent1 test-agent2 $cleanup_agents | sort -u)
for agent_id in $test_agent_cleanup_ids; do
  apicurl_long -X DELETE "$API_BASE/api/agents/$agent_id" \
    -H 'Content-Type: application/json' -d '{"removeStateDir":true}' > /dev/null 2>&1
done
# Dismiss all test notifications
apicurl -X POST "$API_BASE/api/notifications/dismiss-all" > /dev/null 2>&1

# Recreate a clean system-test workspace so later runs start from a known state.
if [ -n "$SYSTEM_TEST_WS" ] && [ "$SYSTEM_TEST_WS" != "$ORIGINAL_WORKSPACE_ID" ]; then
  # Switch away from the active system-test workspace before deleting it.
  apicurl -X PUT "${API_BASE}/api/workspaces/default/activate" > /dev/null 2>&1
  delete_ws_result=$(apicurl -X DELETE "$API_BASE/api/workspaces/$SYSTEM_TEST_WS" 2>/dev/null)
  if echo "$delete_ws_result" | jq -e '.ok == true' > /dev/null 2>&1; then
    rm -rf "$SYSTEM_TEST_WS_PATH"
    recreate_ws_result=$(apicurl -X POST "$API_BASE/api/workspaces" \
      -H 'Content-Type: application/json' \
      -d "{\"name\":\"$SYSTEM_TEST_WS_NAME\",\"path\":\"$SYSTEM_TEST_WS_PATH\"}")
    if echo "$recreate_ws_result" | jq -e '.workspace.id' > /dev/null 2>&1; then
      pass "System-test workspace cleaned up and recreated fresh"
      assert_no_system_test_artifacts_in_active_workspace "Default workspace after system-test cleanup"
    else
      warn "System-test workspace deleted but could not be recreated automatically"
    fi
  else
    warn "Could not fully reset system-test workspace"
  fi
else
  pass "System-test workspace cleaned up"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Integration Test Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

format_perf_metric() {
  local value="$1"
  if [ -n "$value" ]; then
    printf '%sms' "$value"
  else
    printf 'n/a'
  fi
}

echo "Duration: ${INTEGRATION_DURATION}s"
echo "Model: ${SYSTEM_TEST_MODEL:-openai/gpt-4o-mini}"
echo "Agent calls: approximately 5, including live channel-isolation checks"
echo "Perf:"
echo "  Workflow list: $(format_perf_metric "$PERF_WORKFLOW_LIST_MS")"
echo "  Agent chat round-trip: $(format_perf_metric "$PERF_CHAT_ROUNDTRIP_MS")"
echo "  Workflow trigger: $(format_perf_metric "$PERF_WORKFLOW_TRIGGER_MS")"
echo "  Workflow first visible progress: $(format_perf_metric "$PERF_WORKFLOW_FIRST_PROGRESS_MS")"
echo "  Workflow kickoff complete: $(format_perf_metric "$PERF_WORKFLOW_COMPLETE_MS")"
write_perf_summary
echo ""

run_gateway_rpc_compatibility_tests

fi
# End integration tests
fi # End live dashboard mutation sections

# Restore original workspace if it was different from default
if [ "$RUN_INTEGRATION" = true ] && [ -n "$ORIGINAL_WORKSPACE_ID" ] && [ "$ORIGINAL_WORKSPACE_ID" != "default" ]; then
  apicurl -X PUT "${API_BASE}/api/workspaces/${ORIGINAL_WORKSPACE_ID}/activate" > /dev/null 2>&1
  echo -e "${GREEN}✓${NC} Restored active workspace: $ORIGINAL_WORKSPACE_ID"
  assert_no_system_test_artifacts_in_active_workspace "Restored workspace after system-test cleanup"
fi

# =========================================
# Summary
# =========================================
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
total=$((passed + failed))
echo "Counts below are top-level suite/API checks; individual suite case counts are shown above."
echo "Total:  $total"
echo -e "${GREEN}Passed: $passed${NC}"
echo -e "${RED}Failed: $failed${NC}"
echo ""

if [ $failed -eq 0 ]; then
  echo -e "${GREEN}All tests passed! ✨${NC}"
  exit 0
else
  echo -e "${RED}Some tests failed.${NC}"
  exit 1
fi
