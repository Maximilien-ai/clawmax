# RC105 entrypoint transforms versus standalone config validation

## Admitted observation and scope

The owner-approved CLI relay reports: MBP14 RC105 read-only session attempt 1,
strict config validator exit 0 / valid=true, zero reported issues, owned cleanup
PASS; current-profile diagnosis with a private derived-cache redirect. RC102
serving health PASS. Full image entrypoint/gateway was not executed, and no profile
repair, runtime retry or promotion occurred in that session. Dashboard accepts
that bounded report as attributed evidence; it did not inspect private inputs or
independently probe health. No raw text, paths, identifiers or logs were requested.

The reviewed runner uses a current read-only profile view with private cache
staging; global input-graph consistency is not established. It is not necessarily
a single frozen copy. This separately granted current-view check must not be
relabeled as satisfying the earlier preserved-copy/no-live-mount contract.

This is positive evidence for that current validation context. It is not a
historical reproduction, proof of the failed input graph, transformed-boot
validation or startup acceptance. No actual cause is identified for either of
the original two issues. Remaining diagnostic permissions/deadlines belong to CLI;
this source finding grants no action and consumes no native diagnostic slot.

## Immutable source/image binding

Public source `86f0cb2c8278ab0604cdfd287d9525a908817348`, public index
`sha256:1410f4c1c71f7a1e21f315e8275bef02a704c59f2700f4f35cf3da0ce0ab2cc8`;
combined source `d6740e5034eaa1b4bd1f8bd38799997fe07b727e`, combined index
`sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e`.
This comparison covers the immutable public entrypoint and pinned OpenClaw
2026.9.7 source `c074824a27c96d3983043f9eeb33823cd1772d8c`; it does not infer
private-wrapper, owner-environment or failure-time equivalence. No release bytes
or source tags were changed.

## Supported differences

Source anchors use `SYSTEM/dashboard/docker-entrypoint.sh` at public source86f0cb2c
and the SDK paths at c074824. Inspected SDK paths are unchanged from that pin.

| Boundary | Public entrypoint | Standalone config validate |
| --- | --- | --- |
| Selected file | `sync_gateway_config` lines22–28 always writes the HOME-based working file. | SDK `src/config/paths.ts` honors explicit config path, state/profile and home resolution. These must be proven equivalent; the sync target is not automatically the validator/gateway target. |
| Host overlay | Lines52–76 can merge host gateway fields and replace the **entire plugins subtree** from host.plugins. | `src/cli/config-cli.ts:246` reads the selected snapshot; it does not invoke this host overlay. |
| Path canonicalization | Lines120–151 use HOME tilde expansion, realpath, then lexical fallback for comparing paths with the bundled fallback and checking explicit plugin identity. | SDK discovery has its own resolved path, realpath identity, policy and candidate admission. Same strings do not establish the same namespace or candidates. |
| Serialized plugin paths | Lines146–159 remove bundle-equivalent paths or append the fallback; retained paths keep their authored strings. | Direct validation reads the supplied strings. It does not canonicalize the entrypoint's persisted path list on its behalf. |
| Global authority | Lines125–153 inspect extension manifests, declared managed npm roots/retained markers, install receipts or explicit paths. Any authoritative selection suppresses the generated fallback. | SDK metadata applies additional package/candidate/schema/admission rules. The entrypoint's identity/existence heuristic is not proof the selected installation is acceptable to the SDK. |
| Enablement | Lines160–174 apply unset Cognee defaults, retaining explicit booleans and allow/slot selections. | Reads the resulting supplied config under its own validation context; it does not perform this generation step. |
| Allow/deny policy | Lines177–199 trim strings, remove legacy allow sentinels, and delete an empty allowlist. | Validates the provided policy. It does not first apply this shell-entrypoint normalization. |
| Other config changes | Agent roster/ownership and obsolete command fields are normalized before the file is written at lines202–203. | SDK may derive compatibility/default values in memory, but that is not proof of the same serialized post-sync graph or discovery scope. |
| Metadata/time | Boot uses its then-current selected files, namespace and plugin/state facts. | The admitted result uses a current read-only view with private derived-cache redirection. Neither its time nor its metadata view is automatically the failed boot's view. |

Canonicalization is comparison-only here: the entrypoint does **not** rewrite all
retained plugin paths into canonical strings. Realpath availability, link targets,
CWD, HOME and SDK home/state overrides can affect comparisons. No actual owner
path/alias difference has been observed or inferred.

The global Cognee heuristic can suppress fallback based on manifest identity or
an install receipt without proving every SDK acceptance condition. That is a
supported seam to test, not a finding that the owner's Cognee installation is bad
or that fallback should silently override an explicit owner choice.

## A concrete policy seam worth a synthetic counterexample

The strict entrypoint removes legacy allow sentinels and deletes an empty allowlist.
Pinned SDK `src/plugins/config-activation-shared.ts` disables unlisted plugins
when the allowlist is nonempty; an eligible non-bundled/global plugin can otherwise
be enabled by default. `src/config/validation-plugin-config.ts` validates an enabled
plugin (or an entry with config) and emits an entry-root issue when a non-bundle
record lacks a config schema. Such an issue falls in the startup policy/discovery
family, rather than the plugin-config-value schema family.

Therefore allow normalization can change which schema checks are required even
without a concurrent config mutation. A synthetic fixture with one, then two
non-memory global records can test this boundary. This is an **unexecuted source
repro proposal**; it does not show that the owner has sentinels, schema-less plugins,
or either cause. Two original issues still do not establish two actual plugins.

## Full entrypoint is not a read-only validator wrapper

The public `main` sequence at lines590–624 creates directories, checks/conditionally
sets gateway.mode, synchronizes the working config, conditionally invokes legacy
state maintenance, checks persisted schemas and ensures gateway auth, before
starting the gateway. `migrate_openclaw_2_state` can call doctor --fix when its
legacy-artifact condition holds. These branches were **not** executed by the
admitted standalone session; no claim is made that they ran in the failed attempt.

Passing `openclaw config validate --json` as the image CMD under the normal
entrypoint would not bypass those steps. Disabling automatic gateway startup alone
also does not make the other steps read-only. The test-mode branch skips `main`;
it is not a supported full-entrypoint dry run. This source finding does not authorize running the full entrypoint or allowing
sync writes to owner/preserved inputs. A separately owner-granted, source-reviewed
in-memory projection with writes intercepted and derived output confined to owned
scratch is a different diagnostic scope: IMAGE_SYNC_ONLY, not full entrypoint
execution, historical equivalence or startup acceptance.

JSON parsing is another difference: sync uses JSON.parse, while the SDK supports
JSON5. With the normal bundled-path branch, a working-file parse exception would
abort before the gateway's full-validation refusal. It is not, by itself, an
explanation of the reported FULL policy/discovery refusal.

## Bounded synthetic repro proposal — not executed or authorized here

Use only invented fixture inputs and the exact pinned source. No owner copy,
native Mac session, image entrypoint, gateway, provider or network is part of this
proposal. Ordinary source-test execution/integration must be reviewed separately.

1. Define a synthetic working config W, host config H, fixed environment and an
   explicit fixture filesystem. Evaluate the existing inline sync source only in
   a disposable fixture harness; never rewrite an owner input. Record synthetic
   before/after plugin selection privately in that developer test.
2. Compare SDK full/strict validation of W and sync(H,W), holding supplied manifest
   metadata, namespace and environment fixed. Require the precondition W is valid;
   count/label any post-transform issues with the approved fixed taxonomy. If W
   is already invalid, that fixture does not demonstrate a sync-induced regression.
3. Isolate one dimension per case: host plugins replacement; sentinel-only allow
   normalization; complete versus incomplete global/managed selection evidence;
   bundle-equivalent alias versus non-equivalent/broken alias; and sync-target
   versus SDK-selected-file mismatch. Preserve explicit opt-ins/outs in every case.
4. Add a control with valid matching selections, metadata and targets, and an
   idempotence check on the synthetic transform. Compare fixed versus privately
   redirected cache facts as a separate dimension, not mixed with config edits.
5. A reproduced source seam supplies a candidate regression only. It cannot identify
   the historical MBP14 issues without approved input/time/provenance evidence.

Current source supports a simple distinction: validation accepted the current
supplied graph; boot validates a potentially transformed graph under boot facts.
The current read-only view might already contain earlier transforms, so it must not simply
be labeled pre-sync. The failed-attempt graph is not recovered by applying sync
again or by relabeling a post-rollback copy. No private inputs are requested here.

The [preserved-copy contract](RC105_PRESERVED_COPY_VALIDATION_CONTRACT_2026-12-22.md),
[actual failure finding](RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md) and
[fixed taxonomy](RC105_PLUGIN_ISSUE_TAXONOMY_2026-12-22.md) remain in force.
Actual rule diagnosis, RC105 retry/promotion and another release remain held.


## Projection completeness boundary

The source helper catches read/parse exceptions in tryReadJson and uses lexical
fallback after realpath failures. An instrumented projection must not let an
adapter's read-budget exhaustion, denied access or incomplete enumeration become
a benign missing-host/plugin/path fact through those catches. The caller must
retain incompleteness independently of immutable code exception handling and refuse
a derived result when the allowed input closure was not established. This is a
source-level constraint, not approval of a particular caller or action. A new
source-reviewed session slot still requires its own existing owner-grant bounds.

## Synthetic source follow-through

The later [bounded projection outcomes and source correction](RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md#later-bounded-projection-outcomes-and-forward-source-correction)
supersede the earlier proposal's unexecuted status. Real SDK pre/post tests now
show an ID-only manifest can incorrectly remove the bundled fallback. The focused
fix and18-case proof are in PR473. Matching the two fixed issue categories on an
already-invalid synthetic graph does not establish the actual valid-to-invalid
mechanism. The three owner-authorized diagnostics are exhausted; no new profile
execution, retry or release is implied by this source work.
