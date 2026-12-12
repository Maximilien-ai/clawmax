import assert from 'node:assert/strict'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'chat-workspace-boundary-'))
const id = 'gtm-strategist'
const personal = path.join(root, 'personal')
const demo = path.join(root, 'demo')
const state = path.join(root, 'state')
const sessions = path.join(state, 'agents', id, 'sessions')
const previous = { ...process.env }
Object.assign(process.env, { HOME: root, OPENCLAW_STATE_DIR: state, OPENCLAW_CONFIG_PATH: path.join(state, 'openclaw.json'), CLAWMAX_TEST_WORKSPACE: personal, CLAWMAX_WORKSPACE_REGISTRY_PATH: path.join(root, 'registry.json') })
for (const provider of ['OPENAI', 'ANTHROPIC', 'GEMINI', 'OPENROUTER', 'XAI']) {
  for (const prefix of ['', 'USER_', 'SYSTEM_']) process.env[prefix + provider + '_API_KEY'] = ''
}
for (const workspace of [personal, demo]) {
  const agent = path.join(workspace, 'AGENTS', id)
  fs.mkdirSync(agent, { recursive: true })
  fs.writeFileSync(path.join(agent, 'IDENTITY.md'), '# GTM Strategist\n\n## Model\nopenai/gpt-5.4-mini\n')
}
fs.mkdirSync(sessions, { recursive: true })
fs.writeFileSync(path.join(state, 'openclaw.json'), JSON.stringify({ agents: { list: [{ id, workspace: path.join(personal, 'AGENTS', id), model: 'openai/gpt-5.4-mini' }] } }))
function transcript(workspace: string, text: string) {
  return JSON.stringify({ type: 'session', id: 'personal-session', cwd: path.join(workspace, 'AGENTS', id) }) + '\n' + JSON.stringify({ type: 'message', message: { role: 'user', content: [{ type: 'text', text }] }, timestamp: '2026-12-01T00:00:00Z' }) + '\n'
}
fs.writeFileSync(path.join(sessions, 'personal-session.jsonl'), transcript(personal, 'PRIVATE PERSONAL FIXTURE'))
fs.writeFileSync(path.join(sessions, 'sessions.json'), JSON.stringify({ [`agent:${id}:dashboard-chat`]: { sessionId: 'personal-session' } }))
const personalBytes = fs.readFileSync(path.join(sessions, 'personal-session.jsonl'))
require('../lib/openclaw-model-catalog').setOpenClawModelCatalogForTests(null)
const router = require('./agents').default
const { defaultDashboardChatSeed } = require('../lib/dashboard-chat-conversations')
const { scopeSessionIdToModel, resolvePersistedAgentSessionId } = require('../lib/agent-execution')
function response() { return { statusCode: 200, body: undefined as any, status(n: number) { this.statusCode = n; return this }, json(body: any) { this.body = body; return this } } }
async function invoke(method: string, route: string, workspace: string, extra: Record<string, string> = {}, expectedStatus = 200) {
  process.env.CLAWMAX_TEST_WORKSPACE = workspace
  const handler = router.stack.find((entry: any) => entry.route?.path === route && entry.route.methods[method]).route.stack[0].handle
  const res = response()
  await handler({ params: { id, ...extra }, headers: {}, get() {} }, res)
  assert.equal(res.statusCode, expectedStatus, JSON.stringify(res.body))
  return res.body
}
const get = (route: string, workspace: string, extra?: Record<string, string>) => invoke('get', route, workspace, extra)
async function main() {
  const first = await get('/:id/chat/messages', personal)
  assert.equal(first.messages.length, 1, 'Existing Personal conversation must remain readable')
  const fresh = await get('/:id/chat/messages', demo)
  assert.deepEqual(fresh.messages, [], 'A newly created same-named agent must not inherit Personal history')
  process.env.CLAWMAX_TEST_WORKSPACE = personal
  const personalSeed = defaultDashboardChatSeed(id)
  process.env.CLAWMAX_TEST_WORKSPACE = demo
  const demoSeed = defaultDashboardChatSeed(id)
  assert.notEqual(personalSeed, demoSeed)
  const ownSession = scopeSessionIdToModel(demoSeed, 'openai/gpt-5.4-mini')
  assert(ownSession.length <= 48)
  assert.equal(resolvePersistedAgentSessionId(id, `agent:${id}:dashboard-chat`, ownSession), ownSession, 'Never use a foreign semantic pointer or newest JSONL file for a scoped context')
  fs.writeFileSync(path.join(sessions, `${ownSession}.jsonl`), transcript(demo, 'DEMO FIXTURE ONLY'))
  const own = await get('/:id/chat/messages', demo)
  assert.equal(own.messages.length, 1)
  assert.equal(own.messages[0].content, 'DEMO FIXTURE ONLY')
  assert.equal((await get('/:id/chat/messages', personal)).messages[0].content, 'PRIVATE PERSONAL FIXTURE')
  await invoke('get', '/:id/chat/archives/:filename', demo, { filename: 'current:personal-session' }, 404)
  const archives = path.join(sessions, 'archive')
  fs.mkdirSync(archives)
  const filename = 'personal-session_2026-12-01_1796083200000.jsonl'
  fs.writeFileSync(path.join(archives, filename), transcript(personal, 'PERSONAL ARCHIVE FIXTURE'))
  // Every direct archive operation must enforce the same boundary as the list.
  for (const method of ['get', 'delete']) await invoke(method, '/:id/chat/archives/:filename', demo, { filename }, 404)
  await invoke('post', '/:id/chat/archives/:filename/restore', demo, { filename }, 404)
  assert(fs.existsSync(path.join(archives, filename)))
  const listed = await get('/:id/chat/archives', demo)
  assert(!JSON.stringify(listed).includes(filename), 'Foreign archive must not appear in History')
  assert(!JSON.stringify(listed).includes('PRIVATE PERSONAL FIXTURE'))
  await get('/:id/chat/archives/:filename', personal, { filename })
  const unattributed = 'unattributed_2026-12-01_1796083200001.jsonl'
  fs.writeFileSync(path.join(archives, unattributed), JSON.stringify({ type:'message', message:{role:'user',content:'UNATTRIBUTED FIXTURE'} }) + '\n')
  for (const workspace of [personal, demo]) await invoke('get', '/:id/chat/archives/:filename', workspace, { filename:unattributed }, 404)
  assert(fs.existsSync(path.join(archives, unattributed)), 'Unattributed history must be retained, never guessed or deleted')
  // Native stores are shared by agent name too. An unrelated semantic pointer must
  // not be used when this workspace has not yet written its exact context.
  fs.unlinkSync(path.join(sessions, `${ownSession}.jsonl`))
  const { DatabaseSync } = require('node:sqlite')
  const database = path.join(state, 'agents', id, 'agent', 'openclaw-agent.sqlite')
  fs.mkdirSync(path.dirname(database), { recursive: true })
  const db = new DatabaseSync(database)
  db.exec(`CREATE TABLE session_nodes (session_key TEXT PRIMARY KEY, current_session_id TEXT);
    CREATE TABLE session_windows (session_id TEXT PRIMARY KEY);
    CREATE TABLE transcript_events (session_id TEXT, seq INTEGER, event_json TEXT);`)
  db.prepare('INSERT INTO session_nodes VALUES (?, ?)').run(`agent:${id}:dashboard-chat`, 'foreign-native')
  db.prepare('INSERT INTO session_windows VALUES (?)').run('foreign-native')
  db.prepare('INSERT INTO transcript_events VALUES (?, ?, ?)').run('foreign-native', 0, JSON.stringify({type:'message', message:{role:'user', content:'FOREIGN NATIVE FIXTURE'}}))
  // Imported/copied identities can share mtimes. A timestamp-derived pre-receipt
  // session is not workspace ownership evidence either.
  const identity = path.join(demo, 'AGENTS', id, 'IDENTITY.md')
  const stamp = Math.floor(fs.statSync(identity).mtimeMs).toString(36)
  const resolvedModel = require('../lib/agent-execution').resolveAgentExecutionConfig(id).model
  const ambiguous = scopeSessionIdToModel(`dashboard-${id}-${stamp}-chat`, resolvedModel)
  db.prepare('INSERT INTO session_windows VALUES (?)').run(ambiguous)
  db.prepare('INSERT INTO transcript_events VALUES (?, ?, ?)').run(ambiguous, 0, JSON.stringify({type:'message', message:{role:'user', content:'FOREIGN SAME TIMESTAMP FIXTURE'}}))
  assert.deepEqual((await get('/:id/chat/messages', demo)).messages, [], 'Agent name and identity timestamp must not authorize a foreign native context')
  db.prepare('INSERT INTO session_windows VALUES (?)').run(ownSession)
  db.prepare('INSERT INTO transcript_events VALUES (?, ?, ?)').run(ownSession, 0, JSON.stringify({type:'message', message:{role:'user', content:'DEMO NATIVE FIXTURE'}}))
  db.close()
  assert.equal((await get('/:id/chat/messages', demo)).messages[0].content, 'DEMO NATIVE FIXTURE')
  const nativeBytes = fs.readFileSync(database)
  assert.equal((await get('/:id/chat/messages', personal)).messages[0].content, 'PRIVATE PERSONAL FIXTURE')
  assert.deepEqual(fs.readFileSync(database), nativeBytes, 'History reads must not mutate the native store')
  // A saved browser seed from the previous workspace must be rejected before execution.
  const { executeAgentChat } = require('./chat')
  process.env.CLAWMAX_TEST_WORKSPACE = demo
  const rejected = response()
  await executeAgentChat({ params: { id }, body: { message: 'Do not run', sessionId: personalSeed }, headers: {} }, rejected)
  assert.equal(rejected.statusCode, 409)
  assert.deepEqual(fs.readFileSync(path.join(sessions, 'personal-session.jsonl')), personalBytes, 'Personal transcript must remain unchanged')
  console.log('Workspace chat isolation passed: same-name sessions, persisted history, foreign archive read/restore/delete and stale-workspace send')
}
main().finally(() => {
  for (const key of Object.keys(process.env)) if (!(key in previous)) delete process.env[key]
  Object.assign(process.env, previous)
  fs.rmSync(root, { recursive: true, force: true })
}).catch(err => { console.error(err); process.exitCode = 1 })
