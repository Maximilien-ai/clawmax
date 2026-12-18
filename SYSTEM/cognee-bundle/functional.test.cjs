// Exercise the selected installed artifact against a local API, never owner data.
const assert = require('node:assert/strict')
const http = require('node:http')
const fs = require('node:fs')
const os = require('node:os')
const path = require('node:path')
const { createRequire } = require('node:module')
async function main() {
  const isolatedHome = fs.mkdtempSync(path.join(os.tmpdir(), 'cognee-function-'))
  process.env.HOME = isolatedHome
  process.env.OPENCLAW_STATE_DIR = path.join(isolatedHome, '.openclaw')
  const marker = 'synthetic-cognee-roundtrip-4829'
  const datasetName = 'synthetic_discovery'
  process.env.COGNEE_PLUGIN_DATASET = datasetName
  const diagnostics = []
  const requests = []
  let stored = false
  let rejectRecall = false
  const server = http.createServer(async (req, res) => {
    let body = ''
    for await (const chunk of req) body += chunk
    requests.push(req.url)
    res.setHeader('Content-Type', 'application/json')
    if (req.url === '/api/v1/add') {
      assert(body.includes(marker), 'actual plugin client must serialize the synthetic memory')
      stored = true
      res.end(JSON.stringify({ dataset_id: 'synthetic-dataset', dataset_name: datasetName, data_id: 'synthetic-data' }))
    } else if (req.url.startsWith('/api/v1/datasets')) {
      res.end(JSON.stringify([{ id: 'synthetic-dataset', name: datasetName }]))
    } else if (req.url === '/api/v1/recall' || req.url === '/api/v1/search') {
      if (rejectRecall) { res.statusCode = 401; res.end('{"error":"synthetic denied"}'); return }
      assert(JSON.parse(body).dataset_ids.includes('synthetic-dataset'), 'recall must use the configured dataset')
      res.end(JSON.stringify(stored ? [{ id: 'synthetic-data', text: marker, score: 1 }] : []))
    } else { res.statusCode = 404; res.end('{}') }
  })
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  try {
    const baseUrl = `http://127.0.0.1:${server.address().port}`
    const runtimeRoot = process.env.CLAWMAX_TEST_OPENCLAW_ROOT || '/usr/local/lib/node_modules/openclaw'
    const runtimeRequire = createRequire(path.join(runtimeRoot, 'package.json'))
    const { createJiti } = runtimeRequire('jiti')
    const jiti = createJiti(__filename, { interopDefault: false, alias: {
      'openclaw/plugin-sdk/sandbox': path.join(runtimeRoot, 'dist/plugin-sdk/sandbox.js'),
      'openclaw/plugin-sdk': path.join(runtimeRoot, 'dist/plugin-sdk/index.js'),
    } })
    const { default: plugin, CogneeHttpClient } = await jiti.import(process.argv[2])
    const client = new CogneeHttpClient(baseUrl, 'synthetic-key', '', '', 2000, 2000, 'local')
    const added = await client.add({ datasetName, filePath: 'memory/synthetic.md', data: marker })
    assert.equal(added.dataId, 'synthetic-data')
    function tools() {
      const registered = []
      plugin.register({
        pluginConfig: { baseUrl, apiKey: 'synthetic-key', datasetName, memoryTools: true, autoIndex: false, autoRecall: false, enableSessions: false, requestTimeoutMs: 2000 },
        logger: { info(m) { diagnostics.push(m) }, debug() {}, warn(m) { diagnostics.push(m) }, error(m) { diagnostics.push(m) } },
        on() {}, registerCli() {},
        registerTool(factory) { registered.push(...(typeof factory === 'function' ? factory({ agentId: 'synthetic', workspaceDir: process.env.HOME }) : [factory])) },
      })
      return registered
    }
    for (let restart = 0; restart < 2; restart++) {
      const memory = tools()
      const search = memory.find(t => t.name === 'memory_search')
      assert(search, 'selected plugin must register callable memory_search')
      const result = await search.execute('synthetic-call', { query: marker, corpus: 'memory' })
      assert(JSON.stringify(result).includes(marker), 'selected plugin must recall stored memory, including after re-registration')
      const reference = result.details?.results?.[0]?.reference
      assert(reference, 'recall must provide a resolvable reference: ' + JSON.stringify({ result, requests, diagnostics }))
      const get = memory.find(t => t.name === 'memory_get')
      const fetched = await get.execute('synthetic-get', { path: reference })
      assert(JSON.stringify(fetched).includes(marker), 'memory_get must resolve the recall reference')
    }
    rejectRecall = true
    const failed = await tools().find(t => t.name === 'memory_search').execute('synthetic-failure', { query: marker, corpus: 'memory' })
    assert.equal(failed.details?.disabled, true, 'denied backend must report unavailable memory, not successful recall')
    assert(requests.includes('/api/v1/add') && requests.some(p => /recall|search/.test(p)))
    console.log('Selected Cognee artifact: HTTP ingestion, memory_search, memory_get, re-registration and backend-denial checks passed (local API fixture)')
  } finally { await new Promise(resolve => server.close(resolve)); fs.rmSync(isolatedHome, { recursive: true, force: true }) }
}
main().catch(error => { console.error(error); process.exitCode = 1 })
