import assert from 'node:assert/strict'
import fs from 'node:fs'
import vm from 'node:vm'
import ts from './dashboard/node_modules/typescript/lib/typescript.js'
import { patchStartupValidation, patchedRecheck } from './patch-openclaw-startup-validation.mjs'

const original = fs.readFileSync(new URL('./fixtures/openclaw-startup-recheck-2026.9.7.txt', import.meta.url), 'utf8')
const fixture = `type Prepared = Pick<GatewayRunOpts, "allowUnconfigured" | "dev"> & { snapshot: ConfigFileSnapshot };\nconst capture = {\n          snapshot: lastGuardedGatewayRunSnapshot,\n          allowUnconfigured: false\n};\n${original}`
const patched = patchStartupValidation(fixture)
assert.equal(patchStartupValidation(patched), patched)
assert.throws(() => patchStartupValidation(fixture.replace('const expected =', 'const changed =')), /Unsupported/)
assert.throws(() => patchStartupValidation(patched.replace('issues=','private=')), /Incomplete/)
assert.throws(() => patchStartupValidation(fixture.replace('snapshot: lastGuardedGatewayRunSnapshot,', 'snapshot: unknown,')), /Unsupported/)

const js = ts.transpileModule(patchedRecheck.replace('export ', ''), {
  compilerOptions: { target: ts.ScriptTarget.ES2022, module: ts.ModuleKind.None },
}).outputText

async function run({ fullValid = true, coreValid = true, drift, selectionChanged = false, futureAdmitted = true } = {}) {
  const errors = []
  const expected = { valid: true, kind: 'core', issues: [] }
  const core = { valid: coreValid, kind: 'core', issues: [] }
  const full = { valid: fullValid, kind: 'full', issues: [{ message: 'private-fixture-sentinel', path: 'plugins.entries.private-plugin-id.config.private-field' }] }
  let coreReads = 0
  const context = vm.createContext({
    process: { env: {} },
    preparedGatewayRunBootstrap: { snapshot: expected, selectionSignature: 'selected' },
    resolveGatewayConfigSelectionSignature: () => selectionChanged ? 'changed' : 'selected',
    readGuardedGatewayRunConfig: async () => { coreReads++; return core },
    enforceGatewayRunFutureConfigGuard: () => futureAdmitted,
    // Comparison results are dependencies here; real input comparisons are also
    // exercised by the isolated pinned-SDK process suite.
    describeGatewayRunConfigChange: (before, after) => {
      assert.equal(before, expected)
      assert.equal(after, core, 'Never compare core validity with full validity')
      return drift === 'core' ? 'resolved config values changed' : undefined
    },
    describeConfigSnapshotInputChange: (before, after) => {
      assert.equal(before, core)
      assert.equal(after, full)
      return drift === 'full' ? 'authored config file contents changed' : undefined
    },
    ExitError: class extends Error { constructor(code) { super('exit'); this.code = code } },
  })
  vm.runInContext(`${js}\nglobalThis.recheck = recheckGatewayRunBootstrap`, context)
  let value, exit
  try { value = await context.recheck({ opts: {}, snapshot: full, runtime: { error: s => errors.push(s), exit() { throw new Error('must defer exit') } } }) }
  catch (error) { exit = error.code }
  assert(!errors.join('\n').includes('private-fixture-sentinel'))
  assert(!errors.join('\n').includes('private-field'))
  assert(!errors.join('\n').includes('private-plugin-id'))
  return { value, exit, errors, coreReads }
}

const invalid = await run({ fullValid: false })
assert.equal(invalid.exit, 1)
assert.match(invalid.errors.join('\n'), /OPENCLAW_STARTUP_FULL_VALIDATION_REJECTED/)
assert.match(invalid.errors.join('\n'), /classes=PLUGIN_CONFIG_SCHEMA/)
assert(!invalid.errors.join('\n').includes('selected config changed'))
assert.equal(invalid.coreReads, 1)
for (const drift of ['core', 'full']) {
  const result = await run({ drift, fullValid: false })
  assert.equal(result.exit, 1)
  assert.match(result.errors.join('\n'), /selected config changed/)
}
const selected = await run({ selectionChanged: true })
assert.equal(selected.exit, 1)
assert.equal(selected.coreReads, 0, 'Reject changed selectors before reading another target')
assert.match(selected.errors.join('\n'), /config\/state selection changed/)
assert.equal((await run({ coreValid: false })).exit, 1)
assert.equal((await run({ futureAdmitted: false })).value, false)
assert.equal((await run()).value, true)
console.log('Startup validation patch tests passed: drift, separate full rejection, redaction, future guard, valid admission and source-drift refusal')
