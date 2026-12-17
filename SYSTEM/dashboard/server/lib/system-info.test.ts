import assert from 'assert'
import { buildSystemInfoPayload } from './system-info'

function run() {
  const payload = buildSystemInfoPayload({
    workspace: '/tmp/workspace',
    hostname: 'test-host',
    platform: 'linux',
    agents: [
      { status: 'online', paused: false },
      { status: 'offline', paused: false },
      { status: 'online', paused: true },
    ],
    version: '1.6.6',
    instanceLabel: 'On-Prem',
    gitBranch: 'main',
    deploymentKind: 'onprem',
    managedRuntime: true,
    ollamaEnabled: true,
    defaultOllamaBaseUrl: 'http://host.containers.internal:11434',
    defaultOpenAiCompatibleBaseUrl: 'http://host.containers.internal:1234/v1',
    maintenanceBanner: null,
    hostAgentStatus: null,
    runtimeIdentity: {
      instanceKey: 'instance-a',
      machineId: 'machine-1',
      machineName: 'machine-name',
    },
    orgName: 'Demo Org',
  })

  assert.strictEqual(payload.platform, 'linux')
  assert.strictEqual(payload.agentCount, 3)
  assert.strictEqual(payload.activeAgentCount, 2)
  assert.strictEqual(payload.pausedAgentCount, 1)
  assert.strictEqual(payload.onlineCount, 1)
  assert.strictEqual(payload.instanceLabel, 'On-Prem')
  assert.strictEqual(payload.deploymentKind, 'onprem')
  assert.strictEqual(payload.defaultOllamaBaseUrl, 'http://host.containers.internal:11434')
  assert.strictEqual(payload.orgName, 'Demo Org')
  assert.strictEqual(payload.gatewayDiagnostic, null)

  const blockedPayload = buildSystemInfoPayload({
    workspace: '/tmp/workspace',
    hostname: 'test-host',
    platform: 'linux',
    agents: [],
    version: '2.0.0',
    instanceLabel: 'On-Prem',
    gitBranch: 'main',
    deploymentKind: 'onprem',
    managedRuntime: true,
    ollamaEnabled: false,
    defaultOllamaBaseUrl: '',
    defaultOpenAiCompatibleBaseUrl: '',
    maintenanceBanner: null,
    hostAgentStatus: null,
    gatewayDiagnostic: {
      code: 'gateway_plugin_verification_failed',
      plugins: ['codex'],
      requiresCapabilityConsent: true,
      hasCorruptedPackage: true,
      summary: 'OpenClaw plugin verification failed for plugin "codex" (requires explicit capability consent and corrupted or missing managed plugin package files).',
      hint: `Review the plugin's declared capabilities and run 'openclaw plugins install codex --accept-capabilities' or 'openclaw update repair' (or disable/uninstall "codex"), then restart the gateway.`,
    },
    runtimeIdentity: {
      instanceKey: 'instance-a',
      machineId: 'machine-1',
      machineName: 'machine-name',
    },
    orgName: 'Demo Org',
  })
  assert.strictEqual(blockedPayload.gatewayDiagnostic?.code, 'gateway_plugin_verification_failed')
  assert.deepStrictEqual(blockedPayload.gatewayDiagnostic?.plugins, ['codex'])

  console.log('system-info.test.ts: 12 tests passed')
}

run()
