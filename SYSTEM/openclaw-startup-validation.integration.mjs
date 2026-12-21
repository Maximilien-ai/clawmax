#!/usr/bin/env node
import assert from 'node:assert/strict'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import net from 'node:net'
import { execFile, spawn } from 'node:child_process'
import { promisify } from 'node:util'
import { pathToFileURL } from 'node:url'

const exec = promisify(execFile)
const args = process.argv.slice(2)
const option = name => { const i = args.indexOf(name); return i < 0 ? undefined : args[i + 1] }
const sdk = path.resolve(option('--sdk-root') || process.env.CLAWMAX_OPENCLAW_SOURCE_ROOT ||
  (process.env.OPENCLAW_BIN ? path.join(path.dirname(process.env.OPENCLAW_BIN), '../src') : ''))
assert.equal(JSON.parse(fs.readFileSync(path.join(sdk, 'package.json'), 'utf8')).version, '2026.9.7')
const selectedCase = option('--case')
const parent = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-startup-scope-')))
const records = []
const secretMarker = 'private-fixture-sentinel'

async function reservePort() {
  const server = net.createServer()
  await new Promise((resolve, reject) => { server.once('error', reject); server.listen(0, '127.0.0.1', resolve) })
  const port = server.address().port
  await new Promise(resolve => server.close(resolve))
  return port
}

function manifest(root) {
  const files = {}
  function visit(dir) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const file = path.join(dir, entry.name)
      if (entry.isDirectory()) visit(file)
      else if (entry.isFile()) files[path.relative(root, file)] = fs.readFileSync(file).toString('base64')
      else throw new Error('Unexpected fixture link')
    }
  }
  visit(root)
  return files
}

async function fixture(name, invalid = false) {
  const root = path.join(parent, name)
  const state = path.join(root, 'state')
  const plugin = path.join(state, 'extensions/startup-validity-fixture')
  const workspace = path.join(root, 'workspace')
  fs.mkdirSync(plugin, { recursive: true })
  fs.mkdirSync(workspace)
  fs.writeFileSync(path.join(root, 'preserved.bin'), secretMarker, { mode: 0o600 })
  fs.writeFileSync(path.join(plugin, 'package.json'), JSON.stringify({ name: 'startup-validity-fixture', version: '1.0.0', type: 'module', openclaw: { extensions: ['./index.js'] } }))
  fs.writeFileSync(path.join(plugin, 'openclaw.plugin.json'), JSON.stringify({ id: 'startup-validity-fixture', name: 'Synthetic fixture', configSchema: { type: 'object', additionalProperties: false, properties: { mode: { type: 'string', enum: ['safe'] } }, required: ['mode'] } }))
  fs.writeFileSync(path.join(plugin, 'index.js'), 'export default { id: "startup-validity-fixture", name: "Fixture", register() {} };\n')
  const port = await reservePort()
  const configPath = path.join(state, 'openclaw.json')
  const config = { gateway: { mode: 'local', bind: 'loopback', port, auth: { mode: 'token', token: '${FIXTURE_AUTH_TOKEN}' }, controlUi: { enabled: false } }, agents: { defaults: { workspace, heartbeat: { every: '0m' } } }, plugins: { allow: ['startup-validity-fixture'], entries: { 'startup-validity-fixture': { enabled: true, config: { mode: invalid ? secretMarker : 'safe' } } } }, browser: { enabled: false }, cron: { enabled: false } }
  fs.writeFileSync(configPath, JSON.stringify(config), { mode: 0o600 })
  const env = { PATH: process.env.PATH, TMPDIR: os.tmpdir(), HOME: root, USERPROFILE: root, OPENCLAW_HOME: root, OPENCLAW_STATE_DIR: state, OPENCLAW_CONFIG_PATH: configPath, OPENCLAW_WORKSPACE_DIR: workspace, OPENCLAW_NO_RESPAWN: '1', OPENCLAW_SKIP_CHANNELS: '1', OPENCLAW_DISABLE_BONJOUR: '1', NODE_NO_WARNINGS: '1', FIXTURE_AUTH_TOKEN: 'fixture-auth-A' }
  return { root, state, port, configPath, config, env }
}

const moduleUrl = relative => JSON.stringify(pathToFileURL(path.join(sdk, relative)).href)
for (const name of ['invalid', 'authored', 'environment', 'selection', 'valid']) {
  if (selectedCase && selectedCase !== name) continue
  const f = await fixture(name, name === 'invalid')
  const script = `
    import fs from 'node:fs';
    import path from 'node:path';
    const { selectGatewayRunEnvironment, prepareGatewayRunBootstrap, recheckGatewayRunBootstrap } = await import(${moduleUrl('src/cli/gateway-cli/pre-bootstrap.ts')});
    const { readConfigFileSnapshotWithPluginMetadata, readConfigFileSnapshot } = await import(${moduleUrl('src/config/config.ts')});
    const { ExitError } = await import(${moduleUrl('src/runtime.ts')});
    const errors = [];
    const runtime = { log() {}, error(message) { errors.push(String(message)); }, exit(code) { throw new ExitError(code); } };
    const params = { opts: {}, runtime };
    if (!await selectGatewayRunEnvironment(params) || !await prepareGatewayRunBootstrap(params)) throw new Error('Fixture preparation refused');
    const core = await readConfigFileSnapshot({ observe: false, isolateEnv: true, pluginValidation: 'core-only' });
    const full = await readConfigFileSnapshotWithPluginMetadata({ observe: false, isolateEnv: true });
    const scenario = ${JSON.stringify(name)};
    // Mutate AFTER the supplied full snapshot: a stale full snapshot must never
    // hide real authored/env/selection drift from the fresh core guard.
    if (scenario === 'authored') {
      const file = process.env.OPENCLAW_CONFIG_PATH;
      const config = JSON.parse(fs.readFileSync(file, 'utf8'));
      config.gateway.port += 1;
      fs.writeFileSync(file, JSON.stringify(config));
    }
    if (scenario === 'environment') process.env.FIXTURE_AUTH_TOKEN = 'fixture-auth-B';
    if (scenario === 'selection') {
      const alternate = path.join(process.env.OPENCLAW_STATE_DIR, 'alternate.json');
      fs.copyFileSync(process.env.OPENCLAW_CONFIG_PATH, alternate);
      process.env.OPENCLAW_CONFIG_PATH = alternate;
    }
    function inventory(root) {
      const files = {};
      function visit(dir) { for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
        const p = path.join(dir, e.name);
        if (e.isDirectory()) visit(p); else if (e.isFile()) files[path.relative(root, p)] = fs.readFileSync(p).toString('base64');
      } }
      visit(root); return files;
    }
    const before = inventory(process.env.HOME);
    let admitted = false, exitCode;
    try { admitted = await recheckGatewayRunBootstrap({ ...params, snapshot: full.snapshot }); }
    catch (error) { if (!(error instanceof ExitError)) throw error; exitCode = error.code; }
    const after = inventory(process.env.HOME);
    console.log('__RESULT__' + JSON.stringify({ coreValid: core.valid, fullValid: full.snapshot.valid, admitted, exitCode, errors, before, after }));
  `
  const initial = manifest(f.root)
  const result = await exec(process.execPath, ['--import', 'tsx', '--input-type=module', '--eval', script], { cwd: sdk, env: f.env, timeout: 90000, maxBuffer: 256 * 1024 })
  const line = result.stdout.split('\n').find(line => line.startsWith('__RESULT__'))
  assert(line, `Missing result for ${name}`)
  const data = JSON.parse(line.slice('__RESULT__'.length))
  assert.equal(data.coreValid, true)
  assert.equal(data.fullValid, name !== 'invalid')
  assert.deepEqual(data.after, data.before, `Guard changed fixture files for ${name}`)
  if (name === 'valid' || name === 'invalid' || name === 'environment') assert.deepEqual(manifest(f.root), initial, `Read/preparation changed state for ${name}`)
  assert(!data.errors.join('\n').includes(secretMarker), 'Guard leaked an issue value')
  assert(!data.errors.join('\n').includes(f.root), 'Guard leaked selected paths')
  if (name === 'valid') assert.equal(data.admitted, true)
  else {
    assert.equal(data.admitted, false)
    assert.equal(data.exitCode, 1)
    if (name === 'invalid') {
      assert.match(data.errors.join('\n'), /OPENCLAW_STARTUP_FULL_VALIDATION_REJECTED/)
      assert.match(data.errors.join('\n'), /classes=PLUGIN_CONFIG_SCHEMA/)
      assert(!data.errors.join('\n').includes('selected config changed'))
      assert(!data.errors.join('\n').includes('Retry startup'))
    } else assert.match(data.errors.join('\n'), /selected config changed/)
  }
  records.push({ scenario: name, admitted: data.admitted, exitCode: data.exitCode ?? 0, coreValid: data.coreValid, fullValid: data.fullValid, inventoryUnchanged: true, errorClassification: name === 'invalid' ? 'FULL_VALIDATION_REJECTED' : name === 'valid' ? 'ACCEPTED' : 'INPUT_DRIFT_REFUSED' })
  console.log(`PASS ${name}: preserved fixture inventory, bounded refusal/admission`)
}

if (!selectedCase || selectedCase === 'startup') {
  const f = await fixture('startup')
  const before = manifest(f.root)
  const logPath = path.join(parent, 'valid-startup.log')
  const log = fs.openSync(logPath, 'w', 0o600)
  const child = spawn(process.execPath, ['--import', 'tsx', 'src/entry.ts', 'gateway', 'run', '--port', String(f.port), '--bind', 'loopback'], { cwd: sdk, env: f.env, detached: true, stdio: ['ignore', log, log] })
  try {
    const deadline = Date.now() + 90000
    let ready = false
    while (Date.now() < deadline) {
      if (child.exitCode !== null || child.signalCode !== null) throw new Error(`Valid startup exited; private fixture log: ${logPath}`)
      try {
        const r = await fetch(`http://127.0.0.1:${f.port}/health`, { signal: AbortSignal.timeout(1000) })
        if (r.ok) { ready = true; break }
      } catch { /* bounded fresh-fixture readiness */ }
      await new Promise(resolve => setTimeout(resolve, 500))
    }
    assert(ready, `Valid startup timed out; private fixture log: ${logPath}`)
    const rpc = await exec(process.execPath, ['--import', 'tsx', 'src/entry.ts', 'gateway', 'call', 'health', '--json', '--timeout', '5000'], { cwd: sdk, env: f.env, timeout: 20000, maxBuffer: 128 * 1024 })
    const at = rpc.stdout.indexOf('{')
    assert(at >= 0 && JSON.parse(rpc.stdout.slice(at)).ok === true, 'Authenticated gateway health failed')
    const after = manifest(f.root)
    for (const [file, bytes] of Object.entries(before)) assert.equal(after[file], bytes, `Valid startup changed existing fixture file ${file}`)
    records.push({ scenario: 'startup', authenticatedReady: true, existingFilesUnchanged: true, createdFiles: Object.keys(after).filter(file => !(file in before)) })
    console.log('PASS startup: authenticated readiness, existing bytes preserved; new runtime files inventoried')
  } finally {
    if (child.exitCode === null && child.signalCode === null) {
      try { process.kill(-child.pid, 'SIGTERM') } catch { /* exited */ }
      await Promise.race([new Promise(resolve => child.once('exit', resolve)), new Promise(resolve => setTimeout(resolve, 5000))])
      if (child.exitCode === null && child.signalCode === null) { try { process.kill(-child.pid, 'SIGKILL') } catch {} }
    }
    fs.closeSync(log)
  }
}

fs.writeFileSync(path.join(parent, 'results.json'), JSON.stringify({ sdkVersion: '2026.9.7', cases: records }, null, 2) + '\n', { mode: 0o600 })
console.log(`Startup validation SDK evidence: ${path.join(parent, 'results.json')}`)
