const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const vm = require('node:vm')

const script = fs.readFileSync(path.join(__dirname, 'docker-entrypoint.sh'), 'utf8')
const source = script.split("node <<'NODE'\n")[1].split('\nNODE')[0]
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-cognee-policy-'))
const configPath = path.join(root, 'openclaw.json')
const hostPath = path.join(root, 'host.json')
const original = {
  plugins: { deny: ['other-blocked', 'cognee-openclaw'], entries: { other: { enabled: false } } },
  agents: { entries: { 'test-agent': { workspace: '/workspace/test-agent' } } },
  gateway: { auth: { token: 'synthetic-only' } },
  models: { providers: { example: { apiKey: 'synthetic-key' } } },
}
function run(remove = false, strict = true, bundle) {
  vm.runInNewContext(source, { require, process: { env: {
    WORKING_CONFIG: configPath, HOST_CONFIG: hostPath,
    STRICT_PLUGIN_POLICY: String(strict), CLAWMAX_REMOVE_LEGACY_COGNEE_DENY: String(remove),
    CLAWMAX_BUNDLED_COGNEE_PATH: bundle,
  } } })
  return JSON.parse(fs.readFileSync(configPath, 'utf8'))
}
try {
  fs.writeFileSync(configPath, JSON.stringify(original))
  assert.deepEqual(run(), original, 'unmarked administrator deny must survive by default')
  const expected = structuredClone(original)
  expected.plugins.deny = ['other-blocked']
  assert.deepEqual(run(true), expected, 'only the authorized Cognee deny may change')
  const backup = `${configPath}.pre-cognee-policy.json`
  assert.deepEqual(JSON.parse(fs.readFileSync(backup, 'utf8')), original)
  assert.equal(fs.statSync(backup).mode & 0o777, 0o600)
  assert.deepEqual(run(true), expected, 'migration must be idempotent')
  assert.deepEqual(JSON.parse(fs.readFileSync(backup, 'utf8')), original)

  fs.writeFileSync(hostPath, JSON.stringify({ plugins: original.plugins }))
  assert.deepEqual(run().plugins, original.plugins, 'host restrictions remain authoritative without opt-in')
  assert.deepEqual(run(true).plugins, expected.plugins)
  assert.deepEqual(JSON.parse(fs.readFileSync(hostPath, 'utf8')), { plugins: original.plugins }, 'never mutate host input')
  fs.unlinkSync(hostPath)

  fs.writeFileSync(configPath, JSON.stringify({ plugins: { deny: ['cognee-openclaw'] } }))
  assert.deepEqual(run(true, false), { plugins: {}, agents: {} }, 'cleanup works independently of strict-policy normalization')
  const enabled = { agents: {}, plugins: { allow: ['cognee-openclaw'], entries: { 'cognee-openclaw': { enabled: true } } } }
  fs.writeFileSync(configPath, JSON.stringify(enabled))
  assert.deepEqual(run(true), enabled, 'explicit Cognee enablement is preserved, not denied')
  fs.writeFileSync(configPath, '{malformed')
  assert.throws(() => run(true))
  assert.equal(fs.readFileSync(configPath, 'utf8'), '{malformed')
  const bundle = path.join(root, 'bundle')
  fs.mkdirSync(bundle)
  fs.writeFileSync(path.join(bundle, 'openclaw.plugin.json'), JSON.stringify({ id: 'cognee-openclaw' }))
  fs.writeFileSync(configPath, JSON.stringify(original))
  const bundled = run(false, true, bundle)
  assert.equal(bundled.plugins.entries['cognee-openclaw'].enabled, false)
  assert.deepEqual(bundled.plugins.deny, original.plugins.deny)
  assert.deepEqual(bundled.agents, original.agents)
  assert.deepEqual(bundled.gateway, original.gateway)
  assert.deepEqual(run(false, true, bundle), bundled, 'bundle registration is idempotent')
  bundled.plugins.entries['cognee-openclaw'] = { enabled: true, config: { synthetic: true } }
  fs.writeFileSync(configPath, JSON.stringify(bundled))
  assert.deepEqual(run(false, true, bundle), bundled, 'preserve explicit enablement and configuration')
  const customInstall = { agents: {}, plugins: { installs: { 'cognee-openclaw': { installPath: '/custom/plugin' } } } }
  fs.writeFileSync(configPath, JSON.stringify(customInstall))
  assert.deepEqual(run(false, true, bundle), { ...customInstall, plugins: { ...customInstall.plugins, load: { paths: [bundle] }, entries: { 'cognee-openclaw': { enabled: false } } } }, 'missing receipt target retains fallback; unset enablement defaults off')
  const globalPlugin = path.join(root, 'extensions', 'renamed-cognee')
  fs.mkdirSync(globalPlugin, { recursive: true })
  const globalManifest = JSON.stringify({ id: 'cognee-openclaw', configSchema: {}, synthetic: true })
  fs.writeFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), globalManifest)
  const upgrade = structuredClone(original)
  upgrade.plugins.load = { paths: ['/unrelated/plugin', bundle] }
  upgrade.plugins.allow = ['cognee-openclaw', 'other']
  upgrade.plugins.slots = { memory: 'cognee-openclaw' }
  upgrade.plugins.entries['cognee-openclaw'] = { enabled: true, config: { datasetName: 'existing-data', apiKey: 'synthetic-only' } }
  for (const configSchema of [undefined, null, [], 'invalid']) {
    fs.writeFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), JSON.stringify({ id: 'cognee-openclaw', configSchema }))
    fs.writeFileSync(configPath, JSON.stringify(upgrade))
    assert.deepEqual(run(false, true, bundle), upgrade, 'SDK-ineligible global manifest cannot remove fallback or owner choices')
  }
  fs.writeFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), globalManifest)
  fs.writeFileSync(configPath, JSON.stringify(upgrade))
  const migrated = structuredClone(upgrade)
  migrated.plugins.load.paths = ['/unrelated/plugin']
  assert.deepEqual(run(false, true, bundle), migrated, 'unreceipted global manifest removes only generated bundle fallback')
  assert.deepEqual(run(false, true, bundle), migrated, 'migration survives a restart')
  assert.equal(fs.readFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), 'utf8'), globalManifest, 'global installation remains untouched')
  fs.writeFileSync(hostPath, JSON.stringify({ plugins: upgrade.plugins }))
  assert.deepEqual(run(false, true, bundle), migrated, 'reapply authoritative host policy without duplicate fallback')
  assert.deepEqual(JSON.parse(fs.readFileSync(hostPath, 'utf8')), { plugins: upgrade.plugins })
  fs.unlinkSync(hostPath)
  fs.rmSync(globalPlugin, { recursive: true })
  const scoped = path.join(root, 'extensions', '@synthetic', 'memory')
  fs.mkdirSync(scoped, { recursive: true })
  fs.writeFileSync(path.join(scoped, 'openclaw.plugin.json'), globalManifest)
  fs.writeFileSync(configPath, JSON.stringify(upgrade))
  assert.deepEqual(run(false, true, bundle), migrated, 'scoped global plugin is selected by manifest identity')
  fs.rmSync(scoped, { recursive: true })
  fs.writeFileSync(configPath, JSON.stringify({ plugins: { ...customInstall.plugins, load: { paths: [bundle] } } }))
  assert.deepEqual(run(false, true, bundle).plugins.load.paths, [bundle], 'a stale receipt must not remove the generated bundle path')
  const receiptTarget = path.join(root, 'receipt-target')
  fs.mkdirSync(receiptTarget)
  fs.writeFileSync(path.join(receiptTarget, 'openclaw.plugin.json'), globalManifest)
  for (const [receipt, removesBundle] of [
    [{ installPath: receiptTarget }, true],
    [{ sourcePath: receiptTarget }, true],
    [{}, false],
    [{ installPath: '/synthetic/missing', sourcePath: receiptTarget }, false],
  ]) {
    const input = { plugins: { installs: { 'cognee-openclaw': receipt }, load: { paths: [bundle] }, entries: { 'cognee-openclaw': { enabled: true } } } }
    fs.writeFileSync(configPath, JSON.stringify(input))
    const result = run(false, true, bundle)
    assert.deepEqual(result.plugins.load.paths, removesBundle ? [] : [bundle], 'receipt requires its preferred target')
    assert.deepEqual(result.plugins.installs, input.plugins.installs, 'never repair receipts')
    assert.equal(result.plugins.entries['cognee-openclaw'].enabled, true)
  }
  fs.mkdirSync(globalPlugin, { recursive: true })
  fs.writeFileSync(path.join(globalPlugin, 'openclaw.plugin.json'), JSON.stringify({ id: 'different-plugin' }))
  fs.writeFileSync(configPath, '{}')
  assert.deepEqual(run(false, true, bundle).plugins.load.paths, [bundle], 'unrelated global plugin does not disable the bundle')
  const project = path.join(root, 'npm', 'projects', 'cognee-cognee-openclaw-a948ca46ff')
  const managed = path.join(project, 'node_modules', '@cognee', 'cognee-openclaw')
  fs.mkdirSync(managed, { recursive: true })
  fs.writeFileSync(path.join(managed, 'openclaw.plugin.json'), globalManifest)
  fs.writeFileSync(path.join(managed, 'package.json'), JSON.stringify({ name: '@cognee/cognee-openclaw', openclaw: { extensions: ['./dist/index.js'] } }))
  fs.writeFileSync(path.join(project, 'package.json'), JSON.stringify({ dependencies: { '@cognee/cognee-openclaw': '2026.9.2' } }))
  fs.writeFileSync(configPath, JSON.stringify(upgrade))
  assert.deepEqual(run(false, true, bundle), migrated, 'recoverable managed npm projects are global installs even without config receipts')
  assert.deepEqual(run(false, true, bundle), migrated, 'managed npm selection survives restart')
  fs.writeFileSync(path.join(project, 'package.json'), '{}')
  fs.writeFileSync(configPath, '{}')
  assert.deepEqual(run(false, true, bundle).plugins.load.paths, [bundle], 'undeclared package files are not an installed global plugin')
  fs.writeFileSync(path.join(project, 'package.json'), JSON.stringify({ dependencies: { '@cognee/cognee-openclaw': '2026.9.2' } }))
  const markers = path.join(project, '.openclaw-retained-npm-installs')
  fs.mkdirSync(markers)
  fs.writeFileSync(path.join(markers, 'cognee-cognee-openclaw-a948ca46ff.json'), '{not-json')
  fs.writeFileSync(configPath, '{}')
  assert.deepEqual(run(false, true, bundle).plugins.load.paths, [bundle], 'even a malformed retention marker must prevent rediscovery of an uninstalled copy')
  fs.writeFileSync(configPath, '{}')
  fs.writeFileSync(path.join(bundle, 'openclaw.plugin.json'), JSON.stringify({ id: 'wrong-plugin' }))
  assert.throws(() => run(false, true, bundle))
  assert.equal(fs.readFileSync(configPath, 'utf8'), '{}')
  console.log('Cognee policy migration tests passed')
} finally {
  fs.rmSync(root, { recursive: true, force: true })
}
