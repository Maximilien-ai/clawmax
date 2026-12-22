// Real installed gateway, persisted synthetic owner state, two authenticated boots.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const net = require('node:net')
const http = require('node:http')
let mockServer
let healthCalls = 0
const { spawn, execFile } = require('node:child_process')
const { promisify } = require('node:util')
const exec = promisify(execFile)
function hasNewHealthCall(count, baseline) { return count > baseline }
module.exports = { hasNewHealthCall }
async function main() {
  const root = process.env.HOME
  const configPath = process.env.OPENCLAW_CONFIG_PATH
  assert(root && configPath && process.env.CLAWMAX_COGNEE_UPGRADE_FIXTURE === '1')
  const server = net.createServer()
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  const port = server.address().port
  await new Promise(resolve => server.close(resolve))
  const workspace = path.join(root, 'workspace')
  fs.mkdirSync(path.join(workspace, 'memory'), { recursive: true })
  fs.mkdirSync(path.join(root, '.dashboard'), { recursive: true })
  const preserved = {
    [path.join(workspace, 'AGENTS.md')]: '# Synthetic owner instructions\n',
    [path.join(workspace, 'memory/owner.md')]: 'synthetic persisted memory\n',
    [path.join(root, '.dashboard/encryption.key')]: 'synthetic-key-preservation-marker',
    [path.join(root, '.dashboard/owner-settings.json')]: JSON.stringify({ theme: 'dark', retentionDays: 17 }),
  }
  for (const [file, bytes] of Object.entries(preserved)) fs.writeFileSync(file, bytes, { mode: 0o600 })
  const config = JSON.parse(fs.readFileSync(configPath, 'utf8'))
  config.gateway = { mode: 'local', bind: 'loopback', port, auth: { mode: 'token', token: 'synthetic-upgrade-auth' }, controlUi: { enabled: false } }
  config.agents = { defaults: { workspace, heartbeat: { every: '0m' } } }
  config.browser = { enabled: false }
  config.cron = { enabled: false }
  mockServer = http.createServer((req, res) => {
    if (req.url === '/health') healthCalls++
    res.setHeader('Content-Type', 'application/json')
    res.end(JSON.stringify({ status: 'healthy', id: 'synthetic', ok: true }))
  })
  await new Promise(resolve => mockServer.listen(0, '127.0.0.1', resolve))
  Object.assign(config.plugins.entries['cognee-openclaw'].config, {
    mode: 'local', baseUrl: `http://127.0.0.1:${mockServer.address().port}`,
    apiKey: 'synthetic-upgrade-mock', enableSessions: false,
  })
  fs.writeFileSync(configPath, JSON.stringify(config), { mode: 0o600 })
  preserved[configPath] = fs.readFileSync(configPath, 'utf8')
  const env = { ...process.env, OPENCLAW_NO_RESPAWN: '1', OPENCLAW_SKIP_CHANNELS: '1', OPENCLAW_DISABLE_BONJOUR: '1' }
  for (let boot = 0; boot < 2; boot++) {
    const healthCallsBeforeBoot = healthCalls
    const logPath = path.join(root, `upgrade-gateway-${boot}.log`)
    const log = fs.openSync(logPath, 'w', 0o600)
    const child = spawn('openclaw', ['gateway', 'run', '--port', String(port), '--bind', 'loopback'], { env, detached: true, stdio: ['ignore', log, log] })
    try {
      const deadline = Date.now() + 90000
      let ready = false
      while (Date.now() < deadline) {
        assert(child.exitCode === null && child.signalCode === null, 'Persisted Cognee gateway exited before readiness')
        try {
          const response = await fetch(`http://127.0.0.1:${port}/health`, { signal: AbortSignal.timeout(1000) })
          if (response.ok) { ready = true; break }
        } catch { /* fresh isolated startup */ }
        await new Promise(resolve => setTimeout(resolve, 500))
      }
      assert(ready, 'Persisted Cognee gateway readiness timed out')
      const rpc = await exec('openclaw', ['gateway', 'call', 'health', '--json', '--timeout', '5000'], { env, timeout: 30000, maxBuffer: 256 * 1024 })
      assert.equal(JSON.parse(rpc.stdout.slice(rpc.stdout.indexOf('{'))).ok, true, 'Authenticated gateway health')
      const hookDeadline = Date.now() + 5000
      while (!hasNewHealthCall(healthCalls, healthCallsBeforeBoot) && Date.now() < hookDeadline) await new Promise(resolve => setTimeout(resolve, 50))
      assert(hasNewHealthCall(healthCalls, healthCallsBeforeBoot), 'Selected Cognee gateway plugin must reach the explicit mock backend on each boot')
      assert(!fs.existsSync(path.join(root, '.cognee-plugin/venv')), 'Mock fixture must not bootstrap a local backend')
      for (const [file, bytes] of Object.entries(preserved)) assert.equal(fs.readFileSync(file, 'utf8'), bytes, 'Persisted fixture bytes changed')
      assert(!/duplicate plugin id|plugin will be overridden/.test(fs.readFileSync(logPath, 'utf8')), 'Duplicate plugin discovered during gateway startup')
    } finally {
      if (child.exitCode === null && child.signalCode === null) {
        try { process.kill(-child.pid, 'SIGTERM') } catch {}
        await Promise.race([new Promise(resolve => child.once('exit', resolve)), new Promise(resolve => setTimeout(resolve, 5000))])
        if (child.exitCode === null && child.signalCode === null) { try { process.kill(-child.pid, 'SIGKILL') } catch {} }
      }
      fs.closeSync(log)
    }
  }
  console.log('Cognee persisted upgrade: two authenticated gateway boots; config, workspace, key marker and owner settings preserved')
}
if (require.main === module) main().catch(error => { console.error(error); process.exitCode = 1 }).finally(async () => {
  if (mockServer) { mockServer.closeAllConnections(); await new Promise(resolve => mockServer.close(resolve)) }
})
