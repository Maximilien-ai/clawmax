import { detectGatewayDiagnostics } from './gatewayDiagnostics'

const GREEN = '\x1b[32m'
const RED = '\x1b[31m'
const YELLOW = '\x1b[33m'
const RESET = '\x1b[0m'

let testsPassed = 0
let testsFailed = 0

function test(name: string, fn: () => void) {
  try {
    fn()
    console.log(`${GREEN}✓${RESET} ${name}`)
    testsPassed++
  } catch (err: any) {
    console.log(`${RED}✗${RESET} ${name}`)
    console.log(`  Error: ${err.message}`)
    testsFailed++
  }
}

function assert(condition: boolean, message: string) {
  if (!condition) throw new Error(message)
}

console.log(`\n${YELLOW}=== Gateway Diagnostics Test Suite ===${RESET}\n`)

test('detects gateway restart loop from token mismatch and port conflict logs', () => {
  const result = detectGatewayDiagnostics([
    'ws unauthorized ... reason=token_mismatch',
    'config change requires gateway restart (gateway.auth.token, gateway.tailscale)',
    'received SIGUSR1; restarting',
    'gateway already running',
    'Port 18789 is already in use',
  ])

  assert(result?.title === 'Gateway Restart Loop Detected', `Unexpected title: ${result?.title}`)
  assert(result?.severity === 'critical', `Unexpected severity: ${result?.severity}`)
})

test('detects session drift from token mismatch and websocket close', () => {
  const result = detectGatewayDiagnostics([
    'ws unauthorized ... reason=token_mismatch',
    'gateway connection closed before status completed',
  ])

  assert(result?.title === 'Gateway Session Drift Detected', `Unexpected title: ${result?.title}`)
  assert(result?.severity === 'warning', `Unexpected severity: ${result?.severity}`)
})

test('detects plugin verification failure from structured status response', () => {
  const result = detectGatewayDiagnostics([], {
    code: 'gateway_plugin_verification_failed',
    error: 'OpenClaw plugin verification failed for plugin "codex" (requires explicit capability consent and corrupted or missing managed plugin package files).',
    hint: `Review the plugin's declared capabilities and run 'openclaw plugins install codex --accept-capabilities' or 'openclaw update repair' (or disable/uninstall "codex"), then restart the gateway.`,
    plugins: ['codex'],
  })

  assert(result?.title === 'Gateway Blocked by Plugin Verification', `Unexpected title: ${result?.title}`)
  assert(result?.severity === 'critical', `Unexpected severity: ${result?.severity}`)
  assert(result?.detail.includes('codex'), `Expected plugin name in detail: ${result?.detail}`)
  assert(result?.hint.includes('--accept-capabilities'), `Expected explicit repair hint: ${result?.hint}`)
})

test('detects plugin verification failure from raw gateway logs', () => {
  const result = detectGatewayDiagnostics([
    'OpenClaw plugin verification failed; refusing to report the gateway ready.',
    '- Plugin "codex" requires capability consent; rerun with --accept-capabilities.',
    '- Failed to repair managed npm OpenClaw host peer links: failed to parse package.json: SyntaxError: Unexpected end of JSON input',
  ])

  assert(result?.title === 'Gateway Blocked by Plugin Verification', `Unexpected title: ${result?.title}`)
  assert(result?.severity === 'critical', `Unexpected severity: ${result?.severity}`)
  assert(result?.detail.includes('plugin "codex"'), `Expected extracted plugin in detail: ${result?.detail}`)
  assert(result?.detail.includes('corrupted or missing managed package files'), `Expected package corruption detail: ${result?.detail}`)
  assert(result?.hint.includes('openclaw plugins install codex --accept-capabilities'), `Expected install repair hint: ${result?.hint}`)
})

test('returns null for ordinary healthy logs', () => {
  const result = detectGatewayDiagnostics([
    'gateway started',
    'status ok',
    'logs tail connected',
  ])

  assert(result === null, 'Expected no diagnostics for healthy logs')
})

console.log(`\n${YELLOW}=== Test Summary ===${RESET}`)
console.log(`${GREEN}Passed: ${testsPassed}${RESET}`)
console.log(`${RED}Failed: ${testsFailed}${RESET}`)

if (testsFailed > 0) {
  console.log(`\n${RED}Some tests failed${RESET}`)
  process.exit(1)
}

console.log(`\n${GREEN}All tests passed! ✓${RESET}`)
