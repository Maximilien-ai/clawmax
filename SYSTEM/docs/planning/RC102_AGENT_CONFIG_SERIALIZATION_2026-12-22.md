# Immutable RC102 reconstruction: exclusive ownership versus existing locks

Source-only answer for umbrella CLI PR253; no new endpoint, repair, runtime probe,
private/customer read or release. Pin: public RC102
`953e4b92011156e685be1485f27f12e60a803d2b`; SDK
`c074824a27c96d3983043f9eeb33823cd1772d8c`. Earlier workspace/functional/reconnection
contracts and original-retention requirements remain unchanged.

## Decision

**In principle yes, under genuinely complete external writer exclusion:** the
existing helper's load/read/upsert/write is synchronous in one Node process. If
no other process/thread/request/deferred writer can mutate the exact candidate
config between a trustworthy absent-ID check and completion, an upsert cannot
replace an ID that remains absent. This is a conditional property, not an
implemented or qualified running-candidate procedure.

**Existing running RC102 HTTP isolation/serialization does not establish that
premise.** There is no shared Dashboard lock/CAS spanning read and upsert, no
public drain-all-config-writers barrier, and no registered atomic create-only
precondition on `export-openclaw`. Disabling ingress excludes new external
requests, not startup/deferred/in-flight/internal/SDK/private writers. Quiet time,
HTTP200, a client mutex or a new advisory lock that writers ignore is not proof.
No supported running-candidate no-overwrite path was established by this audit.

## Exact write semantics and concrete races

`server/lib/openclaw-agent-transfer.ts` loads the home config, finds a record by
ID/workspace or finally ID alone, and unconditionally upserts it. Its config
loader catches read/parse errors and returns an empty roster: an absent-ID check
must therefore require a valid complete config, not treat read failure as absence.

`server/lib/openclaw-config.ts:writeDashboardManagedOpenClawConfig` validates some
structure, re-reads the latest config to preserve **gateway fields only**,
normalizes/canonicalizes the roster, then calls `fs.writeFileSync` directly. It
has no expected-hash/absent-ID predicate, mutex, shared SDK-lock acquisition or
atomic file publication. Duplicate roster IDs canonicalize last-wins, not refuse.

Two source-level counterexamples require no customer experiment:

- Worker observes no agent A; another admitted actor creates A; the subsequent
  HTTP helper finds A and overwrites/upserts it rather than reporting conflict.
- Helper reads a roster; another process adds B before its write; preserving the
  latest gateway subsection does not preserve B in the stale whole-config write.

One synchronous JavaScript call prevents a second event-loop callback from
interleaving *inside that call on that process*. It does not cover an external
precheck, another process/worker, pending child CLI or provider/volume writer.

## Audited public writer families and their coordination

Paths below are under `SYSTEM/dashboard/` at the pinned public commit. This is a
source inventory of writer families, **not certification of every active actor
in an unobserved combined/cloud/on-prem deployment**.

| Writer family | Concrete source | Why ingress-only/one worker lock is insufficient |
| --- | --- | --- |
| Container bootstrap/supervisor | `docker-entrypoint.sh`: ensure CLI/config-set, sync config, conditional legacy Doctor, auth preparation, gateway supervision | Runs before the app; any restart can repeat it. External ownership must prevent restart/sidecar bootstrap too. |
| Dashboard startup | `server/index.ts`: startup heal and unawaited autoRegisterWorkspaceAgents invoking CLI agents add | Deferred background startup is not completed by a health response or workspace import. No dedicated completed/drained registration barrier exposed here. |
| Agent lifecycle | `server/routes/agents.ts`: provisioning via CLI/RPC/direct profile/external-runtime config writes; model-reset restoration; selected/broad Doctor | Authenticated ingress may already be in flight, with callbacks/child CLIs outliving the request. Direct restoration uses fs.writeFileSync/unlink as well. |
| Template lifecycle/recovery | `server/lib/templates.ts`, template coordination/recovery and gateway transports | Resource/admission/recovery guards are not a global shared-config lock observed by every direct writer. Pending recovery can own deferred work. |
| Per-agent model settings | `server/lib/agent-model.ts`: primary/backup/upsert/restore writers | Uses the same unlocked whole-config writer; restoration can occur after a failed model transition. |
| Execution-time materialization/healing | `server/lib/agent-execution.ts`: registration, model/skill-root and execution configuration writes | Chat/workflow/internal execution can write without a newly arriving user config request. |
| Skill assignments | `server/lib/skills.ts:setAgentSkills` | Uses the same direct config writer; not serialized by the source transfer helper. |
| Transfer and deletion | `server/lib/openclaw-agent-transfer.ts`; `server/lib/workspace.ts:deleteAgent` | Existing transfer upserts; deletion mutates the roster; neither gives this operation an exclusive absent-ID transaction. |
| Gateway/SDK/CLI | `server/lib/gateway-rpc.ts` config/lifecycle calls; pinned SDK config IO | SDK supports its own config queue/filesystem lock and gateway baseHash checks, but direct Dashboard fs writes do not acquire that lock. Holding it does not fence nonparticipating writers. |
| Other deployment actors | Private plugins, operator/worker exec, volume-attached processes, custom automation | Not exhaustively known from public source; cannot claim they are absent without the owning execution envelope. |

SDK anchors: `src/config/write-lock.ts`, `src/config/io.factory.ts` acquire
`withConfigWriteLock`; this is distinct from gateway lifecycle/SQLite leases.
Neither those leases nor per-agent execution queues serialize every Dashboard
config writer. Parent-side queue exclusivity is not whole-volume exclusivity.

This list was obtained by inspecting managed writer call sites, direct config
writes/restoration, CLI/RPC invocations, startup and execution paths. Literal
search is not a proof against arbitrary/dynamic/custom filesystem writes. A claim
of **ALL actual deployed writers excluded** belongs to an executable ownership
proof, not this source-only packet. No such proof was gathered here.

## Minimum candidate-only path without changing immutable RC102

The clearest source-compatible candidate is an **offline one-shot materialization
phase**, rather than keeping the full Dashboard HTTP app/gateway running:

1. The owning worker establishes physical/lifecycle exclusive custody of the
   fresh candidate HOME/config/workspace mounts: Dashboard/gateway/CLI/sidecars,
   pending tasks and other attached writers stopped/excluded; automatic restart
   and ingress stay fenced. Originals are not mounted writable or modified.
2. Use the exact RC102 image's **existing compiled**
   `dist/server/lib/openclaw-agent-transfer.js` from a fixed Node worker entry,
   without importing `server/index`, running the image entrypoint, broad Doctor,
   gateway or scheduler. Select the imported workspace through its manager/context.
   This avoids the raw-SDK TypeScript loader path; it is not a Linux/module-import
   qualification claim. Verify the actual packaged module/dependencies and all
   import-time side effects on synthetic state before proposing execution.
3. While the same custody remains held, privately read/validate the complete
   fresh target config and exact identity/path; require the ID absent everywhere
   in the canonical roster, valid source documents and declared reconnection
   choices. Invalid/unreadable/ambiguous config is refusal, never empty defaults.
   Reject all collisions; do not rename or overwrite. Execute the helper only
   after this check with no custody release between check and call.
4. Verify exact config/data effects, unchanged unrelated policy/gateway/credentials,
   intended ID/paths, fresh files and durable operation receipt. Resolve model/
   skill/tool policy and fresh credential requirements explicitly; the helper
   does not recover them. Retain/reconcile partial state on failure without broad
   repair or blind retry. Config normalization is an additional effect to qualify.
5. Release this offline phase only after worker-owned reconciliation/cleanup.
   Start normal services separately, validate registration adoption, policy and
   state, and perform only independently authorized acceptance actions.

This is a **minimal path to qualify**, not an executable supported runbook or
permission to stop/mount/start any candidate. Existing helper invocation must not
be inferred as supported by a generic exec capability. The worker still needs a
reviewed lifecycle/volume custody primitive, exact compiled artifact, private
state/recovery receipts and synthetic failure/preservation tests. No new image
is inherently required if these existing-image properties can be demonstrated;
none is claimed demonstrated in this source-only answer.

If that custody cannot be established, the required runtime capability is a
scoped create-only registration transaction with expected source/ID/config state,
participating writer serialization/fencing, durable unknown-outcome reconciliation
and postconditions covering configuration plus runtime adoption. A precheck plus
current upsert does not supply it. Adding only an endpoint or only an external
lock would not repair nonparticipating writers. No such capability is implemented
or speculatively added here. The umbrella must leave reconstruction blocked or
owner-reconnect-required until one of these paths is independently qualified.

Validation for this document: exact public/SDK source inspection only. No new
customer, private profile, runtime or synthetic execution was run for this audit;
prior source tests remain at their recorded bounds. One umbrella PR remains the
review boundary, with PR474 and the stopped in-place path untouched.
