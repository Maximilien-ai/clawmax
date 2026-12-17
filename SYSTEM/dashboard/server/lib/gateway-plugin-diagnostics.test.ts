import assert from 'assert'
import fs from 'fs'
import os from 'os'
import path from 'path'
import {
  parseGatewayPluginVerificationLog,
  readGatewayPluginVerificationFailure,
} from './gateway-plugin-diagnostics'

let passed = 0
let failed = 0

function test(name: string, fn: () => void) {
  try {
    fn()
    console.log(`✓ ${name}`)
    passed++
  } catch (err: any) {
    console.error(`✗ ${name}`)
    console.error(`  ${err?.message || err}`)
    failed++
  }
}

const REAL_CODEX_FAILURE = `
◇  Doctor warnings ─────────────────────────────────────────────────────────────────────────────────╮
│  - Plugin "codex" requires capability consent; rerun with --accept-capabilities.                  │
│  - Failed to repair managed npm OpenClaw host peer links: failed to parse package.json:           │
│    SyntaxError: Unexpected end of JSON input                                                      │
│  - Plugin "codex" failed post-core payload smoke check (missing-package-json):                    │
│    package.json is missing under /app/DATA/.home/.openclaw/npm/projects/openclaw-codex/codex      │
├───────────────────────────────────────────────────────────────────────────────────────────────────╯
OpenClaw plugin verification failed; refusing to report the gateway ready.
- Plugin "codex" requires capability consent; rerun with --accept-capabilities. Run \`openclaw update repair\` to retry plugin repair.
- Failed to repair managed npm OpenClaw host peer links: failed to parse package.json: SyntaxError: Unexpected end of JSON input
Resolve the plugin verification errors above, then restart the Gateway.
`

test('parses real OpenClaw plugin verification failure with consent and package corruption', () => {
  const diagnostic = parseGatewayPluginVerificationLog(REAL_CODEX_FAILURE)
  assert(diagnostic !== null, 'Expected diagnostic to be detected')
  assert.strictEqual(diagnostic.code, 'gateway_plugin_verification_failed')
  assert.deepStrictEqual(diagnostic.plugins, ['codex'])
  assert.strictEqual(diagnostic.requiresCapabilityConsent, true)
  assert.strictEqual(diagnostic.hasCorruptedPackage, true)
  assert(diagnostic.summary.includes('plugin "codex"'), `Unexpected summary: ${diagnostic.summary}`)
  assert(diagnostic.summary.includes('explicit capability consent'), `Expected consent mention: ${diagnostic.summary}`)
  assert(diagnostic.summary.includes('corrupted or missing managed plugin package files'), `Expected package mention: ${diagnostic.summary}`)
  assert(diagnostic.hint.includes('openclaw plugins install codex --accept-capabilities'), `Unexpected hint: ${diagnostic.hint}`)
  assert(!diagnostic.summary.includes('/app/DATA'), 'Summary must not leak raw container file paths')
})

test('parses consent-only failure without package corruption', () => {
  const diagnostic = parseGatewayPluginVerificationLog(`
OpenClaw plugin verification failed; refusing to report the gateway ready.
- Plugin "google-meet" requires capability consent. Use openclaw plugins enable with --accept-capabilities, then retry.
Resolve the plugin verification errors above, then restart the Gateway.
`)
  assert(diagnostic !== null)
  assert.deepStrictEqual(diagnostic.plugins, ['google-meet'])
  assert.strictEqual(diagnostic.requiresCapabilityConsent, true)
  assert.strictEqual(diagnostic.hasCorruptedPackage, false)
  assert(diagnostic.hint.includes('openclaw plugins enable google-meet --accept-capabilities'))
})

test('returns null when failure is superseded by a later successful gateway start', () => {
  const diagnostic = parseGatewayPluginVerificationLog(`
${REAL_CODEX_FAILURE}
[gateway] listening on ws://127.0.0.1:18789
`)
  assert.strictEqual(diagnostic, null)
})

test('isolates only the latest failure block without leaking plugins from an earlier failure', () => {
  const diagnostic = parseGatewayPluginVerificationLog(`
OpenClaw plugin verification failed; refusing to report the gateway ready.
- Plugin "older-plugin" requires capability consent.
Resolve the plugin verification errors above, then restart the Gateway.
OpenClaw plugin verification failed; refusing to report the gateway ready.
- Plugin "codex" requires capability consent.
Resolve the plugin verification errors above, then restart the Gateway.
`)
  assert(diagnostic !== null)
  assert.deepStrictEqual(diagnostic.plugins, ['codex'])
})

test('reads bounded tail from a large log file and returns null when file is missing', () => {
  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-plugin-diag-'))
  try {
    const missing = readGatewayPluginVerificationFailure(path.join(tmpDir, 'does-not-exist.log'))
    assert.strictEqual(missing, null)

    const logFile = path.join(tmpDir, 'openclaw-gateway.log')
    const padding = 'healthy log line\n'.repeat(3000) // > 50 KB
    fs.writeFileSync(logFile, `${padding}\n${REAL_CODEX_FAILURE}`, 'utf-8')
    const diagnostic = readGatewayPluginVerificationFailure(logFile)
    assert(diagnostic !== null, 'Expected tail reader to detect failure at end of >50KB file')
    assert.deepStrictEqual(diagnostic.plugins, ['codex'])
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true })
  }
})

console.log(`\ngateway-plugin-diagnostics.test.ts: ${passed} passed, ${failed} failed`)
if (failed > 0) process.exit(1)
