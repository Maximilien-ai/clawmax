# Workspace ZIP → functional agent restore: source compatibility matrix

Source-only companion to the workspace transfer packet for the single umbrella
CLI PR253. No new component PR, live/private read, registration, activation,
provider call, release or PR474/in-place retry. Original instances stay intact.

Pins: RC87 public `ae7667c09b5553e35ab9832a62643f39c3fda469` exports the workspace
tree; target RC102 public `953e4b92011156e685be1485f27f12e60a803d2b` implements the
behavior below. All paths reference that immutable target's
`SYSTEM/dashboard/server/`. This is source inspection, not new functional chat
qualification. Earlier ZIP/group-history proof remains bounded to those tests.

**Conclusion: workspace import plus activation does not establish fresh SDK
registration, preserved capabilities or working chat.** The missing reconnection
must be explicit in the umbrella workflow before it claims functional restore.

| Item | RC87 workspace ZIP | Clean RC102 behavior / gap |
| --- | --- | --- |
| Agent documents | AGENTS/<id> Markdown and other in-tree files | `lib/workspace.ts:listAgents` scans managed identity directories, falls back to directory IDs even without SDK records. Visible agent is not registration proof. |
| Runtime registration | Old HOME/openclaw.json is outside scope | `index.ts:autoRegisterWorkspaceAgents` runs once during background-service startup for the then-selected workspace. It calls `agents add` with new workspace/agentDir. Later import/activate does not call it; skipped failures are logged. |
| Workspace activation | Metadata and files, no active server transaction | `routes/workspaces.ts PUT/:id/activate` sets active ID then responds; asynchronously syncs workflows. It does NOT register agents or sync agent models. Workflow failures occur after response. |
| Model/runtime selections | IDENTITY.md can contain Model, Backup Model, Model Selection, Runtime, tags; workspace defaults may be in integration config | `lib/agent-execution.ts:resolveAgentExecutionConfig` prefers local identity, then matching/global record/default policy, and can substitute unsupported hosted models. Settings that existed only in old HOME are absent. Exact selection must be compared, not presumed preserved. |
| Tool instructions | TOOLS.md survives | Tool prose is not SDK tool allow/deny/sandbox policy, plugin availability or consent. Such global/agent config outside the ZIP is not reconstructed from prose. |
| Skill assignments | Installed/in-tree skill files can survive | `lib/skills.ts:getAgentSkills` reads agent assignments from OpenClaw config, not TOOLS.md. A fresh missing record returns[]; copied files do not restore assignment or required global packages. |
| Credentials | Excluded secret stores/global auth deliberately absent; arbitrary workspace secrets can still be present | Provider/OAuth/runtime-CLI sessions, secret-broker grants and reference resolution require fresh target setup. Do not restore old HOME/SQLite/key material to fill gaps or treat a copied reference as resolved credentials. |
| History | Workspace message/archive files survive (tested group read) | Native SDK agent/session/auth SQLite and non-OpenClaw runtime transcripts outside workspace remain absent. Fresh chat creates new runtime state. Old native-session continuity is not restored by workspace ZIP. |
| Workflows | Definitions and old execution records survive; older run inputs may contain secrets | IDs, participants, runtime paths, required skills/models and credential references must resolve on target. Activation may schedule enabled workflows; no unattended functional probe during restore. |

## Existing supported surfaces, with their actual side effects

All Dashboard routes retain the parent Dashboard authentication contract. Listing
or HTTP200 alone must not be promoted into restored-agent acceptance.

- `GET /api/agents` lists workspace-visible agents. It is useful for inventory,
  but falls back to directory names and does not prove SDK registration/chat.
- `POST /api/agents/:id/export-openclaw` already calls
  `lib/openclaw-agent-transfer.ts:exportAgentToOpenClaw`. It copies Markdown to
  the **fresh** HOME agent directory, writes transfer metadata and upserts the
  shared config entry pointing at the imported AGENTS/<id>. Body options are
  `targetId`, `includeSkills`, `includeMemberships`. This is a candidate explicit
  materialization step, not a qualified atomic reconnect transaction: it can
  update an existing same-ID global entry, reads assignments from the fresh
  config, does not recover lost old assignments/policy/model-only overrides,
  and does not prove gateway adoption or successful execution. Preserve IDs by
  default; detect conflicts before writing. No invocation is requested here.
- `PATCH /api/agents/:id/model` validates policy, writes live primary/backup
  configuration and identity metadata, and can reset chat state when changed.
  `PATCH /:id/runtime` changes the pinned runtime. Use only an explicitly reviewed
  reconnection plan, never as silent fallback to obtain a passing probe.
- `GET/PUT /api/skills/agent/:agentId` read/set validated skill assignments.
  Skill artifacts, compatibility and permission must be established first.
- `GET /api/integrations/config`, `/status`, `/runtimes` and
  `PUT /api/integrations/config` expose target configuration/setup surfaces.
  They are not transport of old secret values or proof of provider acceptance.
- `POST /api/agents/doctor` is a broad diagnostic/repair route; even a selected
  agent fix may repair documents, register an agent and alter fresh runtime
  state. Platform work can inspect/restart a gateway in broader mode, and probes
  can invoke a real model. It is NOT a narrow approved reconnect primitive.
- `POST /api/agents/:id/chat/messages` resolves runtime/model/session policy and
  dispatches actual execution. It is a later separately reviewed fresh-chat
  acceptance action, not a metadata check. Do not send an automatic test prompt
  or incur provider activity based on this source report.

Sources: `routes/agents.ts`, `lib/openclaw-agent-transfer.ts`,
`lib/agent-execution.ts`, `lib/skills.ts`, `routes/integrations.ts`,
`index.ts`, `lib/workspace-agent-registration.ts`. Internal gateway registration
also exists (`lib/gateway-rpc.ts:registerAgent` uses config.patch), but it is not
a standalone exposed Dashboard reconnect route or proof of application.

## Manifest and identity boundary for the umbrella PR

The existing workspace export manifest1.0.0 carries workspace metadata, broad
includes/notes, dashboard count and integration defaults. It has **no complete
per-agent runtime registration/model/tool-policy/credential-reference inventory**.
`TransferMetadata` in the separate agent-transfer helper contains agentId, skills,
groups and communities, but workspace ZIP export does not generate it from old
runtime settings; generating it on the clean target cannot recover missing facts.

If required for functional equivalence, define an explicitly reviewed non-secret
reconnection contract in the umbrella PR: source workspace/agent IDs, destination
relative paths, declared runtime and model/backup/selection choices, skill IDs and
artifact requirements, required tool-policy/permission descriptors, opaque fresh
credential setup requirements, conflicts and expected per-agent verification.
This is a **proposed new contract**, not fields claimed to exist in the old ZIP.
Unknown old settings remain unknown; do not request raw config/credentials here
or invent policy from TOOLS.md. Qualification must establish the allowed source
for these facts and fresh target setup without full HOME restoration.

Workspace import assigns a new registry ID, target slug/path and timestamps;
original manifest IDs/paths remain historical. Agent subdirectory IDs are not
renamed by workspace import. Same agent ID across workspaces can collide in the
single global config. `PATCH /api/agents/:id/rename` renames its directory and
rewrites group/community textual references, but is not a complete migration of
SDK records, workflow references, skill assignments, external bindings or native
sessions. Do not use it as a general collision resolver. Map explicit references
and retain originals; refuse unresolved conflicts or stale absolute paths.

## Reviewable path and remaining acceptance

The compatible path is conditional: privately validate the workspace archive →
import inactive into the clean persistent target → verify file inventory and
runtime-state exclusions → resolve the declared reconnection requirements and
fresh credentials → explicitly materialize allowed agents without collisions →
verify exact fresh runtime records/policies → separately activate and qualify
storage, selected models/tools/skills, fresh chat and required workflow behavior.
Every step needs a concrete owning-worker implementation and failure receipt;
no existing single endpoint performs all of it. Activation also enables scheduling
and is not a substitute for pre-activation validation.

The earlier byte/group-history tests prove neither this sequence nor provider/
plugin execution. Do not label the umbrella workflow functionally complete until
its synthetic integration and independently reviewed target-acceptance contract
cover the missing steps. Cloud and on-prem share these Dashboard API/source gaps;
worker transport, persistent mounts, auth custody and clean installation remain
platform-specific qualification owned by CLI. No additional component PR or live
operation is requested by this document.
