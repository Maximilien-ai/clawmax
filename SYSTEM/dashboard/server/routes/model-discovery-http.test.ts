import assert from 'node:assert/strict'
import http from 'node:http'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import express from 'express'

async function main() {
  const priorFetch = global.fetch
  const fixture = fs.mkdtempSync(path.join(os.tmpdir(), 'model-discovery-http-'))
  const overrides: Record<string, string> = {
    HOME: fixture,
    OPENCLAW_WORKSPACE: path.join(fixture, 'workspace'),
    CLAWMAX_TEST_WORKSPACE: path.join(fixture, 'workspace'),
    CLAWMAX_WORKSPACE_REGISTRY_PATH: path.join(fixture, 'registry.json'),
    OPENCLAW_STATE_DIR: path.join(fixture, 'openclaw'),
    OPENCLAW_CONFIG_PATH: path.join(fixture, 'openclaw', 'openclaw.json'),
    USER_OPENAI_API_KEY: 'synthetic-deployment-key',
  }
  for (const provider of ['OPENAI', 'ANTHROPIC', 'GEMINI', 'OPENROUTER', 'XAI']) {
    for (const prefix of ['', 'SYSTEM_', 'USER_']) overrides[prefix + provider + '_API_KEY'] = ''
  }
  overrides.USER_OPENAI_API_KEY = 'synthetic-deployment-key'
  for (const prefix of ['', 'SYSTEM_', 'USER_']) {
    for (const suffix of ['API_KEY', 'BASE_URL', 'DEFAULT_MODEL']) overrides[prefix + 'OPENAI_COMPATIBLE_' + suffix] = ''
  }
  const before = Object.fromEntries(Object.keys(overrides).map(key => [key, process.env[key]]))
  Object.assign(process.env, overrides)
  fs.mkdirSync(overrides.OPENCLAW_WORKSPACE)
  const agentRouter = require('./agents').default
  const { clearModelCache } = require('../lib/model-discovery')
  const seen: string[] = []
  const app = express()
  app.use(express.json())
  app.use('/api/agents', agentRouter)
  const server = http.createServer(app)
  try {
    process.env.USER_OPENAI_API_KEY = 'synthetic-deployment-key'
    clearModelCache()
    global.fetch = (async (url: string, init?: any) => {
      assert.equal(String(url), 'https://api.openai.com/v1/models')
      const auth = init?.headers?.Authorization
      seen.push(auth)
      assert(['Bearer synthetic-deployment-key', 'Bearer synthetic-browser-key'].includes(auth))
      return {
        ok: true, status: 200,
        json: async () => ({ data: [{ id: auth === 'Bearer synthetic-deployment-key' ? 'gpt-5.4-mini' : 'gpt-5.4' }] }),
      } as any
    }) as any
    await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve))
    const port = (server.address() as any).port
    const request = (body: unknown, endpoint = '/api/agents/models/discover') => new Promise<{status: number; body: any} >((resolve, reject) => {
      const payload = JSON.stringify(body)
      const req = http.request({ hostname: '127.0.0.1', port, path: endpoint, method: 'POST', headers: { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(payload) } }, res => {
        let raw = ''
        res.on('data', chunk => { raw += chunk })
        res.on('end', () => resolve({ status: res.statusCode || 0, body: JSON.parse(raw) }))
      })
      req.on('error', reject); req.end(payload)
    })
    const deployed = await request({})
    assert.equal(deployed.status, 200)
    assert.deepEqual(deployed.body.models, ['openai/gpt-5.4-mini'])
    assert(!JSON.stringify(deployed).includes('synthetic-deployment-key'))
    const browser = await request({ openai: 'synthetic-browser-key' })
    assert.equal(browser.status, 200)
    assert.deepEqual(browser.body.models, ['openai/gpt-5.4'])
    assert(!JSON.stringify(browser).includes('synthetic-browser-key'))
    assert.deepEqual(seen, ['Bearer synthetic-deployment-key', 'Bearer synthetic-browser-key'])
    assert.deepEqual((await request({})).body.models, deployed.body.models)
    assert.deepEqual((await request({ openai: 'synthetic-browser-key' })).body.models, browser.body.models)
    assert.equal(seen.length, 2, 'Warm catalogs must stay partitioned by credential')
    const malformed = await request({ openai: 42 })
    assert.equal(malformed.status, 400)
    assert.equal(seen.length, 2, 'Malformed settings must not call a provider')
    const refreshed = await request({ openai: 'synthetic-browser-key' }, '/api/agents/models/refresh')
    assert.equal(refreshed.status, 200)
    assert.deepEqual(refreshed.body.models, browser.body.models)
    assert.equal(seen.length, 3, 'Explicit refresh must refetch the selected credential catalog')
    console.log('Model discovery HTTP: deployment defaults, browser override, credential-isolated cache, redacted responses, invalid input and explicit refresh passed')
  } finally {
    global.fetch = priorFetch
    for (const [key, value] of Object.entries(before)) {
      if (value === undefined) delete process.env[key]
      else process.env[key] = value
    }
    clearModelCache()
    await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()))
    fs.rmSync(fixture, { recursive: true, force: true })
  }
}
main().catch(error => { console.error(error); process.exitCode = 1 })
