# Offline agent-schema migration: precise runner gap and core qualification

Status: **core conversion supported; requested standalone runner unavailable / not
qualified**. This answers the source-only request for an explicit-inventory agent
schema21/22→24 procedure against OpenClaw
`c074824a27c96d3983043f9eeb33823cd1772d8c`. No customer path/state is needed or
requested. No runtime, doctor, gateway, release or deployment action is authorized.
This is a small missing adapter/qualification boundary; it does not require the
unfinished generic fleet full-state executor to exist.

## Exact gap

The SDK contains conversion machinery, not an already qualified command with the
requested inventory, confinement, fixed output and multi-store resume contract.
Its internal
[`migrateOpenClawAgentDatabaseForMaintenance`](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/state/openclaw-agent-db-maintenance.ts#L84)
is callable from a version-pinned source adapter, but **calling it is insufficient**:

| Boundary | Pinned behavior | Missing adapter proof |
| --- | --- | --- |
| Success detection | Returns `void`; absent ownership metadata or unsupported marker agreement can return without converting. Future versions throw. | Strict input preflight and independent postcondition; no successful-row count based on return alone. |
| State ownership | `withAgentDatabaseMaintenanceLease` owns a real shared-state lease, drains/checks agent handles and runs integrity workers. Default options prepare shared state. | Same owning coordinator/root as target stores; gateway exclusion plus real maintenance lease; no synthetic replacement coordinator. |
| Shared compatibility | RC87-pinned SDK source uses shared schema17; c074 uses19. `schemaPolicy:'existing'` supports limited existing-schema lease operations. | Qualify the complete existing17-coordinator +agent21 conversion path and its allowed writes. Do not assume the option qualifies all downstream writes or force shared19 repair. Actual target version remains unknown. |
| Write set | API invalidates shared integrity verification before opening the target; can rebuild indexes; migration writes database formats/markers. | Admit shared lease/integrity/SQLite sidecars as explicit effects or refuse before dispatch; it is not literally an agent-file-only mutation. |
| Filesystem scope | API receives an agent ID/path; Doctor's separate lock wrapper checks in-root paths, symlinks and hardlinks. | Explicit local manifest; complete path/alias/SQLite/WAL/SHM closure; held file identity and writer exclusion across awaited work. |
| Privacy/output | SDK logs can include local agent IDs, paths, indexes and versions. | Keep raw diagnostics local; emit only reviewed fixed status/counts; bound output and workers. |
| Multi-store outcome | Each conversion has its own transaction; no fleet-wide transaction or durable external per-store completion ledger. | Stop on failure, retain partial completion, verify/reconcile before resume; no claim that all prior stores rolled back. |
| Installed entrypoint | Broad `doctor --fix` changes other surfaces. Public sqlite-runtime SDK exports do not expose the maintenance API/lease pair as a ready explicit-inventory command. | A reviewed artifact bound to c074's internal source APIs/dependency/runtime layout, with exact entrypoint and cleanup contract. No guessed hashed-dist import. |

Source anchors:
[maintenance lease](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/state/openclaw-agent-db-maintenance-lease.ts#L123),
[lease storage existing policy](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/state/openclaw-state-lease-storage.ts),
[Doctor lock/path checks](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/commands/doctor-sqlite-maintenance-lock.ts#L164),
[public sqlite surface](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/plugin-sdk/sqlite-runtime.ts),
[old shared contract17](https://github.com/openclaw/openclaw/blob/ec9c1a13db8938e5a3eaa51fca2e981cde2395a9/src/state/openclaw-state-db-contract.ts#L20),
[current shared contract19](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/state/openclaw-state-db-contract.ts#L20).
These are source facts, not observations of Test10's current schemas.

## Minimal adapter procedure to qualify

This is a concrete design boundary, **not an executable supported runbook**:

1. Accept a locally held explicit manifest binding one owned state coordinator
   and every selected agent ID/store, expected markers21/22 (or an explicitly
   reconciled completed24 store), file identities and SQLite sidecars. Reject
   aliases, duplicate identities, normalized-ID disagreement, missing/ambiguous
   ownership, unsupported layout or external paths outside the admitted mapping.
   Manifest completeness needs an independent caller inventory assertion; a
   conventional-directory scan cannot invent that proof.
2. Bind the exact c074 adapter and runtime/dependencies. Start no gateway or
   OpenClaw CLI and load no config/plugin repair route. Use an isolated process
   with explicit environment, bounded private scratch/logs, OS network denial
   and writes confined to admitted stores/coordinator/sidecars/operation ledger.
   Source templates and SDK code stay read-only. No credentials are required as
   migration input merely because they exist in the same profile.
3. With external writers stopped for the admitted set, acquire the owning
   gateway maintenance lock and the **real** agent-database maintenance lease
   for that same state root. Check active ownership, identity and lease freshness
   before each store and publication. Hold through integrity workers, final
   checks and cleanup. Cooperative SDK locks are not a substitute for excluding
   arbitrary nonparticipating writers. Never delete/recreate lease rows to gain
   admission or move coordination into scratch to bypass a live owner.
4. Validate the complete batch read-only before the first migration: matching
   role/owner/version21/22 and supported historical layout, plus shared-state
   compatibility for the chosen lease policy. Capture local logical preservation
   checks and custody of the pre-migration state. Refuse instead of silently
   migrating shared state, enabling repair or expanding the manifest.
5. Persist operation intent before each exact target call. Invoke the pinned
   maintenance API under the held owner. Independently reopen/validate owner,
   both markers24, canonical schema, integrity and logical preservation; record
   completion durably only after those checks. A `void` return, heartbeat or
   successful health call does not complete a store. Keep API index-repair/shared
   integrity effects inside the admitted write boundary.
6. Stop on the first failure/ownership loss; wait for/terminate only owned workers
   within reviewed bounds and retain the ledger and private local diagnostics.
   Report fixed counts/status: validated, completed, failed/unknown, unattempted.
   Keep the runtime stopped on partial or unknown outcome. Resume only after
   fresh inventory/identity/ownership checks: a24 marker requires full completion
   verification; an old marker requires verifying transactional rollback and the
   supported old layout. Never reapply based solely on the last receipt or reuse
   lost authority. Preserve prior successful conversions as partial completion;
   restarting the old image is not their rollback.

No automatic retry, broad Doctor fallback, index/lease deletion, WAL removal,
immutable-SQLite shortcut, raw customer output or RC87 downgrade is part of this
procedure. Configuration, plugins, keys and unrelated workspace bytes require
preservation assertions; any required mutation outside this boundary is a new
unsupported condition, not permission to broaden the operation.

## Fresh synthetic core evidence

On local Node24.19, a two-minute bounded developer run of the **unchanged pinned
upstream** `src/state/openclaw-agent-db.storage-migration.test.ts` passed
**16/16, exit0, 20.55s**. It used a newly owned synthetic HOME/TMPDIR, a constructed
environment without inherited credentials and one Vitest fork. No customer
profile, gateway, doctor command or actual migration target was used.

Covered source fixtures:

- Genuine schema21 and deployed22 layouts retain their published fixture bytes.
- Both21/22 convert to current24 with UTF-8 and UTF-16le historical fixtures,
  preserved decoded transcript/memory/usage rows, ownership and version publication.
- Publication refused by the maintenance scope, publication interrupted and
  maintenance authority lost each roll back the tested per-database conversions.
- Unsupported22 mapping/extra-column/view/draft shapes are rejected unchanged;
  deployed ownership checks include a5000-session fixture.

The upstream fixture suite exercises schema/lease internals, **not** a newly
written explicit-inventory runner or complete shared17 coordination path. It
supplies no multi-store crash ledger/resume, hard-process-kill, deployed namespace
confinement, closed-network, configuration/key preservation or reverse-image
qualification. The SDK test checkout has unrelated previously approved gateway
changes; all referenced state/migration/lock/test files were checked unchanged
against c074. This is developer source proof, not pinned24.22.3 image acceptance.
No whole-file byte equality is claimed for converted formats; tests verify the
specific preserved logical data and transactional rollback assertions.

Reproducible local test configuration (inside a task-owned prepared c074 SDK;
existing dependencies only, no install):

```ts
import { defineConfig } from 'vitest/config'
import { sharedVitestConfig } from './test/vitest/vitest.shared.config.ts'
export default defineConfig({ ...sharedVitestConfig, test: {
  ...sharedVitestConfig.test,
  include: ['src/state/openclaw-agent-db.storage-migration.test.ts'],
  exclude: [], pool: 'forks', maxWorkers: 1, isolate: true,
  fileParallelism: false, passWithNoTests: false,
} })
```

Run only this synthetic suite with the prepared SDK's Node/Vitest and isolated
HOME/TMPDIR/environment. The local bounded run used120s outer timeout,3s TERM
then KILL escalation on expiry; no timeout occurred. Test config was temporary
and removed afterward; local synthetic output remains as qualification evidence.
A standalone adapter must separately pass the explicit inventory, actual lease,
write-confinement, worker cleanup and partial-resume cases above before claiming
the requested supported procedure. No new Dashboard release is assumed by this
source gap; an independently reviewed, version-bound maintenance artifact can
be qualified separately.

## Later source adapter checkpoint; tonight's in-place path stopped

A concrete thin source adapter now exists at frozen
`b1f12ba6ccf516583ab6816800b3d8b5ead1afdf` on
`feat/offline-agent-schema-adapter` under `SYSTEM/maintenance/`:
[component and exact limits](https://github.com/Maximilien-ai/clawmax/blob/b1f12ba6ccf516583ab6816800b3d8b5ead1afdf/SYSTEM/maintenance/README.md).
This supersedes the earlier absence of source implementation, while preserving
the missing executable/operational qualification boundary.

Initial component96d731f1 passed11 tests, independently reproduced by CLI. Final
hardening passed14/14 real-SDK integration cases (15.90s), including exact old
shared17 DDL with genuine21/22 conversion, committed WAL, real gateway/maintenance
lease contention, preflight metadata/alias refusal, preserved synthetic history/
key/settings bytes and durable intent/reconciliation without remigration. Final
source hardening awaits independent review. No live profile acceptance claimed.

A full non-Vitest synthetic smoke worked locally using existing tsx with the SDK
working directory. CLI's separately frozen four-file snapshot FAILED isolated
cached Linux amd64 Node24.19 qualification with ESBUILD_PLATFORM_OR_LOADER,
exit1; exact owned cleanup verified. This captured snapshot is not relabeled as
final-hardened-byte Linux proof. The existing jiti path also refused in a local
synthetic run; failed results remain preserved. No custom loader framework was
retained and no new package/image/loader experiment follows tonight.

**Tonight's live in-place path is STOPPED**, before the02:47UTC decision cutoff.
No schema attempt, retry, broad Doctor, new release, deletion or cutover was
performed or requested. The next owning source path is worker backup →
replacement → restore, retaining originals/data/keys until restored acceptance.
CLI separately reported both original HTTPS endpoints returned200; Dashboard did
not probe them and this does not establish history/login/storage acceptance.
The component remains reusable source, with Linux artifact, caller confinement,
complete inventory/preservation, hard-kill/ledger recovery and installed acceptance
still separate. No further task source or qualification runs tonight.
