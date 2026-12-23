# Workspace-only RC87 → clean RC102 source qualification

Scope: export WORKSPACES from the original runtime, install a clean agreed RC102,
then import workspaces. **Do not restore the old OpenClaw HOME, agent SQLite,
credentials or encryption keys as a full-state image migration.** PR474 and the
stopped in-place/loader path remain frozen. This packet is source qualification
and a worker contract proposal, not a live export/import/provision/delete receipt.

## Pinned source and actual synthetic evidence

RC87 public source `ae7667c09b5553e35ab9832a62643f39c3fda469`; RC102
`953e4b92011156e685be1485f27f12e60a803d2b`. The diagnostic
`SYSTEM/diagnostics/workspace-transfer-rc87-rc102.cjs` checks hashes of the exact
export/import/auth-mount-related route and archive helpers exercised. It loads
separate git-archive source snapshots with separate synthetic HOME/workspace/
registry and constructed credential-free child environments; the only bearer
values are explicit synthetic tokens. It starts no listening server or gateway.

Both child phases exit0. Actual RC87 export handler → ZIP → actual RC102 import
handler produced:

- Three real auth-middleware checks per version: absent/wrong bearer401; correct
  synthetic Dashboard bearer accepted. Parent route auth mounts were separately
  inspected at each pinned index.ts. This is not a deployed HTTP credential test.
- Six files retained byte-for-byte: agent identity, group catalog, workspace group
  history, workflow execution JSON, ordinary notes and workspace dashboards.
  RC102's real scoped `getMessages` reads the imported legacy group history.
- Root `.git/config`, `SYSTEM/.clawmax/**` and
  `SYSTEM/integrations.secrets.json` absent. An old-runtime sentinel under source
  HOME outside the workspace is absent; destination old HOME/agent inventory is
  not restored. This verifies the separate-directory fixture, not every layout.
- `activate=false` preserves destination active selection. Omitting it activates
  the import. Duplicate destination refuses without replacing it.
- Seven extraction refusals: parent traversal, backslash traversal, symlink,
  duplicate entry, individual-size, total-size and entry-count limits. Outside-
  HOME and symlink-escape destination resolution also refuse.
- A failing/cancelled export destination settles destroyed through the real
  streaming route/helper. This covers pipeline rejection/abort, not a deployed
  reverse-proxy TCP disconnect or proof that every filesystem read stops instantly.

Qualification uses local Node24.19 and the existing task-owned RC105 npm-ci
modules via symlinks. Export/import/helper sources are pinned and hash-checked;
this is **developer source compatibility evidence**, not exact RC87/RC102 image,
lockfile, Linux, full HTTP body-parser or installed acceptance qualification.
No production code, tag, image, live source/target or dependency file was changed.

## Actual contents and exclusions

The export is a recursive `**/*` with dotfiles enabled beneath the registered
workspace path, plus a manifest containing original workspace metadata/path.
Both versions' exclusion list is exactly `.git/**`, `SYSTEM/.clawmax/**`, and
`SYSTEM/integrations.secrets.json`. Runtime HOME is excluded **by location only**
when it lies outside that tree. A workspace rooted at HOME or containing copied
runtime files does not inherit a universal HOME/SQLite/key exclusion.

The synthetic ZIP and import **also preserve** workspace-local `.env`, nested
credential JSON, nested `.openclaw/.../openclaw-agent.sqlite` opaque fixture bytes,
workflow-run input secrets and workspace dashboard share tokens. RC87 exports
old execution JSON unchanged; RC102's newer export sanitization does not sanitize
an already-produced RC87 ZIP on import. The archive is sensitive. Manifest claims
about excluding server .env and a stale note saying import is not implemented
must not override actual paths/handlers. Workspace content is not generically
secret-free and imported share tokens are not automatically rotated.

Workspace documents, ordinary files, templates/workflows, dashboard definitions,
workspace message/archive files and non-secret integration-default files inside
the tree can transfer. Old runtime agent chat/session/auth SQLite outside the
workspace does not transfer; fresh-runtime login/provider credentials, skill
secrets/grants and excluded encrypted stores need separate fresh setup. File
roundtrip is not proof of all imported agent executions, workflow functionality,
external integrations, native agent chat history or private plugin compatibility.
Internal absolute paths in documents/manifests are not globally rewritten.

## Worker-consumable auth and transfer contract proposal

1. Bind one authorized original instance/workspace and one clean RC102 target to
   an operation. Use separately held **existing Dashboard** bearer credentials
   or Dashboard sessions for each instance. `requireGitHubAuth` accepts a valid
   Dashboard session or falls back to `auth.getOrCreateToken()` equality. Token
   precedence is existing `DASHBOARD_TOKEN`, then the server-relative
   `.dashboard-token` (`__dirname/../.dashboard-token`). Compiled/runtime location
   must be resolved by the reviewed worker. Do not invoke token creation to fill
   missing auth, set bypass, reuse package-reader/Web-admin/control-plane tokens,
   dump environment, return credentials or put them in query strings/logs.
   This full Dashboard token has no server-enforced workspace-only scope; the
   worker must restrict itself to the admitted methods/instances/workspace IDs.
2. Quiesce admitted workspace writers for a coherent export, or report that a
   running-tree export is not a snapshot. No old SQLite maintenance is required
   merely to export a separate workspace tree. Retain the original instance and
   its state; exporting does not authorize deletion or cutover.
3. `GET /api/workspaces/:id/export` with source auth. Require successful ZIP
   response, trusted instance origin/TLS and no credential-bearing redirects.
   Bound streamed bytes/time locally; the export itself has no200MiB output cap.
   Keep ZIP in operation-owned private staging. Bind transfer integrity locally;
   do not publish raw archive, manifest paths, secret content or fingerprints.
4. Audit the archive privately before target dispatch: require the intended one
   workspace, expected inventory, safe paths and declared size bounds; reject
   runtime HOME/agent-store/key artifacts that contradict this workspace-only
   scope. Do not silently copy them or assume the exporter removed them. Handle
   workspace-contained secrets under the owner's transfer consent and private
   custody policy; additional redaction/exclusion is not supplied by these
   immutable routes. No new live data has been requested to resolve this here.
5. `POST /api/workspaces/import-zip?activate=false` with target Dashboard auth,
   `Content-Type: application/zip`, and the **raw ZIP bytes** (not multipart).
   Optional `targetName`; use `targetPath` only when bound to a fresh persistent
   target inside HOME or configured `CLAWMAX_WORKSPACE_IMPORT_ROOTS`. The default
   target is `HOME/.openclaw/workspaces/<slug>`; its persistence must be verified
   against actual target mounts, not assumed. Destination must not exist. Use
   separate private source/target credential handles; the archive needs no old
   HOME/key restoration to import workspace files.
6. Preserve returned workspace ID locally; verify copied inventory/content and
   intended inactive registration, then qualify target auth/workspace/history/
   fresh agent operation before a separate activation decision. Do not equate
   `{ok:true}` with full acceptance or automatically retry an ambiguous import.
   Worker tracks original retention, target ownership, transfer and cleanup.

This is a proposal for CLI's supported reviewed worker integration. No such live
worker capability, credential-resolution implementation, target persistence or
operation admission is established by the tests. Owner authorization of the
workspace route does not convert source tests into worker implementation proof.

## Import validation, activation and failure behavior

HTTP uses `express.raw` and a200MiB body limit. Extraction caps25,000 entries,
200MiB per entry and1GiB declared total uncompressed bytes; tests use reduced
synthetic bounds. Python zipfile rejects unsafe paths/links and exclusive file
creation rejects duplicates. These are boundary guards, not a complete semantic
archive validator: manifest is parsed/cast without a versioned schema check, and
single-root selection counts non-dot directories while ignoring other top-level
files/dot directories. Manifest inventory/counts are not transfer attestation.

Import copies contents (filtering every `.git` path segment), registers a new ID
with new registry timestamps, and defaults to changing the active workspace.
It does not call the explicit activation route's workflow-cron synchronization.
The separate activation route syncs workflows (not agent registration/models), and the scheduler
can activate enabled schedules; imported workflow/agent documents are not inert
forever. `activate=false` is essential for the initial receipt but is not an OS
execution sandbox or a guarantee against all other background workers.

Copy and registry save are not a single transaction. Failure may leave a partial
destination or a copied directory without successful registration; a retry then
refuses an existing path. A lost HTTP response is an unknown result requiring
reconciliation. The upload temp ZIP and extracted tree have **no finally cleanup**
in the pinned handler/helper; client cancellation or failure is not cleanup proof.
Worker-owned private scratch lifetime and exact target/temp cleanup need explicit
implementation; do not sweep unrelated directories or originals. Error bodies
and raw server logs can contain paths and must not be forwarded as public status.

## Reproduction and remaining boundary

Create independent git-archive snapshots of each pinned `SYSTEM/dashboard/server`
with compatible existing modules; run the diagnostic with explicit
`RC87_DASHBOARD_ROOT`, `RC102_DASHBOARD_ROOT` and `QUALIFICATION_NODE_MODULES`.
The diagnostic creates only owned `/private/tmp` synthetic fixtures, keeps their
logs for review, and bounds each phase60s/output2MiB. Its direct handler invocation
already supplies a Buffer, so it does not execute the HTTP200MiB body-parser limit.

The source roundtrip/negative cases are complete. Remaining delivery is the
reviewed CLI worker auth/transfer/archive-scope/persistence/cleanup and fresh
instance acceptance path. No live export/import/provision/delete has occurred;
PR474 and in-place attempts remain untouched. Originals remain retained.

## Follow-up: exact local-worker auth and inactive-scheduler proof

The proposed wire operations are `cloud_workspace_export` and
`cloud_workspace_import`, bound to one workspace/artifact/operation. CLI owns their
implementation. A fixed Node HTTP bridge inside the exact UID-pinned application
Pod can read an **existing** `DASHBOARD_TOKEN` locally or the compiled token file.
RC87's Docker CMD is `/app/SYSTEM/dashboard/dist/server/index.js`; the compiled
`auth.js` under `dist/server/lib` resolves `../.dashboard-token` to
`/app/SYSTEM/dashboard/dist/server/.dashboard-token`. Environment token precedence
still applies. Resolve the actual pinned Pod/container and configured port; do not
assume another filesystem layout has this path. Read missing auth as a fixed
refusal, never call `getOrCreateToken` to manufacture worker credentials. Token
bytes remain inside the Pod bridge and its Authorization header. No environment
dump, token stdout, package credential, Web-admin credential or auth bypass.
This is a feasible source contract, **not a claim the worker bridge exists**.

Inactive scheduling was checked beyond the registry pointer:

- Pinned `scheduler.startScheduler` performs one initial `syncAllWorkflows`;
  `syncAllWorkflows` reads `listWorkflows`, whose directory comes from active/
  scoped `getWorkspacePath`. The scheduler contains **no periodic all-workspace
  registry scan**. Cron timers are established from those selected workflows.
  Its asynchronous gateway-cron synchronization records the selected root and
  refuses if that workspace changes while waiting.
- After real inactive import, the synthetic test observes all `readdirSync`
  accesses to the imported WORKFLOWS tree. Calling the real `startScheduler`
  (gateway synchronization disabled to avoid any RPC) and another real sync
  produces **zero inactive imported-workflow scans**. This tests the public
  selection boundary; it does not launch enabled schedules or a gateway.
- The explicit activate route calls `syncAllWorkflows({syncCronRegistrations:true})`;
  import with `activate=false` neither invokes it nor changes the active ID.
- `dev-brief-delivery-worker` is a distinct15s worker gated by
  `CLAWMAX_DEV_HOST_SKILL_CHAT=1`. It can explicitly select
  `CLAWMAX_DEV_HOST_WORKSPACE_ID` with `withWorkspace`, independent of the active
  ID. A clean target's admitted deployment must leave that development facility
  disabled/unbound to the import. Do not assert universal inactive execution
  isolation across custom workers/private plugins from the public scheduler proof.

The source87 export cancellation test uses the actual route/helper and a writable
stream that fails on its first chunk. Pipeline rejection settles the response as
destroyed; the helper aborts/destroys the archive and consumes delivery rejection.
There is no export ZIP staging file in that streaming route. This does not qualify
worker cancellation cleanup, source TCP/proxy behavior or import temp-file cleanup.

Before dispatch the worker must refuse old runtime state embedded in the ZIP,
including nested `.openclaw`/agent SQLite, under its declared workspace-only
archive policy. The immutable102 endpoint itself copies such files; this packet
has deliberately proven their inclusion instead of pretending a filter exists.
A private archive inspection/filter policy and independent validation of any
transformed artifact must precede import. No actual private archive was inspected.

Target import also checks tenant workspace capacity before processing. A clean
instance already has a default registration; available import capacity and fresh
persistent target selection must be established without quota bypass or blind
baseline deletion. A lost POST response is **UNKNOWN/no replay**; reconcile the
private target/registry/artifact receipt before deciding any next operation.
Original instances remain intact throughout qualification and replacement trials.

## Follow-up: executable modes and partial-import reconciliation

An additional synthetic `scripts/probe.sh` is chmod0755 before real RC87 export.
The ZIP Unix mode is verified as0755. Its bytes survive real RC102 import, but
its destination mode is **0644 under umask022**, with no execute bits. The pinned
extractor creates files with Python `open(destination, 'xb')` and does not apply
ZIP Unix permission bits; the later copy preserves the extracted file mode.
Generally extraction mode follows0666 masked by the process umask, not the
archived0755. This is a compatibility limitation of immutable RC102, not a fix.
A worker must report/refuse unsupported executable-mode requirements or use a
separately declared and qualified preservation step; no blanket chmod or running
imported scripts is authorized by this source test. Seven files now roundtrip
byte-for-byte, with script mode loss explicitly asserted.

Existing supported reads are authenticated `GET /api/workspaces` and
`GET /api/workspaces/:id`. They return registrations, not an import-operation
receipt, archive identity, verified filesystem inventory or durable transaction
status. There is no dedicated import reconcile/status/rollback/temp-cleanup API
in the pinned route/helper. Source-inspected DELETE only removes a registration;
it does not remove copied workspace data, upload ZIP or extracted temporary tree,
and it rejects active/default workspaces. It is not partial-import rollback.

A real handler test injects a synthetic registry-save failure after the copy.
The result is500; the copied destination remains, and registration is present in
the manager's in-memory array but absent from the on-disk registry. Thus even a
same-process GET can see a non-durable registration. This is stronger evidence
for UNKNOWN/no replay, not a cleanup command. Worker-owned reconciliation must
bind exact candidate/operation/destination/archive, compare durable state and
owned files without exporting contents, and avoid deleting originals or unrelated
data. If no supported reviewed candidate-local path exists, keep UNKNOWN held;
do not substitute DELETE or repeated POST. Server-generated temporary paths are
not returned as cleanup receipts, so their ownership/lifetime needs an explicit
execution-envelope design rather than an unrelated-directory sweep.

The first new synthetic query test accidentally selected the same-path DELETE
handler because its helper did not distinguish HTTP methods. It affected only a
disposable fixture registration and failed its assertion; the log is retained.
The test dispatcher now selects GET explicitly. The corrected final export/import
phases both exit0, verify actual GET registration reads and the partial-save
failure described above. No live/customer operation occurred in either run.


## Functional restore boundary

The [functional-agent source matrix](WORKSPACE_FUNCTIONAL_AGENT_RESTORE_2026-12-22.md)
records missing runtime registration, skills/tool policy and credential reconnection.
The earlier statement that workspace activation synchronizes agent models was
overstated and is corrected above: exact RC102 activation only sets the active
workspace and asynchronously synchronizes workflows. No working-agent/chat or
complete restore acceptance follows from the existing ZIP/group-history tests.
