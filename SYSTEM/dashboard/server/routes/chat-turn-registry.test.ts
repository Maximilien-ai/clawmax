/**
 * Regression coverage for the turn-registry wiring in routes/chat.ts.
 *
 * Every case here reproduces one of the confirmed leaks: the openclaw branch (the default
 * runtime) used to never call releaseTurn on any exit path, the claude/droid missingCliError
 * early return skipped it too, and the openclaw cancel path had no group-kill/SIGKILL-escalation
 * so a wedged CLI with an escaped grandchild could hang the turn (and the per-agent lock behind
 * it) forever. Each test drives the real POST /:id/chat handler end to end and asserts against
 * the real, unmocked agent-turns.ts registry -- not a mock of it -- so a regression here would
 * actually leak in production the same way it fails here.
 *
 * Run with: npx ts-node server/routes/chat-turn-registry.test.ts
 */
import assert from 'assert'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { activeTurnCount, cancelTurn, listActiveTurns } from '../lib/agent-turns'

const GREEN = '\x1b[32m'
const RED = '\x1b[31m'
const YELLOW = '\x1b[33m'
const RESET = '\x1b[0m'

let testsPassed = 0
let testsFailed = 0

const agentExecutionModulePath = require.resolve('../lib/agent-execution')
const agentRuntimeModulePath = require.resolve('../lib/agent-runtime')
const workspaceIntegrationsModulePath = require.resolve('../lib/workspace-integrations')
const safeEnvModulePath = require.resolve('../lib/safe-env')
const skillsModulePath = require.resolve('../lib/skills')
const openclawCliModulePath = require.resolve('../lib/openclaw-cli')
const clawmaxResendModulePath = require.resolve('../lib/clawmax-resend-command')

async function test(name: string, fn: () => Promise<void>) {
  try {
    // These cases exercise turn settlement, not agent deletion. Supply an
    // explicit synthetic generation instead of consulting installed agents;
    // lifecycle rejection has separate coverage in chat-route-edges.test.ts.
    await withModuleOverrides(require.resolve('../lib/workspace'), {
      getActiveAgentLifecycleGeneration: () => 'turn-registry-fixture-v1',
    }, () => withModuleOverrides(require.resolve('../lib/gateway-rpc'), {
      isGatewayRunning: () => ({ running: false }),
      isGatewayConfigured: () => false,
      waitForGatewayResponsive: async () => ({ running: false }),
    }, fn))
    console.log(`${GREEN}✓${RESET} ${name}`)
    testsPassed++
  } catch (err: any) {
    console.log(`${RED}✗${RESET} ${name}`)
    console.error(`  Error: ${err.stack || err.message}`)
    testsFailed++
  }
}

function makeReq(overrides: Record<string, any> = {}) {
  return { params: {}, query: {}, body: {}, headers: {}, get: () => undefined, socket: {}, ...overrides } as any
}

/** SSE-flavored res mock: parses the `data: {...}\n\n` frames chat.ts's send() helper writes, and
 *  exposes a `done` promise that resolves the first time end() is called. */
function makeSseRes() {
  const events: { type: string; data: any }[] = []
  let ended = false
  let resolveDone: () => void = () => {}
  const done = new Promise<void>((resolve) => { resolveDone = resolve })
  return {
    statusCode: 200,
    status(code: number) { this.statusCode = code; return this },
    json(body: any) { events.push({ type: 'rejected', data: body }); this.end(); return this },
    writeHead() { return this },
    flushHeaders() {},
    write(chunk: string) {
      const match = /^data: (.*)\n\n$/.exec(String(chunk))
      if (match) {
        try { events.push(JSON.parse(match[1])) } catch {}
      }
    },
    end() {
      if (!ended) {
        ended = true
        resolveDone()
      }
    },
    get writableEnded() { return ended },
    events,
    done,
  }
}

function getRouteHandler(method: 'get' | 'post', routePath: string) {
  delete require.cache[require.resolve('./chat')]
  const router = require('./chat').default
  const layer = router.stack.find((entry: any) => entry.route?.path === routePath && entry.route?.methods?.[method])
  if (!layer) throw new Error(`Route ${method.toUpperCase()} ${routePath} not found`)
  return layer.route.stack[layer.route.stack.length - 1].handle as Function
}

async function withModuleOverrides<T>(modulePath: string, overrides: Record<string, any>, fn: () => Promise<T> | T): Promise<T> {
  delete require.cache[modulePath]
  const mod = require(modulePath)
  const originals = Object.fromEntries(Object.keys(overrides).map((key) => [key, mod[key]]))
  Object.assign(mod, overrides)
  delete require.cache[require.resolve('./chat')]
  try {
    return await fn()
  } finally {
    Object.assign(mod, originals)
    delete require.cache[require.resolve('./chat')]
  }
}

/** Points HOME at a scratch dir for the duration of the test so persistDashboardChatSession and
 *  the persisted-session lookups chat.ts does on a real completion never touch the developer's
 *  actual ~/.openclaw. The tests' fake CLI stands in for OpenClaw, so a pinned OpenClaw from the
 *  environment (CI exports OPENCLAW_BIN) is set aside too: chat would otherwise refuse to run
 *  without that pin's package root. */
async function withScratchHome<T>(fn: (home: string) => Promise<T>): Promise<T> {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-chat-turn-registry-'))
  const original = { HOME: process.env.HOME, OPENCLAW_BIN: process.env.OPENCLAW_BIN, OPENCLAW_PACKAGE_ROOT: process.env.OPENCLAW_PACKAGE_ROOT }
  process.env.HOME = dir
  delete process.env.OPENCLAW_BIN
  delete process.env.OPENCLAW_PACKAGE_ROOT
  try {
    return await fn(dir)
  } finally {
    for (const [key, value] of Object.entries(original)) {
      if (value === undefined) delete process.env[key]
      else process.env[key] = value
    }
    fs.rmSync(dir, { recursive: true, force: true })
  }
}

function writeFakeCli(dir: string, name: string, body: string): string {
  // chat.ts spawns the openclaw CLI with the curated `executionEnv` from userExecutionEnv(), which
  // deliberately carries no PATH -- so a `#!/usr/bin/env node` shebang can't resolve `node` and the
  // process fails at exec with ENOENT/127 before this script ever runs. The absolute interpreter
  // path sidesteps PATH lookup entirely.
  const filePath = path.join(dir, name)
  fs.writeFileSync(filePath, `#!${process.execPath}\n${body}\n`, 'utf-8')
  fs.chmodSync(filePath, 0o755)
  return filePath
}

/** The turn releases via withRegisteredTurn's `finally`, several promise-chain hops after
 *  res.end() (through runExclusiveAgentExecution's own await/finally and back). res.done
 *  resolving proves the response finished; it does not prove that unwind has completed yet, so
 *  release-state assertions poll briefly instead of checking immediately. */
async function waitForActiveTurnCount(expected: number, timeoutMs = 1000): Promise<void> {
  const deadline = Date.now() + timeoutMs
  while (activeTurnCount() !== expected) {
    if (Date.now() > deadline) return // let the final assert report the real mismatch
    await new Promise((resolve) => setTimeout(resolve, 10))
  }
}

/** Common readiness wiring for the openclaw branch. Gateway discovery is
 * isolated by test(); the ollama fixture selects the local fake CLI path. */
async function withOpenclawReadiness<T>(
  agentId: string,
  opts: { skillIds?: string[] },
  fn: () => Promise<T>,
): Promise<T> {
  return withModuleOverrides(agentExecutionModulePath, {
    resolveAgentExecutionConfig: () => ({
      workspace: `/tmp/workspace/AGENTS/${agentId}`,
      model: 'ollama/llama3',
      provider: 'ollama',
    }),
    deriveWorkspaceRootFromAgentWorkspace: () => '/tmp/workspace',
  }, () => withModuleOverrides(workspaceIntegrationsModulePath, {
    readWorkspaceIntegrationConfig: () => ({}),
    hasWorkspaceManagedPartnerSecrets: () => false,
  }, () => withModuleOverrides(safeEnvModulePath, {
    userExecutionEnv: () => ({ OLLAMA_BASE_URL: 'http://fake-ollama:11434' }),
  }, () => withModuleOverrides(skillsModulePath, {
    getAgentSkills: () => opts.skillIds || [],
  }, fn))))
}

console.log(`\n${YELLOW}=== Chat Route Turn Registry Test Suite ===${RESET}\n`)

async function run() {
  await test('openclaw success path releases the turn -- it used to leak on every completed chat', async () => {
    await withScratchHome(async (home) => {
      const { DatabaseSync } = require('node:sqlite')
      const nativeStorePath = path.join(home, '.openclaw', 'agents', 'openclaw-success-agent', 'agent', 'openclaw-agent.sqlite')
      fs.mkdirSync(path.dirname(nativeStorePath), { recursive: true })
      const nativeStore = new DatabaseSync(nativeStorePath)
      nativeStore.exec('CREATE TABLE session_key_contract (id INTEGER PRIMARY KEY)')
      nativeStore.close()
      const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-fake-openclaw-'))
      const cli = writeFakeCli(dir, 'openclaw', `
        process.stdout.write('Hello from the agent')
        process.exit(0)
      `)
      await withOpenclawReadiness('openclaw-success-agent', {}, () =>
        withModuleOverrides(openclawCliModulePath, { resolveOpenClawCliPath: () => cli }, async () => {
          const before = activeTurnCount()
          const handler = getRouteHandler('post', '/:id/chat')
          const res = makeSseRes()
          const req = makeReq({ params: { id: 'openclaw-success-agent' }, body: { message: 'hi' }, on() {} })
          await Promise.all([handler(req, res), res.done])
          assert(res.events.some((e) => e.type === 'complete' && e.data?.text === 'Hello from the agent'),
            `Expected a normal completion, got: ${JSON.stringify(res.events)}`)
          await waitForActiveTurnCount(before)
          assert.strictEqual(activeTurnCount(), before, 'the completed turn must not remain in the registry')
          assert.ok(!listActiveTurns().some((t) => t.agentId === 'openclaw-success-agent'), 'GET /turns/active must not show a finished openclaw chat')
          assert.ok(
            !fs.existsSync(path.join(home, '.openclaw', 'agents', 'openclaw-success-agent', 'sessions', 'sessions.json')),
            'OpenClaw 2 chat must not recreate the retired sessions.json index',
          )
        }))
      fs.rmSync(dir, { recursive: true, force: true })
    })
  })

  await test('claude/droid missingCliError still releases the turn', async () => {
    await withScratchHome(async () => {
      await withModuleOverrides(agentExecutionModulePath, {
        resolveAgentExecutionConfig: () => ({
          workspace: '/tmp/workspace/AGENTS/claude-missing-cli-agent',
          model: 'anthropic/claude-sonnet-4-20250514',
          provider: 'anthropic',
          runtime: 'claude',
        }),
        deriveWorkspaceRootFromAgentWorkspace: () => '/tmp/workspace',
      }, () => withModuleOverrides(workspaceIntegrationsModulePath, {
        readWorkspaceIntegrationConfig: () => ({}),
        hasWorkspaceManagedPartnerSecrets: () => false,
      }, () => withModuleOverrides(safeEnvModulePath, {
        userExecutionEnv: () => ({ ANTHROPIC_API_KEY: 'sk-test' }),
      }, () => withModuleOverrides(skillsModulePath, {
        getAgentSkills: () => [],
      }, () => withModuleOverrides(agentRuntimeModulePath, {
        // The exact shape executeAgentRuntimeTurn returns when plan.cliPath is null.
        executeAgentRuntimeTurn: async (o: any) => {
          o.onPlan?.({ cliPath: null, args: [], missingCliError: 'unused', streamsDeltas: false })
          return { text: '', missingCliError: 'Claude Code CLI is not available in this runtime.' }
        },
      }, async () => {
        const before = activeTurnCount()
        const handler = getRouteHandler('post', '/:id/chat')
        const res = makeSseRes()
        const req = makeReq({ params: { id: 'claude-missing-cli-agent' }, body: { message: 'hi' }, on() {} })
        await Promise.all([handler(req, res), res.done])
        assert(res.events.some((e) => e.type === 'error' && /not available/i.test(String(e.data))),
          `Expected the missing-CLI error to reach the client, got: ${JSON.stringify(res.events)}`)
        await waitForActiveTurnCount(before)
        assert.strictEqual(activeTurnCount(), before, 'the missingCliError early return must not leak the turn')
      })))))
    })
  })

  // The browser names "the dashboard chat", not a session. After Clear (or Continue), the server's
  // record decides which session a turn runs, so the agent never gets the cleared conversation back.
  await test('a dashboard chat turn runs the current conversation after Clear and Continue, never the ended one', async () => {
    await withScratchHome(async (home) => {
      const workspace = path.join(home, 'workspace')
      fs.mkdirSync(workspace, { recursive: true })
      const previousWorkspace = process.env.CLAWMAX_TEST_WORKSPACE
      process.env.CLAWMAX_TEST_WORKSPACE = workspace
      const agentId = 'conversation-agent'
      const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-fake-openclaw-'))
      // Replies with the session it was asked to run.
      const cli = writeFakeCli(dir, 'openclaw', `
        process.stdout.write('session=' + process.argv[process.argv.indexOf('--session-id') + 1] + '\\n')
        process.exit(0)
      `)
      try {
        const conversations = require('../lib/dashboard-chat-conversations')
        const { scopeSessionIdToModel } = require('../lib/agent-execution')
        const turn = async () => {
          const res = makeSseRes()
          const req = makeReq({ params: { id: agentId }, body: { message: 'hi', sessionId: `agent:${agentId}:dashboard-chat` }, on() {} })
          await Promise.all([getRouteHandler('post', '/:id/chat')(req, res), res.done])
          const start = res.events.find((e) => e.type === 'start')
          return { session: String(res.events.find((e) => e.type === 'complete')?.data?.text || '').replace('session=', '').trim(), resume: start?.data?.resumeSessionId }
        }
        await withOpenclawReadiness(agentId, {}, () =>
          withModuleOverrides(openclawCliModulePath, { resolveOpenClawCliPath: () => cli }, async () => {
            const first = await turn()
            assert.strictEqual(first.session, scopeSessionIdToModel(conversations.defaultDashboardChatSeed(agentId), 'ollama/llama3'), 'Before any Clear, the original conversation')

            const cleared = conversations.startNewDashboardConversation(agentId, { sessionId: first.session, seed: conversations.defaultDashboardChatSeed(agentId) })
            const second = await turn()
            assert.strictEqual(second.session, scopeSessionIdToModel(cleared.activeSeed, 'ollama/llama3'), 'After Clear, a new session')
            assert.notStrictEqual(second.session, first.session)
            assert.strictEqual(second.resume, conversations.defaultDashboardChatSeed(agentId), 'The panel keeps asking for the dashboard chat, never pinning a conversation')

            conversations.resumeDashboardConversation(agentId, first.session, { sessionId: second.session, seed: cleared.activeSeed })
            assert.strictEqual((await turn()).session, first.session, 'Continue runs the exact ended session again')

            const other = makeSseRes()
            await Promise.all([getRouteHandler('post', '/:id/chat')(makeReq({ params: { id: agentId }, body: { message: 'hi', sessionId: 'some-other-session' }, on() {} }), other), other.done])
            assert.match(String(other.events.find((e) => e.type === 'complete')?.data?.text), /session=some-other-session/, 'Other callers keep their own sessions')
            await waitForActiveTurnCount(0)

            // A Clear can complete during the gateway-readiness await, before the turn is registered.
            // Revalidate the captured conversation before any CLI can be spawned.
            let reads = 0
            await withModuleOverrides(require.resolve('../lib/dashboard-chat-conversations'), {
              readDashboardChatConversations: () => ({ activeSeed: ++reads === 1 ? 'captured-conversation' : 'replacement-conversation', ended: [] }),
            }, async () => {
              const stale = makeSseRes(), before = activeTurnCount()
              await Promise.all([getRouteHandler('post', '/:id/chat')(makeReq({ params: { id: agentId }, body: { message: 'hi', sessionId: `agent:${agentId}:dashboard-chat` }, on() {} }), stale), stale.done])
              assert(stale.events.some(event => event.type === 'error' && /conversation changed/.test(String(event.data))))
              assert(!stale.events.some(event => event.type === 'start'), 'Stale context must not start execution')
              await waitForActiveTurnCount(before)
              assert.strictEqual(activeTurnCount(), before)
            })
          }))
      } finally {
        if (previousWorkspace === undefined) delete process.env.CLAWMAX_TEST_WORKSPACE
        else process.env.CLAWMAX_TEST_WORKSPACE = previousWorkspace
        fs.rmSync(dir, { recursive: true, force: true })
      }
    })
  })

  await test('automatic recovery persists the current session and keeps every browser tab on the canonical chat', async () => {
    await withScratchHome(async home => {
      const previousWorkspace = process.env.CLAWMAX_TEST_WORKSPACE
      process.env.CLAWMAX_TEST_WORKSPACE = path.join(home, 'workspace')
      fs.mkdirSync(process.env.CLAWMAX_TEST_WORKSPACE, { recursive: true })
      const agentId = 'recovered-conversation-agent'
      const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-recovered-chat-'))
      const marker = path.join(dir, 'attempted')
      const cli = writeFakeCli(dir, 'openclaw', `
        const fs = require('fs')
        if (!fs.existsSync(${JSON.stringify(marker)})) {
          fs.writeFileSync(${JSON.stringify(marker)}, 'first attempt')
          process.stderr.write('session file locked')
          process.exit(1)
        }
        process.stdout.write('session=' + process.argv[process.argv.indexOf('--session-id') + 1] + '\\n')
      `)
      try {
        const conversations = require('../lib/dashboard-chat-conversations')
        const seed = `agent:${agentId}:dashboard-chat`
        const turn = async () => {
          const res = makeSseRes()
          await Promise.all([getRouteHandler('post', '/:id/chat')(makeReq({ params: { id: agentId }, body: { message: 'hi', sessionId: seed }, on() {} }), res), res.done])
          await waitForActiveTurnCount(0)
          const session = String(res.events.find(event => event.type === 'complete')?.data?.text || '').replace('session=', '').trim()
          assert(session, JSON.stringify(res.events))
          assert(res.events.filter(event => event.type === 'start').every(event => event.data?.resumeSessionId === conversations.defaultDashboardChatSeed(agentId)), 'No tab may become pinned to a private recovery seed')
          return session
        }
        await withOpenclawReadiness(agentId, {}, () => withModuleOverrides(openclawCliModulePath, { resolveOpenClawCliPath: () => cli }, async () => {
          const recovered = await turn()
          assert.strictEqual(conversations.readDashboardChatConversations(agentId).activeSessionId, recovered)
          assert.strictEqual(await turn(), recovered, 'A reopened browser follows the recovered runtime context')
          conversations.startNewDashboardConversation(agentId)
          assert.notStrictEqual(await turn(), recovered, 'Clear in another tab cannot send a later turn to the old recovered session')
        }))
      } finally {
        if (previousWorkspace === undefined) delete process.env.CLAWMAX_TEST_WORKSPACE
        else process.env.CLAWMAX_TEST_WORKSPACE = previousWorkspace
        fs.rmSync(dir, { recursive: true, force: true })
      }
    })
  })

  await test('Claude and Droid Clear/Continue retain the native CLI session identity across requests', async () => {
    await withScratchHome(async home => {
      const previousWorkspace = process.env.CLAWMAX_TEST_WORKSPACE
      const workspace = path.join(home, 'runtime-workspace')
      fs.mkdirSync(workspace)
      process.env.CLAWMAX_TEST_WORKSPACE = workspace
      try {
        for (const runtime of ['claude', 'droid']) {
          const agentId = `runtime-context-${runtime}`
          const model = 'anthropic/claude-sonnet-4-20250514'
          const seen: string[] = []
          await withModuleOverrides(agentExecutionModulePath, {
            resolveAgentExecutionConfig: () => ({ workspace: path.join(workspace, 'AGENTS', agentId), model, provider: 'anthropic', runtime }),
            deriveWorkspaceRootFromAgentWorkspace: () => workspace,
          }, () => withModuleOverrides(workspaceIntegrationsModulePath, { readWorkspaceIntegrationConfig: () => ({}), hasWorkspaceManagedPartnerSecrets: () => false },
            () => withModuleOverrides(safeEnvModulePath, { userExecutionEnv: () => ({ ANTHROPIC_API_KEY: 'sk-test' }) },
              () => withModuleOverrides(agentRuntimeModulePath, {
                buildRuntimePlan: () => ({ cliPath: 'synthetic-runtime', args: [], streamsDeltas: false }),
                executeAgentRuntimeTurn: async (options: any) => {
                seen.push(options.scopedSessionId)
                options.onPlan({ cliPath: 'synthetic-runtime', args: [] })
                return { text: 'Runtime fixture response', errorText: '' }
              } }, async () => {
                const conversations = require('../lib/dashboard-chat-conversations')
                const seed = `agent:${agentId}:dashboard-chat`
                const turn = async () => {
                  const res = makeSseRes()
                  await Promise.all([getRouteHandler('post', '/:id/chat')(makeReq({ params: { id: agentId }, body: { message: 'hi', sessionId: seed }, on() {} }), res), res.done])
                  await waitForActiveTurnCount(0)
                  assert(res.events.some(event => event.type === 'complete' && event.data?.text === 'Runtime fixture response'), JSON.stringify(res.events))
                }
                await turn()
                const first = seen[0]
                const cleared = conversations.startNewDashboardConversation(agentId, { sessionId: first, seed, runtime })
                await turn()
                assert.notStrictEqual(seen[1], first, `${runtime}: Clear must use a fresh CLI session`)
                conversations.resumeDashboardConversation(agentId, first, { sessionId: seen[1], seed: cleared.activeSeed, runtime })
                await turn()
                assert.strictEqual(seen[2], first, `${runtime}: Continue must resume the original CLI session`)
              }))))
        }
      } finally {
        if (previousWorkspace === undefined) delete process.env.CLAWMAX_TEST_WORKSPACE
        else process.env.CLAWMAX_TEST_WORKSPACE = previousWorkspace
      }
    })
  })

  await test('resend-dispatch chat registers and releases a turn -- it used to never register at all', async () => {
    await withScratchHome(async () => {
      await withOpenclawReadiness('resend-agent', { skillIds: ['clawmax-resend'] }, () =>
        withModuleOverrides(clawmaxResendModulePath, {
          executeClawmaxResendSend: async () => ({ message: 'Email sent to test@example.com.' }),
        }, async () => {
          const before = activeTurnCount()
          const handler = getRouteHandler('post', '/:id/chat')
          const res = makeSseRes()
          const req = makeReq({ params: { id: 'resend-agent' }, body: { message: 'send status to test@example.com' }, on() {} })
          await Promise.all([handler(req, res), res.done])
          assert(res.events.some((e) => e.type === 'complete' && /Email sent/.test(String(e.data?.text))),
            `Expected the resend send to complete, got: ${JSON.stringify(res.events)}`)
          await waitForActiveTurnCount(before)
          assert.strictEqual(activeTurnCount(), before, 'the resend-dispatch turn must be released once the send finishes')
        }))
    })
  })

  await test('openclaw cancel escalates to SIGKILL and settles even when a grandchild holds stdout open, and releases the turn', async () => {
    // Mirrors agent-runtime.test.ts's equivalent runOnce coverage, but exercised through chat.ts's
    // own spawn/kill logic: before this fix, the openclaw branch only sent SIGTERM to the direct
    // child and resolved off 'close', which a detached grandchild holding the inherited stdout
    // pipe open would make wait forever -- wedging this request and the per-agent execution lock
    // behind it for every future chat, workflow, and channel turn for the same agent.
    await withScratchHome(async () => {
      const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-fake-openclaw-leaky-'))
      const cli = writeFakeCli(dir, 'openclaw', `
        process.on('SIGTERM', () => {}) // ignore, forcing escalation to SIGKILL
        const { spawn } = require('child_process')
        // detached => its own process group, so a group SIGTERM/SIGKILL sent to this script's
        // group cannot reach it; it inherits stdout, so the pipe stays open after this exits.
        const grandchild = spawn(process.execPath, ['-e', 'setTimeout(() => {}, 60000)'], {
          detached: true, stdio: ['ignore', 'inherit', 'ignore'],
        })
        grandchild.unref()
        process.stdout.write('partial reply before cancel')
        setInterval(() => {}, 1000)
      `)
      await withOpenclawReadiness('leaky-agent', {}, () =>
        withModuleOverrides(openclawCliModulePath, { resolveOpenClawCliPath: () => cli }, async () => {
          const before = activeTurnCount()
          const handler = getRouteHandler('post', '/:id/chat')
          const res = makeSseRes()
          const req = makeReq({ params: { id: 'leaky-agent' }, body: { message: 'go' }, on() {} })
          const handlerPromise = handler(req, res)

          // Let the CLI actually spawn and the turn register before cancelling it.
          await new Promise((resolve) => setTimeout(resolve, 300))
          const active = listActiveTurns().find((t) => t.agentId === 'leaky-agent')
          assert.ok(active, 'expected the turn to be registered while the CLI runs')
          assert.strictEqual(cancelTurn(active!.turnId), true)

          const outcome = await Promise.race([
            Promise.all([handlerPromise, res.done]).then(() => 'settled'),
            new Promise((resolve) => setTimeout(() => resolve('HUNG'), 8000)),
          ])
          assert.strictEqual(outcome, 'settled', 'cancel must settle within the SIGKILL escalation window even though close never fires')
          await waitForActiveTurnCount(before)
          assert.strictEqual(activeTurnCount(), before, 'the force-settled attempt must still release its turn')
        }))
      fs.rmSync(dir, { recursive: true, force: true })
    })
  })

  await test('a turn that fails with no output reports the failure instead of replaying the previous reply', async () => {
    await withScratchHome(async (home) => {
      // The session already holds an earlier exchange; this turn's CLI fails with nothing on stdout.
      // Reply recovery reads the latest persisted reply, which is the previous turn's.
      const { DatabaseSync } = require('node:sqlite')
      const { scopeSessionIdToModel } = require('../lib/agent-execution')
      const agentId = 'failed-turn-agent'
      const sessionId = scopeSessionIdToModel('failed-session', 'ollama/llama3')
      const storePath = path.join(home, '.openclaw', 'agents', agentId, 'agent', 'openclaw-agent.sqlite')
      fs.mkdirSync(path.dirname(storePath), { recursive: true })
      const store = new DatabaseSync(storePath)
      store.exec('CREATE TABLE session_nodes (session_key TEXT, current_session_id TEXT); CREATE TABLE transcript_events (session_id TEXT, seq INTEGER, event_json TEXT)')
      const insert = store.prepare('INSERT INTO transcript_events VALUES (?, ?, ?)')
      insert.run(sessionId, 1, JSON.stringify({ type: 'message', id: 'evt-q1', message: { role: 'user', content: 'first question' } }))
      insert.run(sessionId, 2, JSON.stringify({ type: 'message', id: 'evt-a1', message: { role: 'assistant', content: [{ type: 'text', text: 'Answer to the first question.' }] } }))
      store.close()
      const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clawmax-fake-openclaw-'))
      const cli = writeFakeCli(dir, 'openclaw', `
        process.stderr.write('Error: model provider unavailable\\n')
        process.exit(1)
      `)
      try {
        await withOpenclawReadiness(agentId, {}, () =>
          withModuleOverrides(openclawCliModulePath, { resolveOpenClawCliPath: () => cli }, async () => {
            const res = makeSseRes()
            const req = makeReq({ params: { id: agentId }, body: { message: 'second question', sessionId: 'failed-session' }, on() {} })
            await Promise.all([getRouteHandler('post', '/:id/chat')(req, res), res.done])
            const complete = res.events.find((e) => e.type === 'complete')
            assert.strictEqual(complete?.data?.text, '', `The failed turn must not complete with the previous reply, got ${JSON.stringify(complete)}`)
            assert(res.events.some((e) => e.type === 'error'), 'The failure must be reported')
          }))
      } finally {
        fs.rmSync(dir, { recursive: true, force: true })
      }
    })
  })

  console.log('\n========================================')
  console.log(`Tests passed: ${testsPassed}`)
  console.log(`Tests failed: ${testsFailed}`)
  console.log('========================================\n')

  if (testsFailed > 0) {
    console.log(`${RED}Some tests failed${RESET}`)
    process.exit(1)
  } else {
    console.log(`${GREEN}All tests passed${RESET}`)
  }
}

run().catch((err) => {
  console.error(err)
  process.exit(1)
})
