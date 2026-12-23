# Plain-Node compiled RC102 helper: executable source integration and remaining gap

For umbrella CLI PR253 only. No new PR/endpoint/runtime release; no real profile,
Pod, cached-image execution, registration or provider call. PR474/in-place remains
frozen. Sources and original instances/data/keys remain unchanged.

## Concrete deliverable

`SYSTEM/maintenance/workspace-reconnect-offline.cjs` exports
`prepareWorkspaceAgent(options, custody)` for a private owning-worker integration.
It uses ordinary Node CommonJS and existing compiled Dashboard libraries; no
TypeScript runtime loader, resolver or compiler is used during the fixture call.
It is not a supported installed cloud/on-prem operation and is not exposed by HTTP.

Expected immutable RC102 module:
`/app/SYSTEM/dashboard/dist/server/lib/openclaw-agent-transfer.js`, named export
`exportAgentToOpenClaw`. Adjacent compiled modules used for explicit settings are
`agent-model.js`, `skills.js`, and `workspace-manager.js`. Public source pin is
953e4b92011156e685be1485f27f12e60a803d2b, under
`SYSTEM/dashboard/server/lib/`. The actual immutable image's module bytes/import
closure still require the separately reviewed artifact/envelope qualification.
No claim of exact packaged-image execution is made by local source compilation.

The bridge requires the worker's real `custody.assertOwned` capability, a candidate
HOME, private expected config digest, imported workspace binding, compiled-module
root and an explicit private plan. This callback is an integration interface,
**not proof of whole-volume ownership**. It checks HOME/state/config alignment,
canonical directories/regular files, valid existing keyed config without includes,
exact unchanged config bytes and absent global agent ID/agent directory before
loading helper code or writing. Existing IDs refuse; there is no rename/upsert
fallback. The caller must exclude all other config/volume/lifecycle writers.

Supported source subset is deliberate: OpenClaw runtime, known primary model,
explicit no-backup, known skill IDs, explicit selection/preference, existing valid
workspace identity/soul/tools documents and artifact availability. Other/missing
choices return reconnect-required without constructing defaults. Nonempty backup,
other runtimes or unknown choices are not silently simplified.

Inside the held workspace context, it writes explicit identity metadata, invokes
the existing transfer helper to copy Markdown/register fresh paths, applies the
explicit model through the compiled config helper and the known skills through
the existing skill helper. It verifies model, paths, skills and unchanged unrelated
config/agent fields, defaults, other agent records and gateway configuration.
It never reports working chat: success is `PREPARED_RECONNECT_REQUIRED`, with
`workingAgents:0`, unresolved tool policy and owner-reconnect credentials. The
helper-created transfer metadata is not a durable operation receipt or complete
settings manifest; it precedes later skill assignment and is not authoritative
for a future restore. Native worker must own durable intent/reconciliation.

Any failure after mutation begins is `PARTIAL_HELD`; there is no automatic rollback,
replay or activation. No gateway/app/index startup or scheduling is called. This
library does not itself provide an OS filesystem/network/child-process sandbox,
artifact attestation or complete transaction; it cannot be deployed based solely
on these source assertions. Raw library logs can contain private local paths and
must remain inside the reviewed private execution envelope.

## Actual disposable fixture result

`SYSTEM/diagnostics/workspace-reconnect-compiled.test.cjs` launches a bounded child
with a newly generated synthetic HOME/config/registry/workspace, no inherited
credentials and explicit synthetic data. Test source uses the existing standard
TypeScript compiler to prepare a local CJS tree from the exact RC102 public server
snapshot (195 production modules); no new dependency/framework or runtime loader.
This is source-equivalent developer compilation, **not full tsc type qualification
or immutable image-byte attestation**. Existing task-owned dependencies differ
from a fresh install of the RC102 lockfile. One nonportable archived schema symlink
was not followed or copied; fixture schemas come from the exact public SYSTEM/
schemas tree. No private implementation or private symlink target was read.

Final characterization exits0 and proves:

- Missing model/explicit settings return reconnect-required with unchanged config.
- Actual compiled helper imports and prepares a fresh ID; copied fresh agent
  identity includes the explicit model/runtime, and config contains the known
  primary and a nonempty synthetic skill assignment.
- A second invocation on that ID refuses before mutation and leaves config bytes
  unchanged. Existing defaults, another agent record, gateway auth fixture and
  unrelated tool deny policy remain unchanged after preparation.
- No old agent SQLite is created/copied by this bridge and the app's `index.js`
  is absent from require.cache. Policy/credentials remain explicitly unresolved.
- Direct network-module attempts are0. **Thirteen child-command attempts are
  intercepted and denied**, never executed. The final test is a characterization
  of this gap and reports `operationalReady:false`; it is not a zero-probe pass.

The initial strict zero-child-attempt assertion FAILED and its logs are retained.
Subsequent characterization preserved the denial guard and asserted the actual
attempts rather than claiming they disappeared. No child-process/network guard
was relaxed and no app/gateway/probe process was allowed to execute.

## Precise eager side-effect gap

`openclaw-agent-transfer.ts:exportAgentToOpenClaw` always calls
`buildTransferMetadata`, even with `includeMemberships:false`. That computes
`getWorkspaceMembership`, which calls workspace agent enumeration/status logic.
`workspace.ts` status discovery constructs `lsof` and `curl .../healthz` commands
and checks candidate gateway ports. Thus a successful import of the compiled
module is not a pure no-probe invocation. Disabling the output membership fields
does not suppress this work. Additional configuration/skill helpers may perform
fresh-session reset/file effects and emit warnings rather than fail a whole
restore; candidate-only postconditions and effect auditing are still necessary.

The bridge's fixed result does not attest that these nested effects were absent;
the owning envelope must deny and account for them. The synthetic interception
is evidence of the requirement, not an OS enforcement implementation. To qualify
immutable RC102 usage, the reviewed offline candidate envelope must demonstrate
its actual child/network/write restrictions, all expected or denied effects,
exact artifact/dependencies, preservation and partial-outcome cleanup. Otherwise
hold this path. A new runtime release is not assumed or implemented to hide the
gap, and no broader Doctor/config repair is used as a fallback.

The source bridge and fixture are a concrete integration input for the single
umbrella, not a complete restoration/acceptance capability. Exact packaged Linux
helper/import behavior, physical exclusive custody, durable unknown-outcome
handling, policy/credential reconnection and actual registration adoption/chat
remain unqualified. No real/cached image test or customer mount may be inferred.
