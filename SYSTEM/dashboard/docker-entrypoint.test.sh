#!/bin/sh
set -eu

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT_DIR/dashboard/docker-entrypoint.sh"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

BIN_DIR="$TMP_DIR/bin"
NODE_ONLY_BIN_DIR="$TMP_DIR/node-only-bin"
LOG_FILE="$TMP_DIR/openclaw.log"
mkdir -p "$BIN_DIR" "$NODE_ONLY_BIN_DIR" "$TMP_DIR/home" "$TMP_DIR/workspace" "$TMP_DIR/fake-node"
printf '{\n  "name": "clawmax-dashboard",\n  "version": "1.5.8"\n}\n' > "$TMP_DIR/package.json"
printf '{\n  "name": "clawmax-dashboard",\n  "version": "1.5.4"\n}\n' > "$TMP_DIR/package-old.json"

cat > "$BIN_DIR/openclaw" <<'EOF'
#!/bin/sh
set -eu
echo "$*" >> "$OPENCLAW_LOG"
case "$1 ${2:-} ${3:-}" in
  "--version  ")
    echo "openclaw-test"
    ;;
  "config get gateway.port")
    echo "18789"
    ;;
  "config get gateway.mode")
    echo "local"
    ;;
  "config get gateway.auth.token")
    echo "__OPENCLAW_REDACTED__"
    ;;
  "config set gateway.mode")
    exit 0
    ;;
  "config set gateway.auth.token")
    printf '%s' "${4:-}" > "${GATEWAY_AUTH_TOKEN_FILE:?}"
    mkdir -p "$HOME/.openclaw"
    printf '{"gateway":{"auth":{"token":"%s"}}}\n' "${4:-}" > "$HOME/.openclaw/openclaw.json"
    exit 0
    ;;
  "doctor --fix --non-interactive")
    if [ "${DOCTOR_EXIT_CODE:-0}" -ne 0 ]; then
      exit "$DOCTOR_EXIT_CODE"
    fi
    [ -z "${LEGACY_AUTH_PROFILE_FILE:-}" ] || rm -f "$LEGACY_AUTH_PROFILE_FILE"
    [ -z "${LEGACY_SESSION_FILE:-}" ] || rm -f "$LEGACY_SESSION_FILE"
    exit 0
    ;;
  "gateway run --port")
    gateway_instance="$$"
    printf '%s\n' "$gateway_instance" > "${GATEWAY_RUNNING_FILE:?}"
    sleep 5
    if [ "$(cat "$GATEWAY_RUNNING_FILE" 2>/dev/null || true)" = "$gateway_instance" ]; then
      rm -f "$GATEWAY_RUNNING_FILE"
    fi
    ;;
  "gateway call health")
    if [ -n "${GATEWAY_HEALTH_DELAY_SEC:-}" ]; then
      sleep "$GATEWAY_HEALTH_DELAY_SEC"
    fi
    if [ "${GATEWAY_HEALTH_EXIT_CODE:-0}" -ne 0 ]; then
      exit "$GATEWAY_HEALTH_EXIT_CODE"
    fi
    [ -f "${GATEWAY_RUNNING_FILE:?}" ]
    ;;
  *)
    exit 0
    ;;
esac
EOF
chmod +x "$BIN_DIR/openclaw"
cp "$BIN_DIR/openclaw" "$NODE_ONLY_BIN_DIR/openclaw"
chmod +x "$NODE_ONLY_BIN_DIR/openclaw"

cat > "$BIN_DIR/ss" <<'EOF'
#!/bin/sh
set -eu
printf '%s\n' "${SS_OUTPUT:-}"
EOF
chmod +x "$BIN_DIR/ss"

cat > "$TMP_DIR/fake-node/node" <<'EOF'
#!/bin/sh
set -eu
exit "${NODE_EXIT_CODE:-1}"
EOF
chmod +x "$TMP_DIR/fake-node/node"
cp "$TMP_DIR/fake-node/node" "$NODE_ONLY_BIN_DIR/node"
chmod +x "$NODE_ONLY_BIN_DIR/node"

CLAUDE_ONLY_BIN_DIR="$TMP_DIR/claude-only-bin"
EMPTY_BIN_DIR="$TMP_DIR/empty-bin"
mkdir -p "$CLAUDE_ONLY_BIN_DIR" "$EMPTY_BIN_DIR"
cat > "$CLAUDE_ONLY_BIN_DIR/claude" <<'EOF'
#!/bin/sh
echo "claude-test"
EOF
chmod +x "$CLAUDE_ONLY_BIN_DIR/claude"

DROID_BIN_OVERRIDE="$TMP_DIR/droid-override/droid"
mkdir -p "$(dirname "$DROID_BIN_OVERRIDE")"
cat > "$DROID_BIN_OVERRIDE" <<'EOF'
#!/bin/sh
echo "droid-test"
EOF
chmod +x "$DROID_BIN_OVERRIDE"

assert_contains() {
  needle="$1"
  file="$2"
  if ! grep -F "$needle" "$file" >/dev/null 2>&1; then
    echo "Expected to find '$needle' in $file" >&2
    exit 1
  fi
}

assert_not_contains() {
  needle="$1"
  file="$2"
  if grep -F "$needle" "$file" >/dev/null 2>&1; then
    echo "Did not expect to find '$needle' in $file" >&2
    exit 1
  fi
}

export PATH="$BIN_DIR:$PATH"
export OPENCLAW_LOG="$LOG_FILE"
export GATEWAY_RUNNING_FILE="$TMP_DIR/gateway.running"
export HOME="$TMP_DIR/home"
export OPENCLAW_WORKSPACE="$TMP_DIR/workspace"
export CLAWMAX_ENTRYPOINT_TEST_MODE=true
export CLAWMAX_RUNTIME_PACKAGE_JSON="$TMP_DIR/package.json"
export CLAWMAX_VERSION="v1.5.8"
export GATEWAY_AUTH_TOKEN_FILE="$TMP_DIR/gateway.token"
export CLAWMAX_HOST_OPENCLAW_CONFIG="$TMP_DIR/host-openclaw.json"

. "$SCRIPT"

# Populated SQLite rosters must not inherit the old 25-second cold-start budget.
[ "$(CLAWMAX_GATEWAY_READY_TIMEOUT_SEC= gateway_ready_timeout_seconds)" = 120 ]
[ "$(CLAWMAX_GATEWAY_READY_TIMEOUT_SEC=invalid gateway_ready_timeout_seconds)" = 120 ]
[ "$(CLAWMAX_GATEWAY_READY_TIMEOUT_SEC=45 gateway_ready_timeout_seconds)" = 45 ]
[ "$(CLAWMAX_GATEWAY_READY_TIMEOUT_SEC=0 gateway_ready_timeout_seconds)" = 1 ]
[ "$(CLAWMAX_GATEWAY_PROBE_TIMEOUT_SEC= gateway_probe_timeout_seconds)" = 15 ]
[ "$(CLAWMAX_GATEWAY_PROBE_TIMEOUT_SEC=invalid gateway_probe_timeout_seconds)" = 15 ]
[ "$(CLAWMAX_GATEWAY_PROBE_TIMEOUT_SEC=0 gateway_probe_timeout_seconds)" = 1 ]
[ "$(CLAWMAX_GATEWAY_PROBE_TIMEOUT_SEC=90 gateway_probe_timeout_seconds)" = 30 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC= gateway_watchdog_interval_seconds)" = 30 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=invalid gateway_watchdog_interval_seconds)" = 30 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=0 gateway_watchdog_interval_seconds)" = 1 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=15 gateway_watchdog_interval_seconds)" = 15 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=30 CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC= gateway_watchdog_max_backoff_seconds)" = 300 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=30 CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC=invalid gateway_watchdog_max_backoff_seconds)" = 300 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=60 CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC=30 gateway_watchdog_max_backoff_seconds)" = 60 ]
[ "$(CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=10 CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC=45 gateway_watchdog_max_backoff_seconds)" = 45 ]

[ "$NPM_CONFIG_CACHE" = "/tmp/clawmax-npm-cache" ] || {
  echo "Expected runtime npm cache to default to ephemeral storage" >&2
  exit 1
}

ensure_gateway_auth_token
[ -s "$GATEWAY_AUTH_TOKEN_FILE" ] || {
  echo "Expected missing gateway auth token to be generated" >&2
  exit 1
}
generated_gateway_token="$(cat "$GATEWAY_AUTH_TOKEN_FILE")"

ensure_gateway_auth_token
[ "$(cat "$GATEWAY_AUTH_TOKEN_FILE")" = "$generated_gateway_token" ] || {
  echo "Expected existing gateway auth token to be preserved" >&2
  exit 1
}

# OpenClaw redacts secret-bearing `config get` output. Readiness must use the
# real on-disk token without printing it, or the watchdog will kill a healthy
# gateway after repeated token-mismatch responses.
printf '%s\n' '{"gateway":{"auth":{"token":"real-gateway-token"}}}' > "$HOME/.openclaw/openclaw.json"
[ "$(get_gateway_auth_token)" = "real-gateway-token" ] || {
  echo "Expected the raw gateway token to be read from config" >&2
  exit 1
}
printf '%s\n' "$generated_gateway_token" > "$GATEWAY_AUTH_TOKEN_FILE"
printf '{"gateway":{"auth":{"token":"%s"}}}\n' "$generated_gateway_token" > "$HOME/.openclaw/openclaw.json"

# A CLI bootstrap that hangs longer than its RPC timeout must not block lease
# recovery. The outer probe deadline remains bounded even when OpenClaw sleeps.
probe_started_at="$(date +%s)"
# macOS /bin/sh retains assignments made before shell-function calls. Isolate
# this deliberately slow probe so later readiness cases use their normal timing.
if (CLAWMAX_GATEWAY_PROBE_TIMEOUT_SEC=1 GATEWAY_HEALTH_DELAY_SEC=5 gateway_authenticated_ready "18789"); then
  echo "Expected a slow gateway health CLI to time out" >&2
  exit 1
fi
probe_elapsed="$(( $(date +%s) - probe_started_at ))"
[ "$probe_elapsed" -le 3 ] || {
  echo "Gateway health probe exceeded its outer deadline (${probe_elapsed}s)" >&2
  exit 1
}

: > "$LOG_FILE"
export SS_OUTPUT=""
ensure_gateway_running "18789"
assert_contains "gateway run --port 18789" "$LOG_FILE"
assert_contains "gateway call health --json --timeout 3000 --url ws://127.0.0.1:18789 --token" "$LOG_FILE"
assert_not_contains "gateway restart" "$LOG_FILE"

: > "$LOG_FILE"
export SS_OUTPUT="LISTEN 0      128          0.0.0.0:18789      0.0.0.0:*"
ensure_gateway_running "18789"
assert_not_contains "gateway run --port 18789" "$LOG_FILE"
assert_contains "gateway call health --json --timeout 3000 --url ws://127.0.0.1:18789 --token" "$LOG_FILE"

if GATEWAY_HEALTH_EXIT_CODE=1 ensure_gateway_running "18789" >/dev/null 2>&1; then
  echo "Expected an occupied port without authenticated gateway readiness to fail" >&2
  exit 1
fi
unset GATEWAY_HEALTH_EXIT_CODE

# The real main path must not start Dashboard config writers before gateway
# migration/authenticated readiness, and must fail closed on readiness errors.
: > "$LOG_FILE"
for readiness_exit in 0 1 2; do
  : > "$LOG_FILE"
  if READINESS_EXIT="$readiness_exit" sh -c '
    . "$1"
    ensure_runtime_dirs() { :; }
    log_runtime_version_diagnostics() { :; }
    verify_runtime_version_matches_image() { :; }
    ensure_openclaw_cli() { :; }
    sync_gateway_config() { :; }
    migrate_openclaw_2_state() { :; }
    verify_persisted_agent_schemas() { [ "$READINESS_EXIT" != 2 ]; }
    ensure_gateway_auth_token() { :; }
    get_gateway_port() { echo 18789; }
    gateway_authenticated_ready() { return 1; }
    gateway_port_listening() { return 1; }
    start_gateway_run() { echo gateway-start >> "$OPENCLAW_LOG"; }
    wait_for_gateway_ready() {
      sleep 1
      if grep -q dashboard-start "$OPENCLAW_LOG"; then exit 9; fi
      [ "$READINESS_EXIT" = 0 ] || return 1
      echo gateway-ready >> "$OPENCLAW_LOG"
    }
    start_gateway_watchdog() { echo watchdog-start >> "$OPENCLAW_LOG"; }
    main sh -c '\''echo dashboard-start >> "$OPENCLAW_LOG"'\''
  ' _ "$SCRIPT"; then
    [ "$readiness_exit" = 0 ] || { echo "Dashboard started after failed gateway readiness" >&2; exit 1; }
    [ "$(cat "$LOG_FILE")" = "$(printf 'gateway-start\ngateway-ready\nwatchdog-start\ndashboard-start')" ]
  else
    [ "$readiness_exit" != 0 ] || { echo "Dashboard did not start after gateway readiness" >&2; exit 1; }
    assert_not_contains "dashboard-start" "$LOG_FILE"
    assert_not_contains "watchdog-start" "$LOG_FILE"
    if [ "$readiness_exit" = 2 ]; then assert_not_contains "gateway-start" "$LOG_FILE"; fi
  fi
done

# Failed recovery ticks must not kill the watchdog under errexit. Run in a
# separate shell so the enclosing assertion cannot suppress errexit itself.
: > "$LOG_FILE"
sh -c '
  . "$1"
  sleep() { :; }
  gateway_watchdog_tick() {
    if [ ! -s "$OPENCLAW_LOG" ]; then
      echo failed-tick >> "$OPENCLAW_LOG"
      return 1
    fi
    echo recovered-tick >> "$OPENCLAW_LOG"
    exit 0
  }
  start_gateway_watchdog 18789
  wait
' _ "$SCRIPT"
assert_contains "recovered-tick" "$LOG_FILE"

: > "$LOG_FILE"
export SS_OUTPUT=""
rm -f "$GATEWAY_RUNNING_FILE"
gateway_watchdog_tick "18789"
assert_contains "gateway run --port 18789" "$LOG_FILE"
assert_contains "gateway call health --json --timeout 3000 --url ws://127.0.0.1:18789 --token" "$LOG_FILE"

: > "$LOG_FILE"
if ! PATH="$NODE_ONLY_BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true OPENCLAW_LOG="$LOG_FILE" NODE_EXIT_CODE=0 /bin/sh -c '. "$1"; gateway_port_listening "18789"' _ "$SCRIPT"; then
  echo "Expected node-based gateway probe to succeed when NODE_EXIT_CODE=0" >&2
  exit 1
fi

if PATH="$NODE_ONLY_BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true OPENCLAW_LOG="$LOG_FILE" NODE_EXIT_CODE=1 /bin/sh -c '. "$1"; gateway_port_listening "18789"' _ "$SCRIPT"; then
  echo "Expected node-based gateway probe to fail when NODE_EXIT_CODE=1" >&2
  exit 1
fi

if ! CLAWMAX_RUNTIME_PACKAGE_JSON="$TMP_DIR/package.json" CLAWMAX_VERSION="v1.5.8" sh -c '. "$1"; verify_runtime_version_matches_image' _ "$SCRIPT"; then
  echo "Expected matching runtime package version to pass verification" >&2
  exit 1
fi

if ! CLAWMAX_RUNTIME_PACKAGE_JSON="$TMP_DIR/package.json" CLAWMAX_VERSION="1.5.8-test-rc15" sh -c '. "$1"; verify_runtime_version_matches_image' _ "$SCRIPT"; then
  echo "Expected matching RC release line to pass verification" >&2
  exit 1
fi

if CLAWMAX_RUNTIME_PACKAGE_JSON="$TMP_DIR/package-old.json" CLAWMAX_VERSION="v1.5.8" sh -c '. "$1"; verify_runtime_version_matches_image' _ "$SCRIPT"; then
  echo "Expected mismatched runtime package version to fail verification" >&2
  exit 1
fi

# ensure_openclaw_cli: openclaw is optional as long as another agent runtime
# CLI (claude/droid, on PATH or via CLAUDE_BIN/DROID_BIN) is available — warn,
# don't hard-fail.
WARN_LOG="$TMP_DIR/ensure-openclaw-warn.log"
if ! PATH="$CLAUDE_ONLY_BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true /bin/sh -c '. "$1"; ensure_openclaw_cli' _ "$SCRIPT" 2>"$WARN_LOG"; then
  echo "Expected ensure_openclaw_cli to succeed (not exit) when a claude CLI is on PATH" >&2
  cat "$WARN_LOG" >&2
  exit 1
fi
assert_contains "WARNING" "$WARN_LOG"

: > "$WARN_LOG"
if ! PATH="$EMPTY_BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true DROID_BIN="$DROID_BIN_OVERRIDE" /bin/sh -c '. "$1"; ensure_openclaw_cli' _ "$SCRIPT" 2>"$WARN_LOG"; then
  echo "Expected ensure_openclaw_cli to succeed (not exit) when DROID_BIN points at an executable" >&2
  cat "$WARN_LOG" >&2
  exit 1
fi
assert_contains "WARNING" "$WARN_LOG"

# ensure_openclaw_cli: hard-fail when no runtime CLI is available at all.
if PATH="$EMPTY_BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true /bin/sh -c '. "$1"; ensure_openclaw_cli' _ "$SCRIPT" >/dev/null 2>&1; then
  echo "Expected ensure_openclaw_cli to exit non-zero when no runtime CLI is available" >&2
  exit 1
fi

# ensure_openclaw_cli: unaffected when openclaw itself is present.
: > "$LOG_FILE"
PATH="$BIN_DIR" HOME="$TMP_DIR/home" OPENCLAW_WORKSPACE="$TMP_DIR/workspace" CLAWMAX_ENTRYPOINT_TEST_MODE=true OPENCLAW_LOG="$LOG_FILE" /bin/sh -c '. "$1"; ensure_openclaw_cli' _ "$SCRIPT"
assert_contains "--version" "$LOG_FILE"

cat > "$TMP_DIR/host-openclaw.json" <<'EOF'
{
  "gateway": {
    "port": 19999,
    "auth": {
      "mode": "token",
      "token": "host-token"
    }
  }
}
EOF
rm -f "$HOME/.openclaw/openclaw.json"
sync_gateway_config
assert_contains '"port": 19999' "$HOME/.openclaw/openclaw.json"
assert_contains '"token": "host-token"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"deny": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"cognee-openclaw"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"allow": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '__clawmax_no_non_bundled_plugins__' "$HOME/.openclaw/openclaw.json"

cat > "$TMP_DIR/host-openclaw.json" <<'EOF'
{}
EOF
cat > "$HOME/.openclaw/openclaw.json" <<'EOF'
{
  "plugins": {
    "allow": ["__clawmax_no_non_bundled_plugins__"]
  }
}
EOF
sync_gateway_config
assert_not_contains '"deny": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"cognee-openclaw"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"allow": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '__clawmax_no_non_bundled_plugins__' "$HOME/.openclaw/openclaw.json"

cat > "$TMP_DIR/host-openclaw.json" <<'EOF'
{
  "plugins": {
    "deny": ["custom-plugin"]
  }
}
EOF
rm -f "$HOME/.openclaw/openclaw.json"
sync_gateway_config
assert_contains '"deny": [' "$HOME/.openclaw/openclaw.json"
assert_contains '"custom-plugin"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"cognee-openclaw"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '__clawmax_no_non_bundled_plugins__' "$HOME/.openclaw/openclaw.json"

cat > "$TMP_DIR/host-openclaw.json" <<'EOF'
{
  "plugins": {
    "allow": ["cognee-openclaw"],
    "entries": {
      "cognee-openclaw": {
        "hooks": {
          "allowConversationAccess": true
        }
      }
    }
  }
}
EOF
rm -f "$HOME/.openclaw/openclaw.json"
sync_gateway_config
assert_contains '"allow": [' "$HOME/.openclaw/openclaw.json"
assert_contains '"cognee-openclaw"' "$HOME/.openclaw/openclaw.json"
assert_contains '"allowConversationAccess": true' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"deny": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '__clawmax_no_non_bundled_plugins__' "$HOME/.openclaw/openclaw.json"

cat > "$HOME/.openclaw/openclaw.json" <<'EOF'
{
  "agents": {
    "list": [
      {"id": "alpha", "workspace": "/workspace/alpha", "backupModel": "retired/model"},
      {"id": "beta", "workspace": "/workspace/beta"}
    ]
  },
  "commands": {
    "ownerDisplay": "raw",
    "native": true
  }
}
EOF
sync_gateway_config
assert_contains '"entries": {' "$HOME/.openclaw/openclaw.json"
assert_contains '"ownership": "explicit"' "$HOME/.openclaw/openclaw.json"
assert_contains '"native": true' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"list": [' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"backupModel"' "$HOME/.openclaw/openclaw.json"
assert_not_contains '"ownerDisplay"' "$HOME/.openclaw/openclaw.json"

LEGACY_AUTH_PROFILE_FILE="$HOME/.openclaw/agents/alpha/agent/auth-profiles.json"
export LEGACY_AUTH_PROFILE_FILE
mkdir -p "$(dirname "$LEGACY_AUTH_PROFILE_FILE")"
printf '%s\n' '{}' > "$LEGACY_AUTH_PROFILE_FILE"
: > "$LOG_FILE"
migrate_openclaw_2_state
assert_contains "doctor --fix --non-interactive --yes" "$LOG_FILE"
[ ! -f "$LEGACY_AUTH_PROFILE_FILE" ] || {
  echo "Expected successful migration to archive the legacy auth profile" >&2
  exit 1
}

: > "$LOG_FILE"
migrate_openclaw_2_state
assert_not_contains "doctor --fix --non-interactive --yes" "$LOG_FILE"

LEGACY_SESSION_FILE="$HOME/.openclaw/agents/beta/sessions/sessions.json"
export LEGACY_SESSION_FILE
mkdir -p "$(dirname "$LEGACY_SESSION_FILE")"
printf '%s\n' '{}' > "$LEGACY_SESSION_FILE"
: > "$LOG_FILE"
migrate_openclaw_2_state
assert_contains "doctor --fix --non-interactive --yes" "$LOG_FILE"
[ ! -f "$LEGACY_SESSION_FILE" ] || {
  echo "Expected successful migration to archive the legacy session index" >&2
  exit 1
}

printf '%s\n' '{}' > "$LEGACY_AUTH_PROFILE_FILE"
if DOCTOR_EXIT_CODE=1 migrate_openclaw_2_state >/dev/null 2>&1; then
  echo "Expected a failed OpenClaw migration to fail the entrypoint gate" >&2
  exit 1
fi
[ -f "$LEGACY_AUTH_PROFILE_FILE" ] || {
  echo "Expected a failed migration to preserve the legacy auth profile" >&2
  exit 1
}

if grep -F -- '--accept-capabilities' "$SCRIPT" >/dev/null 2>&1; then
  echo "Expected container startup not to accept capabilities for persisted user plugins" >&2
  exit 1
fi

# Only retry this attempt's lease failure after its child has exited.
(
  CLAWMAX_GATEWAY_LOG="$TMP_DIR/lease-recovery.log"
  CLAWMAX_GATEWAY_LEASE_RECOVERY_TIMEOUT_SEC=10
  recovery_now=0
  recovery_attempts=0
  gateway_pid=''
  date() { echo "$recovery_now"; }
  sleep() { recovery_now=$((recovery_now + 5)); }
  gateway_port_listening() { return 1; }
  wait_for_gateway_ready() { return 0; }
  lease_error() { echo 'Gateway failed to start: failed to acquire gateway state ownership | Another Gateway owner lease is still active for this state directory' >> "$CLAWMAX_GATEWAY_LOG"; }
  start_gateway_run() {
    recovery_attempts=$((recovery_attempts + 1))
    if [ "$recovery_attempts" -lt 3 ]; then lease_error; return 1; fi
    return 0
  }
  start_gateway_with_lease_recovery 18789
  [ "$recovery_attempts" -eq 3 ]
  start_gateway_run() { recovery_attempts=$((recovery_attempts + 1)); echo 'configuration invalid' >> "$CLAWMAX_GATEWAY_LOG"; return 1; }
  recovery_attempts=0
  if start_gateway_with_lease_recovery 18789; then exit 1; fi
  [ "$recovery_attempts" -eq 1 ] # stale success/error text cannot mask a new failure
  start_gateway_run() { recovery_attempts=$((recovery_attempts + 1)); lease_error; return 1; }
  recovery_now=0
  recovery_attempts=0
  if start_gateway_with_lease_recovery 18789; then exit 1; fi
  [ "$recovery_attempts" -eq 3 ] # stop at the deadline; never steal a lease
  recovery_attempts=0
  gateway_pid=$$
  if start_gateway_with_lease_recovery 18789; then exit 1; fi
  [ "$recovery_attempts" -eq 1 ] # never overlap a live child
  gateway_pid=''
  recovery_attempts=0
  gateway_port_listening() { return 0; }
  gateway_authenticated_ready() { return 1; }
  if start_gateway_with_lease_recovery 18789; then exit 1; fi
  [ "$recovery_attempts" -eq 1 ]
  recovery_attempts=0
  gateway_authenticated_ready() { return 0; }
  start_gateway_with_lease_recovery 18789
  [ "$recovery_attempts" -eq 1 ]
)

# Watchdog backoff and non-retryable plugin verification pause.
(
  CLAWMAX_GATEWAY_LOG="$TMP_DIR/watchdog-nonretryable.log"
  rm -f "$CLAWMAX_GATEWAY_LOG"
  if gateway_log_has_non_retryable_error 0; then
    echo "Expected missing gateway log not to trigger non-retryable pause" >&2
    exit 1
  fi

  # Classify only this attempt's log slice, never stale plugin verification text.
  gateway_pid=''
  gateway_authenticated_ready() { return 1; }
  gateway_port_listening() { return 1; }
  start_gateway_with_lease_recovery() {
    echo 'OpenClaw plugin verification failed; refusing to report the gateway ready.' >> "$CLAWMAX_GATEWAY_LOG"
    return 1
  }
  tick_rc=0
  gateway_watchdog_tick 18789 2>"$TMP_DIR/watchdog-pause.err" || tick_rc=$?
  [ "$tick_rc" -eq 2 ] || { echo "Expected non-retryable plugin failure to return 2, got $tick_rc" >&2; exit 1; }
  assert_contains "pausing automatic watchdog restarts" "$TMP_DIR/watchdog-pause.err"

  # A subsequent transient failure must still return 1 even though the appended
  # log contains the older plugin verification failure.
  start_gateway_with_lease_recovery() {
    echo 'transient connection error' >> "$CLAWMAX_GATEWAY_LOG"
    return 1
  }
  tick_rc=0
  gateway_watchdog_tick 18789 2>/dev/null || tick_rc=$?
  [ "$tick_rc" -eq 1 ] || { echo "Expected stale plugin failure not to mask transient failure, got $tick_rc" >&2; exit 1; }

  # If the log is truncated below the saved offset, detect new errors from byte 0.
  : > "$CLAWMAX_GATEWAY_LOG"
  echo 'OpenClaw plugin verification failed; refusing to report the gateway ready.' >> "$CLAWMAX_GATEWAY_LOG"
  gateway_log_has_non_retryable_error 9999 || {
    echo "Expected truncated log to be scanned from byte 0" >&2
    exit 1
  }
)

# Exponential backoff caps at max_backoff and resets to base interval on recovery.
SLEEP_LOG="$TMP_DIR/watchdog-backoff-sleeps.log"
: > "$SLEEP_LOG"
CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=10 \
CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC=35 \
SLEEP_LOG="$SLEEP_LOG" \
sh -c '
  . "$1"
  tick_count=0
  sleep() { echo "$1" >> "$SLEEP_LOG"; }
  gateway_watchdog_tick() {
    tick_count=$((tick_count + 1))
    case "$tick_count" in
      1|2|3) return 1 ;;
      4) return 0 ;;
      5) exit 0 ;;
    esac
  }
  start_gateway_watchdog 18789
  wait
' _ "$SCRIPT"
[ "$(cat "$SLEEP_LOG")" = "$(printf '10\n20\n35\n35\n10')" ] || {
  echo "Unexpected watchdog backoff sequence:" >&2
  cat "$SLEEP_LOG" >&2
  exit 1
}

# Non-retryable plugin verification errors pause automatic restarts until the
# gateway is externally recovered, avoiding openclaw probes while down.
PAUSE_EVENTS="$TMP_DIR/watchdog-pause-events.log"
PAUSE_SLEEPS="$TMP_DIR/watchdog-pause-sleeps.log"
: > "$PAUSE_EVENTS"
: > "$PAUSE_SLEEPS"
CLAWMAX_GATEWAY_WATCHDOG_INTERVAL_SEC=10 \
CLAWMAX_GATEWAY_WATCHDOG_MAX_BACKOFF_SEC=60 \
PAUSE_EVENTS="$PAUSE_EVENTS" \
PAUSE_SLEEPS="$PAUSE_SLEEPS" \
sh -c '
  . "$1"
  sleep() {
    echo "$1" >> "$PAUSE_SLEEPS"
  }
  sleep_count() {
    wc -l < "$PAUSE_SLEEPS" | tr -d "[:space:]"
  }
  gateway_port_listening() {
    # Still down on sleep ticks 2 and 3; recovered externally before tick 4.
    [ "$(sleep_count)" -ge 4 ]
  }
  gateway_authenticated_ready() {
    echo "ready-probe:$(sleep_count)" >> "$PAUSE_EVENTS"
    [ "$(sleep_count)" -ge 4 ]
  }
  gateway_watchdog_tick() {
    n="$(sleep_count)"
    echo "tick:$n" >> "$PAUSE_EVENTS"
    if [ "$n" -eq 1 ]; then
      return 2
    fi
    exit 0
  }
  start_gateway_watchdog 18789
  wait
' _ "$SCRIPT"
[ "$(cat "$PAUSE_SLEEPS")" = "$(printf '10\n60\n60\n60\n10')" ] || {
  echo "Unexpected paused watchdog sleep sequence:" >&2
  cat "$PAUSE_SLEEPS" >&2
  exit 1
}
[ "$(cat "$PAUSE_EVENTS")" = "$(printf 'tick:1\nready-probe:4\ntick:5')" ] || {
  echo "Unexpected paused watchdog event sequence:" >&2
  cat "$PAUSE_EVENTS" >&2
  exit 1
}

node --test "$ROOT_DIR/dashboard/scripts/entrypoint-shutdown.test.cjs"
node "$ROOT_DIR/dashboard/cognee-policy.test.cjs"
echo "docker-entrypoint gateway tests passed"
