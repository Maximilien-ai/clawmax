# Minimal workspace agent reconstruction contract — proposal for umbrella PR253

Source-only proposal; no new component PR/endpoint, release, customer read or
execution. Pins and underlying behavior are in WORKSPACE_FUNCTIONAL_AGENT_RESTORE_2026-12-22.md:
RC87 ae7667c09b5553e35ab9832a62643f39c3fda469, RC102
953e4b92011156e685be1485f27f12e60a803d2b. Original HOME/SQLite/keys stay excluded.

Machine-readable proposal: `SYSTEM/schemas/workspace-reconnect-proposal.schema.json`.
It is **not** an existing RC87 export manifest, implemented worker interface,
server feature or execution authorization. Filled instances are private operation
records, never public manifest fields, ZIP entries, queue/log/status payloads.
Only the schema and synthetic tests are public. Keep the one umbrella PR boundary.

## Smallest retained settings

One source/destination/artifact binding and one agent record per preserved ID:

- Root policies are fixed `preserve_or_refuse` and `create_only_no_overwrite`.
  No targetId/rename/upsert option exists in this proposal. Source workspace,
  destination and artifact are operation-local opaque references, not raw paths.
- Each runtime/model/selection/preference/skill setting is explicitly `known` or
  `unresolved`; backup also supports explicit `none`. Missing/unknown never means
  default, empty, cleared, inherited or authorized fallback. A known empty skills
  array means an explicit empty assignment; it is different from unknown skills.
- Known model IDs reference an approved model catalog. Known runtime may explicitly
  be `default`, which retains an inheritance CHOICE, not proof that the new
  target's effective default is equivalent. Record/compare effective resolution
  before acceptance; do not silently change models or non-OpenClaw runtimes.
- Tool policy is `unresolved`, `reference_only` or `target_verified`, with opaque
  policy and target-verification references. No allow/deny/sandbox/exec policy
  blob or wildcard grant is embedded. TOOLS.md is retained instruction content,
  not a source of runtime permissions. A reference-only policy cannot authorize
  materialization or prove target equivalence.
- Credential requirements describe only purpose (`model_provider`, `runtime_login`
  or `tool_integration`) and an opaque requirement reference. They remain
  `owner_reconnect` until a separately authorized fresh-target verification is
  bound. No old values, OAuth refresh tokens, auth profiles, broker grants,
  source-secret paths, header/token fields or encryption material are included.

`ref_<32 hex>` is a **non-redeemable local slot ID**, not a secret encoded as a
reference, a credential retrieval capability or a public hash of private content.
The reviewed private operation registry binds each slot to its actual authority,
source inventory, target, catalog/policy decision or verification receipt. A
manifest asserting `target_verified` is not that verification. Empty requirement
lists also need evidence of completeness; they do not mean no credentials needed.

The strict schema rejects unknown properties, URLs in model IDs and out-of-domain
states. It cannot prove a syntactically valid identifier contains no secret, is
an approved model/skill, or was acquired with consent. Classification, catalog
membership, private storage/egress, authority and completeness remain mandatory
consumer checks. Never claim JSON Schema supplies DLP or execution permission.

## What existing immutable RC102 APIs can and cannot reconstruct

All paths are Dashboard-authenticated. These mappings describe source semantics,
not newly qualified end-to-end calls or permission to operate an instance.

| Retained setting | Existing surface | Conditions / missing guarantee |
| --- | --- | --- |
| Agent documents/identity | Workspace import; `GET /api/agents` | Directory visibility only. Import does not create runtime records. |
| Fresh registration and Markdown materialization | `POST /api/agents/:id/export-openclaw` | Existing helper UPserts global config and can replace same-ID records. It cannot satisfy create-only/no-overwrite by itself; a prior GET is not atomic admission. Block until a reviewed guarded primitive or independently qualified exclusive-writer path provides that guarantee. |
| Runtime pin | `PATCH /api/agents/:id/runtime` body `{runtime}` | Updates identity; fresh CLI installation/login, enablement and deployment policy must allow it. Cloud config restricts non-OpenClaw runtime choices; reject incompatible plans rather than change runtime. |
| Primary/backup model, selection, preference | `PATCH /api/agents/:id/model` body `{model,backupModel,modelSelection,modelPreference}` | Validate approved catalog, preserve explicit choices, and verify effective result. Source permits auto/manual and quality/balanced/cost. Model mutation can reset session state; primary and backup writes are not an atomic restore transaction. Omitted/unknown backup must not silently clear it. |
| Skill assignments | `GET/PUT /api/skills/agent/:agentId`, body `{skills:[...]}` | Known assignments only, artifacts and compatibility present; invalid new assignments reject. This is not installation of global skills or restoration of their credentials/consent. Compare effective target configuration. |
| Workspace defaults/runtime enablement | `GET/PUT /api/integrations/config`, `/status`, `/runtimes` | Existing setup surface, subject to cloud/on-prem restrictions; do not treat copied defaults or a successful write as provider execution verification. |
| Arbitrary tool/sandbox/exec/plugin policy | No narrow generic per-agent policy-reconnect route established in the source audit | Requires owner-approved fresh policy or a new scoped, validated endpoint/adapter contract in the umbrella implementation. Do not route through general config patch/Doctor as an unreviewed fallback. |
| Provider/runtime/tool secrets and identity | Existing fresh-target login/integration/secret-broker setup appropriate to that service | Owner reconnection or separately approved secret authority; no universal credential import endpoint is claimed. Preserve unresolved status until that setup is verified. |
| Native sessions/auth DB and old keys | None in this workspace contract | Intentionally excluded; fresh sessions. No old HOME/SQLite restoration or session continuity claim. |

No complete tool policy or config-only model/skill inventory is present in the
old workspace ZIP. Model labels may be in IDENTITY.md; skills are read from old
runtime config by the separate agent-transfer helper. Reusing that helper on the
clean target returns fresh/missing assignments, not source values. The umbrella
must define an authorized bounded projection of known non-secret settings or
collect explicit owner choices. This proposal requests no actual source read.
Unknowns stay unresolved; do not infer intent from defaults or document prose.

## Required no-overwrite materialization boundary

A new guarded API/adapter, if implemented, must bind the exact preserved agent ID,
imported workspace identity/path, operation and expected absent runtime record;
check absence and create under one real serialization/CAS boundary; reject any
same-ID record regardless of workspace rather than mutate it. Bind fresh target
agentDir and admitted policy references locally, with no arbitrary path/config
payload from the manifest. Do not overwrite existing config or generate a new ID.
Return a durable operation/result reference and fixed outcomes; reconcile unknown
publication instead of replaying. Config and runtime adoption need separate
postconditions. No such atomic REST guarantee is claimed for immutable RC102.

If the umbrella retains only existing immutable routes, it must explicitly narrow
the supported subset and prove equivalent writer exclusion, expected absence,
postconditions and failure behavior. Until then, registration is BLOCKED, even
when copied files appear as agents. Do not introduce a separate component PR or
assume a new Dashboard release just to claim this proposal is implemented.

## Mandatory consumer semantics and qualification

Schema-valid is not executable. Before apply, require unique agent IDs (separate
semantic check), distinct correctly bound source/target identities, complete
source inventory, an immutable artifact binding, a fresh persistent target and
all required settings resolved. Verify policy/catalog/reference authority and
appropriate owner permissions. A known `default` choice must resolve as approved;
unsupported/absent models, tools, skill artifacts, runtime or credential setup
produce a bounded reconnect-required/refused outcome, not a substitute.

Retain a private per-agent operation ledger. Compare existing target state before
any mutation and report conflicts without overwrite/rename. Record intent before
each permitted step, then independently verify fresh registration/adoption,
exact model/runtime, skill assignments, policy and credential requirements.
Partial or ambiguous results remain held, with no blind replay or broad Doctor.
Activation/scheduling and any real chat/provider/tool invocation are distinct
reviewed acceptance steps, after safe registration and fresh setup. Do not execute
arbitrary imported workflows as a verification shortcut.

Pure synthetic schema checks pass: two structural positive cases (unresolved and
explicit known-empty/none), thirteen negative cases (secret/path/unknown fields,
missing known value, unresolved-with-value, rename/upsert, duplicate ID, unverified
credential claim, embedded permission grant and URL-like model values/skill traversal). The test
adds the required unique-ID semantic predicate; JSON Schema alone does not enforce
uniqueness by one object property. Tests read only this schema, not customer data
or SDK/runtime APIs. No functional reconstruction/integration is claimed.

Remaining umbrella work: implement/refuse the bounded settings projection,
no-overwrite materialization, policy/credential reconnection, private reference
registry and transactional failure/reconciliation boundary; qualify them together
with archive/install/import and actual authorized acceptance before calling the
workflow complete. This proposal preserves original instances and all earlier
workspace ZIP/privacy/mode/cleanup limitations.
