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
const managedLayout = process.env.CLAWMAX_TEST_COGNEE_LAYOUT === 'managed-npm'
const explicitOnly = process.env.CLAWMAX_TEST_COGNEE_LAYOUT === 'explicit'
const project = path.join(state, 'npm', 'projects', 'cognee-cognee-openclaw-a948ca46ff')
const globalPlugin = managedLayout ? path.join(project, 'node_modules', '@cognee', 'cognee-openclaw') : path.join(state, 'extensions', 'cognee-openclaw')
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
  if (!explicitOnly) fs.cpSync(bundle, globalPlugin, { recursive: true })
  if (managedLayout) fs.writeFileSync(path.join(project, 'package.json'), JSON.stringify({ private: true, dependencies: { '@cognee/cognee-openclaw': JSON.parse(fs.readFileSync(path.join(bundle, 'package.json'), 'utf8')).version } }))
  if (managedLayout) {
    // Match a real npm project: dependencies are hoisted beside the plugin.
    const pkg = JSON.parse(fs.readFileSync(path.join(bundle, 'package.json'), 'utf8'))
    for (const name of Object.keys(pkg.dependencies || {})) {
      const destination = path.join(project, 'node_modules', ...name.split('/'))
      fs.mkdirSync(path.dirname(destination), { recursive: true })
      fs.cpSync(path.join(path.resolve(bundle, '../..'), ...name.split('/')), destination, { recursive: true })
    }
  } else if (!explicitOnly) fs.symlinkSync(path.resolve(bundle, '../..'), path.join(globalPlugin, 'node_modules'), 'dir')
  if (managedLayout) {
    // The real managed-npm installer links the host SDK peer into the package.
    // Missing this link can leave discovery healthy while startup skips Cognee.
    fs.mkdirSync(path.join(globalPlugin, 'node_modules'), { recursive: true })
    fs.symlinkSync(process.env.CLAWMAX_TEST_OPENCLAW_ROOT || '/usr/local/lib/node_modules/openclaw', path.join(globalPlugin, 'node_modules/openclaw'), 'dir')
  }
  const selectedRoot = explicitOnly ? bundle : globalPlugin
  const originalManifest = fs.readFileSync(path.join(selectedRoot, 'openclaw.plugin.json'), 'utf8')
  const originalSource = fs.readFileSync(path.join(selectedRoot, 'dist/index.js'), 'utf8')
  if (!explicitOnly) inventory(true)
  sync()
  let selected = inventory()
  assert.equal(fs.realpathSync(path.dirname(path.dirname(selected.source))), fs.realpathSync(selectedRoot), 'preserve the selected explicit/global plugin')
  sync(); inventory()
  const defaultConfig = JSON.parse(fs.readFileSync(configPath, 'utf8'))
  for (const choice of ['missing', 'empty', 'backend-only']) {
    const fixture = structuredClone(defaultConfig)
    fixture.plugins.entries = choice === 'missing' ? {} : { 'cognee-openclaw': choice === 'empty' ? {} : { config: { baseUrl: 'http://synthetic.invalid', apiKey: 'synthetic-no-consent' } } }
    fs.writeFileSync(configPath, JSON.stringify(fixture))
    sync()
    assert.equal(inventory().enabled, false, `${choice}: installed Cognee must remain disabled without an explicit enablement choice`)
  }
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
  const upgrade = spawnSync(process.execPath, [path.join(__dirname, 'gateway-upgrade.test.cjs')], { env: { ...env, CLAWMAX_COGNEE_UPGRADE_FIXTURE: '1' }, encoding: 'utf8', timeout: 240000 })
  assert.equal(upgrade.status, 0, upgrade.stderr || upgrade.stdout || String(upgrade.error))
  assert.equal(fs.readFileSync(path.join(selectedRoot, 'openclaw.plugin.json'), 'utf8'), originalManifest)
  assert.equal(fs.readFileSync(path.join(selectedRoot, 'dist/index.js'), 'utf8'), originalSource)
  console.log(functional.stdout.trim())
  console.log(upgrade.stdout.trim())
  console.log(`Native ${explicitOnly ? 'explicit' : managedLayout ? 'managed npm' : 'extensions'} migration and restart discovery passed; selected plugin bytes preserved`)
} finally { fs.rmSync(root, { recursive: true, force: true }) }
