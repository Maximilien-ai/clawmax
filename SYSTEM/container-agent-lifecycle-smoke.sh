#!/usr/bin/env bash
set -euo pipefail

image="${1:?Usage: container-agent-lifecycle-smoke.sh <image> [platform]}"
platform="${2:-linux/amd64}"
container_cli="${CONTAINER_CLI:-docker}"
run_key="${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-0}-$$"
container_name="clawmax-agent-lifecycle-${run_key}"
cognee_probe_name="clawmax-cognee-upgrade-${run_key}"
cognee_probe_pending=false
volume_name="clawmax-agent-lifecycle-${run_key}"
base_url=''
dashboard_health_elapsed=''
gateway_ready_elapsed=''
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
mock_ollama_port="$((19000 + ($$ % 1000)))"
mock_ollama_pid=''

cleanup_cognee_upgrade() {
  [ "$cognee_probe_pending" = true ] || return 0
  # The daemon can outlive a stopped Docker client. Remove only our named probe.
  if timeout --kill-after=5s 20s "$container_cli" rm -f "$cognee_probe_name" >/dev/null 2>&1; then
    cognee_probe_pending=false
    return 0
  fi
  return 1
}

cleanup() {
  cleanup_cognee_upgrade || echo 'Owned Cognee probe cleanup could not be confirmed within its deadline' >&2
  if [ -n "$mock_ollama_pid" ]; then
    kill "$mock_ollama_pid" >/dev/null 2>&1 || true
  fi
  "$container_cli" rm -f "$container_name" >/dev/null 2>&1 || true
  "$container_cli" volume rm "$volume_name" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

report_gateway_lease() {
  local label="$1"
  echo "Gateway lease snapshot (${label}):"
  timeout 20s "$container_cli" run --rm \
    --platform "$platform" \
    --mount "type=volume,source=${volume_name},target=/app/DATA,readonly" \
    --entrypoint node "$image" -e '
      const { existsSync } = require("node:fs");
      const { DatabaseSync } = require("node:sqlite");
      const path = "/app/DATA/.home/.openclaw/state/openclaw.sqlite";
      if (!existsSync(path)) {
        console.log(JSON.stringify({ databasePresent: false }));
        process.exit(0);
      }
      const db = new DatabaseSync(path, { readOnly: true });
      try {
        const row = db.prepare("SELECT expires_at AS expiresAt, heartbeat_at AS heartbeatAt FROM state_leases WHERE scope = ? AND lease_key = ?").get("gateway-owner", "global");
        const now = Date.now();
        console.log(JSON.stringify(row ? {
          databasePresent: true,
          leasePresent: true,
          expiresInMs: row.expiresAt - now,
          heartbeatAgeMs: now - row.heartbeatAt,
        } : { databasePresent: true, leasePresent: false }));
      } finally {
        db.close();
      }
    ' 2>&1 || echo 'Gateway lease snapshot unavailable'
}

fail() {
  echo "container agent lifecycle smoke failed: $*" >&2
  "$container_cli" inspect --format 'Lifecycle failure state running={{.State.Running}} exit={{.State.ExitCode}} oom={{.State.OOMKilled}} started={{.State.StartedAt}} finished={{.State.FinishedAt}}' "$container_name" >&2 || true
  "$container_cli" top "$container_name" -eo pid,ppid,comm >&2 || true
  report_gateway_lease failure >&2
  local gateway_log
  gateway_log="$(mktemp)"
  if "$container_cli" cp "$container_name:/tmp/openclaw-gateway.log" "$gateway_log" >/dev/null 2>&1; then
    echo 'Gateway failure log (last 60 lines):' >&2
    tail -n 60 "$gateway_log" >&2
  fi
  rm -f "$gateway_log"
  "$container_cli" logs "$container_name" 2>&1 | tail -n 160 >&2 || true
  exit 1
}

verify_cognee_upgrade() {
  # Run the packaged fixture on this native platform and this exact image,
  # including combined images. Generic persistence alone misses plugin profiles.
  local probe_status=0
  cognee_probe_pending=true
  timeout --kill-after=10s 600s "$container_cli" run --name "$cognee_probe_name" --platform "$platform" \
    --entrypoint node "$image" -e '
      require("node:fs").accessSync("/opt/clawmax-cognee/gateway-upgrade.test.cjs");
      require("/opt/clawmax-cognee/smoke.cjs");
    ' || probe_status=$?
  cleanup_cognee_upgrade || fail 'owned Cognee upgrade probe cleanup could not be confirmed'
  [ "$probe_status" -eq 0 ] || fail 'packaged Cognee persisted-profile authenticated upgrade acceptance failed'
}

start_dashboard() {
  local started_at now elapsed gateway_timeout
  local health_timeout="${1:-40}"
  local entrypoint_mount=()
  if [ "${CLAWMAX_LIFECYCLE_SOURCE_ENTRYPOINT:-false}" = true ]; then
    # Explicit diagnostic lane, never used to approve the packaged entrypoint.
    echo 'DIAGNOSTIC: testing source entrypoint overlay, not immutable image acceptance'
    entrypoint_mount=(--mount "type=bind,source=${script_dir}/dashboard/docker-entrypoint.sh,target=/app/SYSTEM/dashboard/docker-entrypoint.sh,readonly")
  fi
  started_at="$(date +%s)"
  dashboard_health_elapsed=''
  gateway_ready_elapsed=''
  "$container_cli" run -d \
    "${entrypoint_mount[@]}" \
    --platform "$platform" \
    --name "$container_name" \
    --add-host host.docker.internal:host-gateway \
    -p 127.0.0.1::3001 \
    -e BYPASS_OAUTH=true \
    -e DASHBOARD_AUTH_MODE=bypass \
    -e DASHBOARD_DEPLOYMENT_KIND=onprem \
    -e CLAWMAX_DATA_ROOT=/app/DATA \
    -e OLLAMA_BASE_URL="http://host.docker.internal:${mock_ollama_port}" \
    -e OLLAMA_API_KEY=ollama-local \
    -e HOME=/app/DATA/.home \
    -e OPENCLAW_WORKSPACE=/app/DATA/.home/.openclaw/workspaces/acceptance \
    -v "$volume_name:/app/DATA" \
    "$image" >/dev/null

  local binding=''
  for _ in $(seq 1 30); do
    binding="$("$container_cli" port "$container_name" 3001/tcp 2>/dev/null | head -n 1 || true)"
    [ -n "$binding" ] && break
    sleep 1
  done
  [ -n "$binding" ] || fail 'dashboard port was not published'
  base_url="http://127.0.0.1:${binding##*:}"

  while [ "$(( $(date +%s) - started_at ))" -le "$health_timeout" ]; do
    now="$(date +%s)"
    elapsed="$((now - started_at))"
    if [ -z "$gateway_ready_elapsed" ] && "$container_cli" logs "$container_name" 2>&1 | grep -F 'gateway authenticated readiness verified' >/dev/null; then
      gateway_ready_elapsed="$elapsed"
    fi
    if curl -fsS --connect-timeout 1 --max-time 2 "$base_url/api/health" >/dev/null 2>&1; then
      dashboard_health_elapsed="$elapsed"
      if [ "$dashboard_health_elapsed" -gt "$health_timeout" ]; then
        fail "dashboard health exceeded ${health_timeout} seconds (${dashboard_health_elapsed}s)"
      fi
      break
    fi
    sleep 1
  done
  [ -n "$dashboard_health_elapsed" ] || fail "dashboard health endpoint did not become ready within ${health_timeout} seconds"

  gateway_timeout="${CLAWMAX_GATEWAY_ACCEPTANCE_TIMEOUT_SEC:-$((health_timeout + 80))}"
  case "$gateway_timeout" in
    ''|*[!0-9]*) fail "invalid gateway acceptance timeout: ${gateway_timeout}" ;;
  esac
  while [ "$(( $(date +%s) - started_at ))" -le "$gateway_timeout" ]; do
    now="$(date +%s)"
    elapsed="$((now - started_at))"
    if "$container_cli" logs "$container_name" 2>&1 | grep -F 'gateway authenticated readiness verified' >/dev/null; then
      gateway_ready_elapsed="$elapsed"
      break
    fi
    sleep 1
  done
  [ -n "$gateway_ready_elapsed" ] \
    || fail "gateway did not pass authenticated readiness within ${gateway_timeout} seconds"

  echo "RC startup timing platform=${platform} dashboard_health=${dashboard_health_elapsed}s gateway_ready=${gateway_ready_elapsed}s"
}

stop_dashboard() {
  echo 'Graceful-stop process ownership (no command arguments):'
  "$container_cli" top "$container_name" -eo pid,ppid,comm || true
  "$container_cli" stop --time 30 "$container_name" >/dev/null
  "$container_cli" inspect --format 'Graceful-stop exit={{.State.ExitCode}} oom={{.State.OOMKilled}} error={{.State.Error}}' "$container_name"
  local shutdown_log
  shutdown_log="$(mktemp)"
  if "$container_cli" cp "$container_name:/tmp/openclaw-gateway.log" "$shutdown_log"; then
    echo 'Gateway shutdown evidence:'
    tail -n 100 "$shutdown_log"
  else
    echo 'Gateway shutdown log unavailable'
  fi
  rm -f "$shutdown_log"
  "$container_cli" rm "$container_name" >/dev/null
}

provision_agent() {
  local response
  response="$(curl -fsS --no-buffer --max-time 180 \
    -H 'Content-Type: application/json' \
    -d '{"name":"rc-image-reuse-probe","model":"ollama/qwen2.5:latest","tags":["acceptance-probe","read-only"]}' \
    "$base_url/api/agents/provision")" || fail 'agent provisioning request failed'
  printf '%s' "$response" | grep -F '"type":"error"' >/dev/null && fail "agent provisioning emitted an SSE error: $response"
  printf '%s' "$response" | grep -F '"type":"done","data":"ok"' >/dev/null || fail "agent provisioning did not finish successfully: $response"
}

assert_one_ordered_agent() {
  local response
  response="$(curl -fsS "$base_url/api/agents")" || fail 'agent list request failed'
  printf '%s' "$response" | jq -e \
    '[.agents[] | select(.id == "rc-image-reuse-probe")] as $matches
     | ($matches | length) == 1
       and $matches[0].tags == ["acceptance-probe", "read-only"]' >/dev/null \
    || fail "agent list did not contain exactly one probe with ordered tags: $response"
}

assert_gateway_chat() {
  local response logs spawn_line generation
  generation="$(curl -fsS "$base_url/api/agents" | jq -r '.agents[] | select(.id == "rc-image-reuse-probe") | .generation')" \
    || fail 'could not resolve the current agent generation for chat'
  [ -n "$generation" ] && [ "$generation" != 'null' ] || fail 'agent generation is missing'
  response="$(curl -fsS --no-buffer --max-time 240 \
    -H 'Content-Type: application/json' \
    -H "X-ClawMax-Agent-Generation: $generation" \
    -d '{"message":"Reply with the acceptance status.","sessionId":"rc-image-gateway-chat"}' \
    "$base_url/api/agents/rc-image-reuse-probe/chat")" || fail 'Dashboard gateway chat request failed'
  printf '%s' "$response" | grep -F 'RC image gateway chat completed through Ollama.' >/dev/null \
    || fail "Dashboard gateway chat did not return the mock model reply: $response"
  printf '%s' "$response" | grep -F '"type":"complete"' >/dev/null \
    || fail "Dashboard gateway chat did not complete: $response"

  logs="$("$container_cli" logs "$container_name" 2>&1)"
  spawn_line="$(printf '%s\n' "$logs" | grep -F '[Chat Route] Spawning:' | tail -n 1 || true)"
  [ -n "$spawn_line" ] || fail 'Dashboard did not log the OpenClaw chat invocation'
  if printf '%s\n' "$spawn_line" | grep -F -- ' --local' >/dev/null; then
    fail "Dashboard forced local mode while its gateway was running: $spawn_line"
  fi
}

assert_agent_session_state() {
  local native_store='/app/DATA/.home/.openclaw/agents/rc-image-reuse-probe/agent/openclaw-agent.sqlite'
  if "$container_cli" exec "$container_name" test -f "$native_store"; then
    "$container_cli" exec "$container_name" node -e \
      'const { DatabaseSync } = require("node:sqlite"); const db = new DatabaseSync(process.argv[1], { readOnly: true }); try { if (!db.prepare("SELECT 1 FROM session_nodes LIMIT 1").get()) process.exitCode = 1; } finally { db.close(); }' \
      "$native_store" \
      || fail 'recreated agent native session state is missing'
    return
  fi

  "$container_cli" exec "$container_name" sh -c \
    'find /app/DATA/.home/.openclaw/agents/rc-image-reuse-probe -type f -path "*/sessions/*" -size +0c | grep -q .' \
    || fail 'recreated agent legacy session state is missing'
}

assert_instance_cli_api() {
  local discovery identity before_active created replay listed unknown after_active
  discovery="$(curl -fsS "$base_url/api/cli/v1/discovery")" || fail 'instance CLI discovery failed'
  printf '%s' "$discovery" | jq -e \
    '.apiVersion == "clawmax.instance/v1"
      and .kind == "InstanceDiscovery"
      and (.instance.id | length) > 0
      and (.instance.dashboardVersion | length) > 0
      and .auth.modes == ["authorization_code_pkce"]' >/dev/null \
    || fail "instance CLI discovery contract was invalid: $discovery"

  identity="$(curl -fsS "$base_url/api/cli/v1/identity")" || fail 'instance CLI identity failed'
  printf '%s' "$identity" | jq -e \
    '.apiVersion == "clawmax.instance/v1"
      and .kind == "Identity"
      and (.actorId | length) > 0
      and (.memberships | length) == 1' >/dev/null \
    || fail "instance CLI identity contract was invalid: $identity"

  before_active="$(curl -fsS "$base_url/api/workspaces/active" | jq -r '.workspace.id')" \
    || fail 'active workspace could not be read before CLI creation'
  created="$(curl -fsS -X POST \
    -H 'Content-Type: application/json' \
    -H 'Idempotency-Key: rc65-image-workspace-create' \
    -d '{"apiVersion":"clawmax.instance/v1","kind":"WorkspaceCreateRequest","name":"RC65 CLI Persistence","idempotencyKey":"rc65-image-workspace-create"}' \
    "$base_url/api/cli/v1/workspaces")" || fail 'instance CLI workspace creation failed'
  printf '%s' "$created" | jq -e \
    '.apiVersion == "clawmax.instance/v1"
      and .kind == "WorkspaceCreateResult"
      and .created == true
      and .workspace.id == "rc65-cli-persistence"' >/dev/null \
    || fail "instance CLI workspace creation contract was invalid: $created"

  replay="$(curl -fsS -X POST \
    -H 'Content-Type: application/json' \
    -H 'Idempotency-Key: rc65-image-workspace-create' \
    -d '{"apiVersion":"clawmax.instance/v1","kind":"WorkspaceCreateRequest","name":"RC65 CLI Persistence","idempotencyKey":"rc65-image-workspace-create"}' \
    "$base_url/api/cli/v1/workspaces")" || fail 'instance CLI workspace replay failed'
  printf '%s' "$replay" | jq -e \
    '.created == false and .workspace.id == "rc65-cli-persistence"' >/dev/null \
    || fail "instance CLI workspace replay was not exact: $replay"

  listed="$(curl -fsS "$base_url/api/cli/v1/workspaces")" || fail 'instance CLI workspace list failed'
  printf '%s' "$listed" | jq -e \
    '[.items[] | select(.id == "rc65-cli-persistence")] | length == 1' >/dev/null \
    || fail "instance CLI workspace was not authorized in list: $listed"
  after_active="$(curl -fsS "$base_url/api/workspaces/active" | jq -r '.workspace.id')" \
    || fail 'active workspace could not be read after CLI creation'
  [ "$before_active" = "$after_active" ] || fail 'CLI workspace creation silently changed the active workspace'

  unknown="$(curl -sS -w '\n%{http_code}\n%{content_type}' "$base_url/api/cli/v1/not-a-route")" \
    || fail 'unknown instance CLI route request failed'
  printf '%s' "$unknown" | head -n 1 | jq -e \
    '.apiVersion == "clawmax.instance/v1" and .kind == "Error" and .error.code == "route_not_found"' >/dev/null \
    || fail "unknown instance CLI route did not return versioned JSON: $unknown"
  [ "$(printf '%s' "$unknown" | tail -n 2 | head -n 1)" = '404' ] \
    || fail "unknown instance CLI route did not return HTTP 404: $unknown"
  printf '%s' "$unknown" | tail -n 1 | grep -F 'application/json' >/dev/null \
    || fail "unknown instance CLI route fell through to HTML: $unknown"
}

assert_instance_cli_persistence() {
  curl -fsS "$base_url/api/cli/v1/workspaces" | jq -e \
    '[.items[] | select(.id == "rc65-cli-persistence" and .name == "RC65 CLI Persistence")] | length == 1' >/dev/null \
    || fail 'instance CLI workspace authorization did not survive restart'
  "$container_cli" exec "$container_name" test -s /app/DATA/.home/.openclaw/clawmax-cli-api.json \
    || fail 'instance CLI idempotency and audit state did not survive restart'
  curl -fsS "$base_url/api/cli/v1/workspaces/default/workflows" | jq -e \
    '.apiVersion == "clawmax.instance/v1"
      and .kind == "WorkflowList"
      and ([.items[] | select(.id == "rc65-morning")] | length) == 1' >/dev/null \
    || fail 'authenticated contextual CLI workflow read failed after restart'
}

assert_populated_fixture() {
  curl -fsS "$base_url/api/health" | jq -e \
    '.ok == true and .readiness.ready == true
      and (.readiness.stores.agents >= 1)
      and (.readiness.stores.templates >= 2)
      and (.readiness.stores.groups >= 1)
      and (.readiness.stores.workflows >= 3)' >/dev/null \
    || fail 'health did not prove populated persistent stores readable'

  curl -fsS "$base_url/api/groups" | jq -e \
    '.groups | any(.name == "RC65 Persistence Group" and .members == ["rc-image-reuse-probe"])' >/dev/null \
    || fail 'persistent group did not survive restart'

  workflows="$(curl -fsS "$base_url/api/workflows")" || fail 'workflow list request failed'
  printf '%s' "$workflows" | jq -e \
    '[.workflows[] | select(.id == "rc65-morning" and .schedule == "30 9 * * *")] | length == 1' >/dev/null \
    || fail '30 9 * * * workflow did not survive restart'
  printf '%s' "$workflows" | jq -e \
    '[.workflows[] | select(.id == "rc65-two-hour" and .schedule == "0 */2 * * *")] | length == 1' >/dev/null \
    || fail '0 */2 * * * workflow did not survive restart'
  printf '%s' "$workflows" | jq -e \
    '[.workflows[] | select(.id == "rc65-invalid-canary" and .schedule == "invalid cron")] | length == 1' >/dev/null \
    || fail 'invalid schedule canary did not remain readable'

  scheduler=''
  for _ in $(seq 1 45); do
    scheduler="$(curl -fsS "$base_url/api/system" | jq -c '.scheduler')" || true
    status="$(printf '%s' "$scheduler" | jq -r '.status // empty' 2>/dev/null || true)"
    [ "$status" != 'running' ] && [ "$status" != 'idle' ] && break
    sleep 1
  done
  printf '%s' "$scheduler" | jq -e \
    '.status == "degraded"
      and ([.failures[] | select(.workflowId == "rc65-invalid-canary")] | length == 1)
      and ([.failures[] | select(.workflowId == "rc65-morning" or .workflowId == "rc65-two-hour")] | length == 0)' >/dev/null \
    || fail "scheduler diagnostics did not isolate the invalid schedule: $scheduler"

  cron_jobs="$("$container_cli" exec "$container_name" openclaw cron list --json --all)" \
    || fail 'OpenClaw cron list failed after populated restart'
  # Dashboard owns scheduling; legacy Gateway jobs would execute workflows twice.
  printf '%s' "$cron_jobs" | jq -e \
    '[(.jobs // .)[] | select(.name == "clawmax-rc65-morning-rc-image-reuse-probe" or .name == "clawmax-rc65-two-hour-rc-image-reuse-probe")] | length == 0' >/dev/null \
    || fail 'legacy Gateway workflow cron registrations survived cleanup'
  scheduler_logs="$("$container_cli" logs "$container_name" 2>&1)" \
    || fail 'could not inspect local scheduler startup evidence'
  for registration in \
    '[Scheduler] Scheduled rc65-morning: 30 9 * * * (UTC)' \
    '[Scheduler] Scheduled rc65-two-hour: 0 */2 * * * (UTC)'; do
    [ "$(printf '%s\n' "$scheduler_logs" | grep -Fc "$registration")" = 1 ] \
      || fail "local cron registration missing or duplicated: $registration"
  done
  if printf '%s\n' "$scheduler_logs" | grep -Fq '[Scheduler] Scheduled rc65-invalid-canary:'; then
    fail 'invalid schedule canary was registered locally'
  fi

  "$container_cli" exec "$container_name" test -s /app/DATA/.home/.openclaw/openclaw.json \
    || fail 'OpenClaw state did not survive restart'
  "$container_cli" exec "$container_name" test -s /app/DATA/.home/.openclaw/state/openclaw.sqlite \
    || fail 'OpenClaw SQLite state did not survive restart'
  assert_agent_session_state
}

verify_cognee_upgrade
"$container_cli" volume create "$volume_name" >/dev/null
node "$script_dir/mock-ollama-server.mjs" "$mock_ollama_port" >/tmp/clawmax-mock-ollama.log 2>&1 &
mock_ollama_pid=$!
for _ in $(seq 1 20); do
  curl -fsS "http://127.0.0.1:${mock_ollama_port}/api/tags" >/dev/null 2>&1 && break
  sleep 1
done
curl -fsS "http://127.0.0.1:${mock_ollama_port}/api/tags" >/dev/null \
  || fail 'mock Ollama server did not become ready'
start_dashboard

assert_instance_cli_api
provision_agent
assert_one_ordered_agent
initial_generation="$(curl -fsS "$base_url/api/agents" | jq -r '.agents[] | select(.id == "rc-image-reuse-probe") | .generation')"
assert_gateway_chat

delete_response="$(curl -fsS -X DELETE \
  -H 'Content-Type: application/json' \
  -d '{"removeStateDir":true}' \
  "$base_url/api/agents/rc-image-reuse-probe")" || fail 'remove-state request failed'
printf '%s' "$delete_response" | jq -e '.ok == true and (.errors | length) == 0' >/dev/null \
  || fail "remove-state did not prove complete cleanup: $delete_response"

absent_response="$(curl -fsS "$base_url/api/agents")" || fail 'post-removal agent list request failed'
printf '%s' "$absent_response" | jq -e '[.agents[] | select(.id == "rc-image-reuse-probe")] | length == 0' >/dev/null \
  || fail "removed agent remained visible: $absent_response"

stale_status="$(curl -sS -o /tmp/clawmax-stale-agent-chat.json -w '%{http_code}' \
  -H 'Content-Type: application/json' \
  -H "X-ClawMax-Agent-Generation: $initial_generation" \
  -d '{"message":"This deleted agent must not execute."}' \
  "$base_url/api/agents/rc-image-reuse-probe/chat")"
[ "$stale_status" = '410' ] || fail "deleted agent chat returned HTTP $stale_status instead of 410"
jq -e '.code == "AGENT_GONE"' /tmp/clawmax-stale-agent-chat.json >/dev/null \
  || fail 'deleted agent chat did not return the bounded AGENT_GONE result'

provision_agent
assert_one_ordered_agent
recreated_generation="$(curl -fsS "$base_url/api/agents" | jq -r '.agents[] | select(.id == "rc-image-reuse-probe") | .generation')"
[ "$recreated_generation" != "$initial_generation" ] || fail 'same-ID recreation reused the deleted agent generation'
stale_generation_status="$(curl -sS -o /tmp/clawmax-stale-generation-chat.json -w '%{http_code}' \
  -H 'Content-Type: application/json' \
  -H "X-ClawMax-Agent-Generation: $initial_generation" \
  -d '{"message":"This stale chat panel must not execute."}' \
  "$base_url/api/agents/rc-image-reuse-probe/chat")"
[ "$stale_generation_status" = '410' ] || fail "stale generation chat returned HTTP $stale_generation_status instead of 410"
jq -e '.code == "STALE_AGENT_GENERATION"' /tmp/clawmax-stale-generation-chat.json >/dev/null \
  || fail 'stale generation chat did not return the bounded generation-mismatch result'
# The first chat session belonged to the agent state intentionally removed
# above. Generate fresh session state for the recreated agent so the restart
# assertion proves persistence instead of expecting deleted state to return.
assert_gateway_chat
assert_agent_session_state

agent_template='{"name":"RC Image Agent Persistence","type":"agent","version":"1.0.0","agents":[{"id":"persistent-agent-template","role":"image persistence probe"}]}'
org_template='{"name":"RC Image Organization Persistence","type":"organization","version":"1.0.0","agents":[{"id":"persistent-org-agent","role":"image persistence probe"}]}'

curl -fsS -X PUT -H 'Content-Type: application/json' -d "$agent_template" \
  "$base_url/api/templates/agents/rc-image-agent-persistence" \
  | jq -e '.ok == true' >/dev/null || fail 'custom agent template was not saved'
curl -fsS -X PUT -H 'Content-Type: application/json' -d "$org_template" \
  "$base_url/api/templates/organizations/rc-image-organization-persistence" \
  | jq -e '.ok == true' >/dev/null || fail 'custom organization template was not saved'

curl -fsS -X POST -H 'Content-Type: application/json' \
  -d '{"name":"RC65 Persistence Group","description":"RC65 populated-state fixture","tags":["acceptance"],"members":["rc-image-reuse-probe"],"channels":[]}' \
  "$base_url/api/groups" | jq -e '.ok == true' >/dev/null \
  || fail 'persistent group was not created'

for workflow_payload in \
  '{"id":"rc65-morning","name":"RC65 Morning","description":"RC65 cron fixture","schedule":"30 9 * * *","timezone":"UTC","enabled":true,"executionMode":"automated","targeting":{"agents":["rc-image-reuse-probe"],"groups":[],"communities":[],"tags":[]},"content":"Reply with the acceptance status."}' \
  '{"id":"rc65-two-hour","name":"RC65 Two Hour","description":"RC65 cron fixture","schedule":"0 */2 * * *","timezone":"UTC","enabled":true,"executionMode":"automated","targeting":{"agents":["rc-image-reuse-probe"],"groups":[],"communities":[],"tags":[]},"content":"Reply with the acceptance status."}' \
  '{"id":"rc65-invalid-canary","name":"RC65 Invalid Canary","description":"RC65 invalid schedule fixture","schedule":"15 3 * * *","timezone":"UTC","enabled":true,"executionMode":"automated","targeting":{"agents":["rc-image-reuse-probe"],"groups":[],"communities":[],"tags":[]},"content":"This schedule must not block startup."}'
do
  curl -fsS -X POST -H 'Content-Type: application/json' -d "$workflow_payload" \
    "$base_url/api/workflows" | jq -e '.id' >/dev/null \
    || fail "persistent workflow was not created: $workflow_payload"
done

"$container_cli" exec "$container_name" node -e \
  'const fs=require("fs");const p="/app/DATA/.home/.openclaw/workspaces/acceptance/WORKFLOWS/rc65-invalid-canary.md";const s=fs.readFileSync(p,"utf8");fs.writeFileSync(p,s.replace(/^schedule:.*$/m,"schedule: invalid cron"));' \
  || fail 'invalid schedule canary could not be staged'

execution_id="$(curl -fsS -X POST -H 'Content-Type: application/json' -d '{}' \
  "$base_url/api/workflows/rc65-morning/trigger" | jq -r '.executionId // empty')"
[ -n "$execution_id" ] || fail 'workflow execution did not start'
execution_status=''
for _ in $(seq 1 120); do
  execution_status="$(curl -fsS "$base_url/api/workflows/rc65-morning/executions/$execution_id" | jq -r '.status // empty')" || true
  [ "$execution_status" = 'completed' ] && break
  [ "$execution_status" = 'failed' ] && fail 'workflow execution failed'
  sleep 1
done
[ "$execution_status" = 'completed' ] || fail "workflow execution did not complete (status=${execution_status:-unknown})"

# Replace the runtime container while retaining only its mounted data volume.
stop_dashboard
start_dashboard

curl -fsS "$base_url/api/templates/agents/rc-image-agent-persistence" \
  | jq -e '.type == "agent" and .name == "RC Image Agent Persistence"' >/dev/null \
  || fail 'custom agent template did not survive image replacement'
curl -fsS "$base_url/api/templates/organizations/rc-image-organization-persistence" \
  | jq -e '.type == "organization" and .name == "RC Image Organization Persistence"' >/dev/null \
  || fail 'custom organization template did not survive image replacement'
assert_one_ordered_agent
assert_populated_fixture
assert_instance_cli_persistence
assert_gateway_chat

# A forced replacement has an unknown remote owner until its five-minute lease
# expires. Never weaken the 40s fresh/graceful gate or clear the persisted lease.
report_gateway_lease before_forced_replacement
"$container_cli" rm -f "$container_name" >/dev/null
report_gateway_lease after_forced_replacement
start_dashboard 360
assert_one_ordered_agent
assert_populated_fixture
assert_instance_cli_persistence
assert_gateway_chat

echo "container-agent-lifecycle-smoke.sh: lifecycle, persistence, graceful restart <=40s, and forced-replacement recovery <=360s passed for ${platform}"
