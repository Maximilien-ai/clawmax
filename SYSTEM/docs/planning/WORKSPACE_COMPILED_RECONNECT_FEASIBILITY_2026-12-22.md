# Scoped compiled-primitive workspace reconnect bridge — source qualification

For the single umbrella CLI PR253. No new PR, endpoint, loader/framework, runtime
release, real profile/Pod/image execution or provider call. Originals stay intact;
PR474 and the stopped in-place/SDK-loader path remain frozen.

## Current executable source

`SYSTEM/maintenance/workspace-reconnect-offline.cjs` exports
`prepareWorkspaceAgent(options, custody)`, a private integration library with no
CLI/HTTP exposure. It uses ordinary Node CommonJS and only these existing RC102
compiled primitives under `/app/SYSTEM/dashboard/dist/server/lib/`:

- `openclaw-config.js:writeDashboardManagedOpenClawConfig` (direct filesystem IO).
- `agent-model.js` pure identity model/backup/runtime/selection/preference helpers.
- `agent-model-policy.js:assertAgentModelPolicy` (read-only policy evaluation).

Source pin:953e4b92011156e685be1485f27f12e60a803d2b. The NEW scoped bridge, not an
existing endpoint, supplies create-only admission and bounded Markdown copying.
It deliberately does **not** import the high-level transfer, skills, workspace,
gateway or app/index modules and does not run their status/repair paths.

The owning worker must supply actual whole-fresh-candidate offline custody,
`custody.assertOwned`, canonical HOME/workspace/compiled roots, a bound private
registry entry and expected config digest, explicit settings and skill-artifact
digests. This callback/interface is **not proof or a grant of custody**. The
worker must exclude services/sidecars/restarts/other attached writers and supply
filesystem/network/process confinement before any operational use.

The bridge checks HOME/state/config alignment; canonical directories and regular
bounded files; valid keyed config without includes/legacy list; exact unchanged
config; absent global ID and agentDir; registry/workspace binding; existing skill
artifact hashes and a pre-approved model/catalog/policy. It refuses collisions,
unknown settings, missing artifacts and unsupported model choices before mutation.
It does not rename, upsert existing IDs, widen model policy or invent defaults.

Supported subset: OpenClaw, explicit primary, explicit no-backup with no existing
default fallbacks, known managed-home skill IDs, explicit selection/preference,
existing identity/soul/tools documents. Other/unknown choices remain reconnect-
required. Skill dependencies, execution requirements and arbitrary tool-policy
restoration are not proven by a SKILL.md hash. No secret values are accepted.

Under held custody it updates the approved identity metadata, copies at most64
regular Markdown files (each≤4MiB) into fresh agentDir, creates exactly one new
config entry with explicit model/skills via the existing writer, and checks paths,
settings and unchanged unrelated config/agent fields, defaults, other records and
gateway. Metadata normalization by the existing writer remains a declared effect.
No membership rebuilding, transfer-metadata generation, general skills setter,
model-catalog widening, session reset, SDK CLI or runtime process is needed.

Success is only `PREPARED_RECONNECT_REQUIRED`, prepared1/workingAgents0, tool policy
unresolved and credentials owner-reconnect. It is neither gateway adoption nor
working chat. Failure after mutation starts is `PARTIAL_HELD`; there is no blind
retry, rollback, activation, scheduling or whole-transaction receipt. Native
worker owns durable intent/reconciliation and must verify effective runtime
settings and fresh policies/credentials before starting services or accepting.

## Actual plain-Node disposable evidence

`SYSTEM/diagnostics/workspace-reconnect-compiled.test.cjs` runs a bounded child
with a new synthetic HOME/config/registry/workspace and constructed environment.
No inherited credentials, runtime/home data or old SQLite are used. The child
intercepts and denies every child-process and network entry used by the fixture;
the **current bridge attempts0 child calls and0 network calls**. Guards remain
strict; the test fails on an attempt. It verifies the app/index, transfer, skills,
workspace and gateway modules are absent from require.cache.

The fixture exits0 and checks:

- Missing explicit model/settings leave config bytes unchanged/reconnect-required.
- Missing skill-artifact digest and model outside fresh catalog refuse unchanged.
- Synthetic custody loss before mutation refuses unchanged.
- Explicit primary, nonempty known skill assignment and model/runtime identity
  metadata appear in the fresh config/copied Markdown.
- Existing defaults, another agent record, gateway fixture and unrelated tool
  deny policy remain unchanged. Reusing the ID refuses without changing bytes.
- No old agent SQLite is copied/created, no app/gateway starts, and the fixed
  result retains policy/credential gaps and `operationalReady:false`.

This uses a **local source-equivalent compilation**, not image-byte attestation:
existing standard TypeScript transpileModule emitted195 production CJS modules
from the exact public RC102 server snapshot, with existing task-owned dependencies.
It is not a full tsc typecheck or a fresh RC102 lockfile/image/Linux test. One
nonportable archived schema symlink was not followed/copied; fixture schemas came
from the exact public SYSTEM/schemas tree. No private implementation/target read.
No custom runtime loader/compiler is used by the executable fixture itself.

## Preserved failed high-level helper evidence

Initial source b82725cc33271e3209206b7f3b2ec57e8057ffbc called
`openclaw-agent-transfer.js:exportAgentToOpenClaw`. That module imported successfully
and prepared model/skills, but the strict zero-child-attempt test FAILED with13
intercepted/denied subprocess attempts and0 direct network attempts. The helper
always builds transfer metadata even with includeMemberships:false, leading
through getWorkspaceMembership/listAgents into lsof/curl gateway-health probes.
A characterization run retained the gap as operationalReady:false. No attempted
child process or network probe was allowed to execute. Those failures/logs remain;
the old helper has not been altered or called pure. The new scoped bridge removes
that eager path rather than monkeypatching SDK/helper code or relaxing guards.

## Remaining qualification and use boundary

The actual immutable image's compiled module exports/import closure, exact Node/
dependency artifact and candidate physical envelope still require independently
reviewed packaged tests. Do not label the local compiled tree as published RC102
bytes or infer source test custody proves real volume/lifecycle ownership.
The bridge reads private expected-state/reference inputs; their provenance and
secret-free classification are the owning worker's responsibility, not this
library or a caller-supplied boolean. No public serialization of filled plans.

Also unqualified: end-to-end native worker/operation integration, atomic durable
multi-effect receipts and failure recovery, hard-kill cleanup, complete target
inventory, skill/tool dependency availability, policy/credential reconnection,
SDK registration adoption and separately authorized chat/workflow acceptance.
The narrow bridge is an executable source integration input for umbrella253,
not a complete functional restore or authority for a live/cached-image run.

## Registry selector correction after source review

Review of initial89331661 found its lexical HOME prefix did not reject `../` or
symlinked intermediate directories. The selector now requires an absolute,
normalized/resolved spelling, strict path.relative containment beneath canonical
candidate HOME, lstat validation of every ancestor without following directory
symlinks, regular single-link final file and canonical final-path equality.
Binding validation/read occurs before helper-module imports and all writes.

Two disposable synthetic cases cover HOME/../outside-registry and a HOME-local
intermediate symlink to an outside fixture directory. A read trap proves neither
outside selector is read; config/identity bytes remain unchanged, and no target
agent directory is created. Both refuse PATH_REFUSED. The new regression fails
initial89331661 on its traversal case and passes corrected source; full compiled
fixture still exits0 with0 child/network attempts. No customer path/profile,
private config, real volume or image was inspected. These source checks do not
replace actual exclusive custody or solve races against a nonparticipating actor.

## Independent review and dangling target-entry refusal

CLI independently approved the bounded89331661 direction using its own exact
RC102 public source snapshot and standard195-module CJS compilation. Its plain-
Node fixture passed with0 child/network attempts and preserved settings/conflict
checks. This is source-equivalent library approval only, not packaged Linux,
physical custody or operational acceptance. It does not approve later deltas.

The already-pushed61715335 registry confinement correction supersedes the
known-vulnerable893 selector and must be bundled rather than reverting to893.
A further narrow review hardening now uses lstat on the target agent-ID entry:
any existing entry, including a dangling symlink, refuses ID_CONFLICT before
identity writes. The disposable dangling-link fixture proves REFUSED, unchanged
config/identity and no creation of its nonexistent target. It then removes only
its own synthetic link. Full synthetic fixture exits0 with0 child/network attempts.
Registry and dangling-link deltas remain visible for independent source review;
no live/helper/image execution or new release was performed.

## Independent confinement-delta approval

Web independently approved final1d7b66e4904f9f251319ff4a6146c5d9cf0ad2a9's narrow
confinement delta against89331661: normalized containment, ancestor lstat/canonical
binding before imports, and dangling-ID conflict. Its separate real-filesystem
synthetic regression found old893 attempted both outside registry reads (traversal
and intermediate symlink, one each); corrected1d7 refused PATH_REFUSED with0 reads.
Config and identity remained unchanged in all four cases. That refusal-ordering
review used empty synthetic compiled-module stubs, not actual SDK/helper execution.
The positive compiled fixture remains Dashboard's separately bounded evidence.
Linux artifact, actual custody, durable recovery, gateway adoption and policy/
credential qualification remain open. Complete-flow hold stays unchanged; no
profile/image/customer action or operational approval is inferred.
