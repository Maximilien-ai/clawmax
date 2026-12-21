#!/bin/sh
set -eu

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DOCKERFILE="$ROOT_DIR/Dockerfile"
VERSION_HELPER="$ROOT_DIR/SYSTEM/openclaw-version.sh"
TEST_WRAPPER="$ROOT_DIR/SYSTEM/test-with-server.sh"
TEST_IMAGE_WORKFLOW="$ROOT_DIR/.github/workflows/test-container-image.yml"
RUNTIME_INSTALLER="$ROOT_DIR/SYSTEM/install-runtime-clis.sh"

[ -f "$VERSION_HELPER" ] || {
  echo "Expected version helper to exist: $VERSION_HELPER" >&2
  exit 1
}

. "$VERSION_HELPER"

[ -n "${CLAWMAX_OPENCLAW_TARGET:-}" ] || {
  echo "Expected CLAWMAX_OPENCLAW_TARGET to be set by version helper" >&2
  exit 1
}

assert_contains() {
  needle="$1"
  if ! grep -F "$needle" "$DOCKERFILE" >/dev/null 2>&1; then
    echo "Expected Dockerfile to contain: $needle" >&2
    exit 1
  fi
}

assert_contains "openclaw_pnpm_version=\"\$(node -p"
assert_contains "npm install -g \"pnpm@\${openclaw_pnpm_version}\""
assert_contains "test \"\$(pnpm --version)\" = \"\${openclaw_pnpm_version}\""
if grep -F "RUN npm install -g pnpm" "$DOCKERFILE" >/dev/null 2>&1; then
  echo "Expected OpenClaw builder pnpm install to be version-pinned" >&2
  exit 1
fi
assert_contains "ARG OPENCLAW_GIT_REF=$CLAWMAX_OPENCLAW_TARGET"
assert_contains "retry() { \\"
assert_contains "retry 3 5 pnpm install --frozen-lockfile --ignore-scripts;"
assert_contains "retry 3 5 npm ci --legacy-peer-deps --ignore-scripts;"
assert_contains "RUN npm run build:docker"
assert_contains "git ca-certificates python3 make g++ procps"
assert_contains "RUN command -v ps && ps -eL -o pgid=,state= >/dev/null"
assert_contains "COPY SYSTEM/patch-openclaw-fs-safe.mjs /tmp/patch-openclaw-fs-safe.mjs"
assert_contains "COPY SYSTEM/patch-openclaw-roster-removal.mjs /tmp/patch-openclaw-roster-removal.mjs"
assert_contains "RUN node /tmp/patch-openclaw-roster-removal.mjs /opt/openclaw-src"
assert_contains "COPY SYSTEM/patch-openclaw-startup-validation.mjs /tmp/patch-openclaw-startup-validation.mjs"
assert_contains "RUN node /tmp/patch-openclaw-startup-validation.mjs /opt/openclaw-src"
assert_contains "RUN node /tmp/patch-openclaw-fs-safe.mjs /opt/openclaw-src"
assert_contains "RUN pnpm --config.ignore-scripts=true pack"
assert_contains "RUN node ./SYSTEM/dashboard/openclaw-schema-gate.cjs --verify-runtime /usr/local/lib/node_modules/openclaw"
assert_contains "COPY SYSTEM/configure-openclaw-packaging.mjs /tmp/configure-openclaw-packaging.mjs"
assert_contains "RUN node /tmp/configure-openclaw-packaging.mjs /opt/openclaw-src"
assert_contains "COPY SYSTEM/ensure-openclaw-default-plugins.sh /tmp/ensure-openclaw-default-plugins.sh"
assert_contains "HOME=/app /tmp/ensure-openclaw-default-plugins.sh"
assert_contains "RUN node scripts/postinstall-bundled-plugins.mjs \\"
for channel in whatsapp discord telegram slack; do
  assert_contains "\"$channel\""
done
assert_contains "ARG BUILDPLATFORM"
assert_contains "ARG TARGETPLATFORM"
node "$ROOT_DIR/SYSTEM/node-runtime-pin.cjs"
assert_contains "    gpg \\"
assert_contains "COPY SYSTEM/install-1password-cli.sh ./SYSTEM/install-1password-cli.sh"
assert_contains "RUN command -v gpg >/dev/null && sh -n ./SYSTEM/install-1password-cli.sh"
assert_contains "    coreutils \\"
assert_contains "ARG TARGETARCH"
assert_contains '    tini \'
grep -Fq 'exec /usr/bin/tini -- "$0" "$@"' "$ROOT_DIR/SYSTEM/dashboard/docker-entrypoint.sh" \
  || { echo "Expected wrapped container entrypoints to install a child-reaping init" >&2; exit 1; }
assert_contains "ARG OPENCLAW_CODEX_APP_SERVER_VERSION=0.158.0"
assert_contains 'npm install -g --include=optional "@openai/codex@${OPENCLAW_CODEX_APP_SERVER_VERSION}"'
assert_contains "require('/usr/local/lib/node_modules/@openai/codex/package.json').version"
assert_contains 'codex --version | grep -F "${OPENCLAW_CODEX_APP_SERVER_VERSION}"'
assert_contains "ENV OPENCLAW_CODEX_APP_SERVER_BIN=/usr/local/bin/codex"
assert_contains "COPY SYSTEM/cognee-bundle/harden.cjs /opt/clawmax-cognee/harden.cjs"
assert_contains "RUN node /opt/clawmax-cognee/harden.cjs"
assert_contains 'ENV OPENCLAW_CODEX_APP_SERVER_VERSION=${OPENCLAW_CODEX_APP_SERVER_VERSION}'
assert_contains "ARG QBO_VERSION=0.6.1"
assert_contains "ARG QBO_LINUX_AMD64_SHA256=ce7774c7c641b1c6fe356e2e522465fbf16d80bce0a87fd2c8027774e2a46f31"
assert_contains "ARG QBO_LINUX_ARM64_SHA256=150cdb50c2dacc8c990c3594b358dcd84f2336de31cad73de266bbdf32b3d4e0"
assert_contains 'qbo_archive="qbo-cli_${QBO_VERSION}_linux_${TARGETARCH}.tar.gz"'
assert_contains 'echo "${qbo_sha256}  /tmp/${qbo_archive}" | sha256sum -c -'
assert_contains "install -m 0755 /tmp/qbo-cli/qbo /usr/local/bin/qbo"
assert_contains "install -m 0644 /tmp/qbo-cli/LICENSE /usr/share/doc/qbo-cli/LICENSE"
assert_contains "qbo --json schema"
assert_contains "'.name == \"qbo\" and .version == \$expected'"
assert_contains "retry 3 5 npm ci --legacy-peer-deps;"
assert_contains "retry 3 5 npm ci --omit=dev --legacy-peer-deps;"
assert_contains "COPY SKILLS/custom/clawmax-resend ./SKILLS/custom/clawmax-resend"
assert_contains "COPY SKILLS/custom/clawmax-workspace-ls ./SKILLS/custom/clawmax-workspace-ls"
assert_contains "COPY SKILLS/custom/workspace-ls ./SKILLS/custom/workspace-ls"
assert_contains "COPY SKILLS/custom/clawmax-secret-test ./SKILLS/custom/clawmax-secret-test"
assert_contains "COPY SKILLS/custom/clawmax-mail ./SKILLS/custom/clawmax-mail"
assert_contains "COPY SYSTEM/dashboard/clawmax-resend-send /usr/local/bin/clawmax-resend-send"
assert_contains "COPY SYSTEM/dashboard/clawmax-skill-run /usr/local/bin/clawmax-skill-run"
assert_contains "COPY SYSTEM/dashboard/clawmax-mail-run /usr/local/bin/clawmax-mail-run"
assert_contains "COPY SYSTEM/dashboard/openclaw-auth-store.mjs ./SYSTEM/dashboard/openclaw-auth-store.mjs"
assert_contains "ARG CLAWMAX_ENABLED_PLUGINS="
assert_contains 'ENV CLAWMAX_ENABLED_PLUGINS=${CLAWMAX_ENABLED_PLUGINS}'

grep -Fq 'TEST_PLUGIN_IDS="plugin-evals,plugin-guardrails,plugin-resource-plans,clawmax-lifecycle,plugin-review-notes"' "$TEST_WRAPPER" \
  || { echo "Expected local test wrapper to enable synthetic plugins" >&2; exit 1; }
grep -Fq 'CLAWMAX_ENABLED_PLUGINS=clawmax-lifecycle,plugin-review-notes' "$TEST_IMAGE_WORKFLOW" \
  || { echo "Expected public test images to enable only public product plugins" >&2; exit 1; }
grep -Fq 'test "$OPENCLAW_CODEX_APP_SERVER_BIN" = /usr/local/bin/codex' "$TEST_IMAGE_WORKFLOW" \
  || { echo "Expected public image validation to exercise the configured Codex app-server binary" >&2; exit 1; }
test "$(grep -Fc '*0.158.0*)' "$TEST_IMAGE_WORKFLOW")" -eq 2 \
  || { echo "Expected public image validation to enforce the pinned Codex app-server version" >&2; exit 1; }

assert_not_contains() {
  needle="$1"
  if grep -F "$needle" "$DOCKERFILE" >/dev/null 2>&1; then
    echo "Expected Dockerfile to NOT contain: $needle" >&2
    exit 1
  fi
}

assert_not_contains "RUN npm pack --ignore-scripts"

# Factory Droid must be genuinely pinned via a checksum-verified direct
# download keyed off FACTORY_DROID_VERSION, not the mutable curl|sh
# installer piped straight into the image (see Dockerfile comment).
assert_not_contains "curl -fsSL https://app.factory.ai/cli | sh"
assert_contains "ARG FACTORY_DROID_VERSION=0.158.0"
assert_contains "ARG FACTORY_DROID_AMD64_SHA256=f64a55bb6d314c8d925063ce741c97796208ef0facdd4b4f1881a358acb668d8"
assert_contains "ARG FACTORY_DROID_AMD64_BASELINE_SHA256=891325d02d7c013188ffc49b0c9654c539e1dd637f27f302bb41e5e888fb714f"
assert_contains "ARG FACTORY_DROID_ARM64_SHA256=fe9d06b4c0136add0619d964afb3dac2cc9b13ac6c0e448f11691d749203c584"
grep -Fq 'FACTORY_DROID_AMD64_SHA256="${FACTORY_DROID_AMD64_SHA256:-f64a55bb6d314c8d925063ce741c97796208ef0facdd4b4f1881a358acb668d8}"' "$RUNTIME_INSTALLER" \
  || { echo "Expected CI installer to share the pinned AMD64 Droid checksum" >&2; exit 1; }
grep -Fq 'FACTORY_DROID_AMD64_BASELINE_SHA256="${FACTORY_DROID_AMD64_BASELINE_SHA256:-891325d02d7c013188ffc49b0c9654c539e1dd637f27f302bb41e5e888fb714f}"' "$RUNTIME_INSTALLER" \
  || { echo "Expected CI installer to share the pinned baseline AMD64 Droid checksum" >&2; exit 1; }
grep -Fq 'FACTORY_DROID_ARM64_SHA256="${FACTORY_DROID_ARM64_SHA256:-fe9d06b4c0136add0619d964afb3dac2cc9b13ac6c0e448f11691d749203c584}"' "$RUNTIME_INSTALLER" \
  || { echo "Expected CI installer to share the pinned ARM64 Droid checksum" >&2; exit 1; }
assert_contains 'droid_url="https://downloads.factory.ai/factory-cli/releases/${FACTORY_DROID_VERSION}/linux/${droid_arch}${droid_suffix}/droid"'
assert_contains "curl -fsSL -o /tmp/droid \"\$droid_url\""
assert_not_contains 'curl -fsSL -o /tmp/droid.sha256'
assert_contains 'actual_sha="$(sha256sum /tmp/droid | awk '"'"'{print $1}'"'"')"'
assert_contains '[ -n "$droid_expected_sha" ] && [ "$actual_sha" = "$droid_expected_sha" ]'
assert_contains 'droid" --version | grep -F "${FACTORY_DROID_VERSION}"'

node "$ROOT_DIR/SYSTEM/configure-openclaw-packaging.test.mjs"
echo "dockerfile openclaw builder tests passed"
