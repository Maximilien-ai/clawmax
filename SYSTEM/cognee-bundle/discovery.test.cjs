// Run in each release image: actual OpenClaw discovery, isolated synthetic state.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const vm = require('node:vm')
const { spawnSync } = require('node:child_process')
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'cognee-discovery-'))
const bundle = process.env.CLAWMAX_BUNDLED_COGNEE_PATH
assert(bundle, 'bundled Cognee path required')
const entrypoint = process.env.CLAWMAX_ENTRYPOINT_PATH || (fs.existsSync('/app/SYSTEM/dashboard/docker-entrypoint.sh') ? '/app/SYSTEM/dashboard/docker-entrypoint.sh' : path.join(__dirname, '../dashboard/docker-entrypoint.sh'))
const source = fs.readFileSync(entrypoint, 'utf8').split("node <<'NODE'\n")[1].split('\nNODE')[0]
const state = path.join(root, '.openclaw')
const configPath = path.join(state, 'openclaw.json')
const globalPlugin = path.join(state, 'extensions', 'cognee-openclaw')
const env = { ...process.env, HOME: root, OPENCLAW_STATE_DIR: state, OPENCLAW_CONFIG_PATH: configPath, WORKING_CONFIG: configPath, HOST_CONFIG: path.join(root, 'absent.json'), CLAWMAX_BUNDLED_COGNEE_PATH: bundle }
function sync() { vm.runInNewContext(source, { require, process: { env } }) }
function inventory(expectDuplicate = false) {
  const proc = spawnSync('openclaw', ['plugins', 'list', '--json'], { env, encoding: 'utf8', timeout: 90000, maxBuffer: 8 * 1024 * 1024 })
  assert.equal(proc.status, 0, proc.stderr || String(proc.error))
  const start = proc.stdout.indexOf('{')
  const result = JSON.parse(proc.stdout.slice(start))
  const duplicates = [...(result.diagnostics || []).map(d => d.message || ''), proc.stderr, proc.stdout].filter(s => /duplicate plugin id[^\n]*|plugin will be overridden/.test(s))
  if (expectDuplicate) {
    assert(duplicates.length > 0, 'legacy layout must reproduce the duplicate before migration')
    return
  }
  assert.equal(duplicates.length, 0, 'native duplicate discovery: ' + duplicates.join('\n').slice(0, 1200))
  const entries = result.plugins.filter(p => p.id === 'cognee-openclaw')
  assert.equal(entries.length, 1, 'exactly one Cognee plugin must be discoverable')
  assert.notEqual(entries[0].status, 'error', JSON.stringify(entries[0]))
  return entries[0]
}
try {
  fs.mkdirSync(state, { recursive: true })
  fs.writeFileSync(configPath, JSON.stringify({ plugins: { load: { paths: [bundle] }, entries: { 'cognee-openclaw': { enabled: false } } } }))
  fs.cpSync(bundle, globalPlugin, { recursive: true })
  fs.symlinkSync(path.resolve(bundle, '../..'), path.join(globalPlugin, 'node_modules'), 'dir')
  const originalManifest = fs.readFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), 'utf8')
  const originalSource = fs.readFileSync(path.join(globalPlugin, 'dist/index.js'), 'utf8')
  inventory(true)
  sync()
  let selected = inventory()
  assert.equal(fs.realpathSync(path.dirname(path.dirname(selected.source))), fs.realpathSync(globalPlugin), 'existing global install wins without a second configured bundle')
  sync(); inventory()
  const config = JSON.parse(fs.readFileSync(configPath, 'utf8'))
  config.plugins.allow = ['cognee-openclaw']
  config.plugins.slots = { memory: 'cognee-openclaw' }
  config.plugins.entries['cognee-openclaw'] = { enabled: true, config: { autoIndex: false, autoRecall: false, memoryTools: true, datasetName: 'synthetic_discovery' } }
  fs.writeFileSync(configPath, JSON.stringify(config))
  sync()
  selected = inventory()
  assert.equal(selected.status, 'loaded', 'explicitly enabled Cognee must register successfully')
  const functional = spawnSync(process.execPath, [path.join(__dirname, 'functional.test.cjs'), selected.source], { env, encoding: 'utf8', timeout: 60000 })
  assert.equal(functional.status, 0, functional.stderr || functional.stdout || String(functional.error))
  assert.equal(fs.readFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), 'utf8'), originalManifest)
  assert.equal(fs.readFileSync(path.join(globalPlugin, 'dist/index.js'), 'utf8'), originalSource)
  console.log(functional.stdout.trim())
  console.log('Native global/config migration and restart discovery passed; existing global bytes preserved')
} finally { fs.rmSync(root, { recursive: true, force: true }) }
