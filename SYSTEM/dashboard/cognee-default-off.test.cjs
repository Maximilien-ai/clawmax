// Actual entrypoint config transform; synthetic installations and owner state.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const vm = require('node:vm')
const source = fs.readFileSync(path.join(__dirname, 'docker-entrypoint.sh'), 'utf8').split("node <<'NODE'\n")[1].split('\nNODE')[0]
const root = fs.mkdtempSync(path.join(os.tmpdir(), 'cognee-default-policy-'))
let cases = 0
try {
  for (const layout of ['extensions', 'managed-npm', 'explicit', 'bundle']) {
    for (const choice of ['missing-entries', 'missing', 'empty', 'backend-only', true, false, 'allow', 'memory-slot', 'context-slot', 'invalid']) {
      const home = path.join(root, `${layout}-${choice}`)
      const state = path.join(home, '.openclaw')
      const bundle = path.join(home, 'bundle')
      const configPath = path.join(state, 'openclaw.json')
      fs.mkdirSync(bundle, { recursive: true }); fs.mkdirSync(state, { recursive: true })
      const manifest = JSON.stringify({ id: 'cognee-openclaw' })
      fs.writeFileSync(path.join(bundle, 'openclaw.plugin.json'), manifest)
      const global = layout === 'extensions' ? path.join(state, 'extensions/cognee') : layout === 'explicit' ? path.join(home, 'custom-cognee') : path.join(state, 'npm/projects/fixture/node_modules/@cognee/cognee-openclaw')
      if (layout !== 'bundle') {
        fs.mkdirSync(global, { recursive: true }); fs.writeFileSync(path.join(global, 'openclaw.plugin.json'), manifest)
        fs.writeFileSync(path.join(global, 'package.json'), JSON.stringify({ openclaw: { extensions: ['./dist/index.js'] } }))
        if (layout === 'managed-npm') fs.writeFileSync(path.join(state, 'npm/projects/fixture/package.json'), JSON.stringify({ dependencies: { '@cognee/cognee-openclaw': '2026.9.2' } }))
      }
      const plugins = { load: { paths: layout === 'explicit' ? [bundle, global] : [bundle] }, entries: {} }
      const settings = { datasetName: 'synthetic-existing', apiKey: 'synthetic-key', baseUrl: 'http://synthetic.invalid' }
      if (!['missing-entries', 'missing'].includes(choice)) plugins.entries['cognee-openclaw'] = choice === 'backend-only' ? { config: settings } : typeof choice === 'boolean' ? { enabled: choice, config: settings } : choice === 'invalid' ? { enabled: 'invalid' } : {}
      if (choice === 'missing-entries') delete plugins.entries
      if (choice === false) { plugins.allow = ['cognee-openclaw']; plugins.slots = { memory: 'cognee-openclaw' } }
      if (choice === 'allow') plugins.allow = ['cognee-openclaw']
      if (choice === 'memory-slot') plugins.slots = { memory: 'cognee-openclaw' }
      if (choice === 'context-slot') plugins.slots = { contextEngine: 'cognee-openclaw' }
      const config = { plugins, gateway: { auth: { token: 'synthetic-owner' } }, models: { providers: { synthetic: { apiKey: 'synthetic-owner-key' } } }, agents: { entries: { owner: { workspace: '/synthetic/workspace' } } } }
      fs.writeFileSync(configPath, JSON.stringify(config))
      const run = () => vm.runInNewContext(source, { require, process: { env: { HOME: home, OPENCLAW_STATE_DIR: state, WORKING_CONFIG: configPath, CLAWMAX_BUNDLED_COGNEE_PATH: bundle } } })
      run(); const actual = JSON.parse(fs.readFileSync(configPath, 'utf8'))
      const expected = choice === true || ['allow', 'memory-slot', 'context-slot'].includes(choice) ? true : choice === 'invalid' ? 'invalid' : false
      assert.equal(actual.plugins.entries['cognee-openclaw']?.enabled, expected, `${layout}/${choice}: require explicit enablement`)
      for (const key of ['gateway', 'models', 'agents']) assert.deepEqual(actual[key], config[key], `${layout}/${choice}: owner ${key} preserved`)
      if (config.plugins.entries?.['cognee-openclaw']?.config) assert.deepEqual(actual.plugins.entries['cognee-openclaw'].config, settings)
      if (layout !== 'bundle') assert.equal(fs.readFileSync(path.join(global, 'openclaw.plugin.json'), 'utf8'), manifest)
      const bytes = fs.readFileSync(configPath, 'utf8'); run(); assert.equal(fs.readFileSync(configPath, 'utf8'), bytes, 'Restart idempotence')
      cases++
    }
  }
  console.log(`Cognee default-off policy: ${cases} layout/choice cases pass; owner state and explicit choices preserved`)
} finally { fs.rmSync(root, { recursive: true, force: true }) }
