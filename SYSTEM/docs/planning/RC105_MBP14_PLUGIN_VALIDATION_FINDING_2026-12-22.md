# RC105 MBP14 plugin validation refusal — diagnosis blocked on bounded facts

CLI/Web report that the RC105 MBP14 canary exited during startup. Full validation
reported two issues in `PLUGIN_POLICY_OR_DISCOVERY` and refused gateway state
preparation. CLI reports no manual repair/retry and recovery to the previous RC102
target in progress. Dashboard has not inspected the profile or independently
verified recovery or queried the managed action. Web subsequently binds its
owner-approved redacted report to combined index
`sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e`,
private source d6740e50 and public source86f0cb2c. The attempt ID remains unavailable
to Dashboard. Web reports terminal failure, a negative managed canary and the exact
RC105 approval quarantined; these are attributed Web observations, not a
Dashboard deployment or independent fleet-health verification.

RC105 remains published with its immutable automated qualification evidence, but
this actual canary is **not accepted**. Hold further promotion and another release
until the two issues are identified and any required correction is qualified.
No tag/image rewrite, owner-state mutation or observer is authorized by this note.

## What the immutable source proves

Public source `86f0cb2c8278ab0604cdfd287d9525a908817348`,
`SYSTEM/patch-openclaw-startup-validation.mjs:61`–`82`, emits only bounded scope,
issue count and classes. `FULL` means the final core-only snapshot was valid but
plugin-aware full validation was invalid at that boundary. The reported refusal
is separate from the genuine authored/environment/config-selection drift refusal.
It is not proof of configuration mutation or of a repaired customer profile.

`PLUGIN_POLICY_OR_DISCOVERY` is assigned from an issue path beginning `plugins.`
after the preceding secret/source/plugin-config-schema classification rules.
It is deliberately broad: it is not a plugin ID, a unique diagnostic subcode, or
a determination of which package/configuration caused the problem. Two issues
can refer to one plugin through multiple authored references; they do not establish
two missing/broken plugins. No Cognee-specific attribution follows from this class.

Pinned upstream `c074824a27c96d3983043f9eeb33823cd1772d8c` paths:

- `src/config/validation-plugin-registry.ts:100`–`129` can elevate error-level
  discovery diagnostics to issues when explicit entries/allow/deny/slot references
  apply, or when no plugin ID is associated. Preserved/deferred diagnostics may
  instead be warnings. The actual diagnostic is needed to distinguish these.
- `src/config/validation-plugin-config.ts` checks policy references, unavailable
  or blocked plugin candidates, allowlists and slots. Multiple reference failures
  can therefore produce the same aggregate family/count.

These are possible source branches, not diagnoses of MBP14. Disabling entries,
removing allow/slot references, toggling Cognee or repairing SDK links to make
validation green would change evidence and is not justified by the aggregate.

## Safe next evidence and precise limitation

Dashboard requested only **already available** static issue subcodes, if any,
and the immutable attempt/image identity from CLI/Web. No raw issue messages,
paths, plugin names, config, logs, credentials or new observer run was requested.
The current RC105 startup aggregate does not itself contain the two diagnostic
causes. If no approved existing subcodes exist, that is an evidence limitation;
Dashboard cannot truthfully identify the two issues from this report alone.

The [source-level preserved-copy contract](RC105_PRESERVED_COPY_VALIDATION_CONTRACT_2026-12-22.md)
identifies the supported `openclaw config validate --json` entrypoint and its
plugin-aware artifact-preserving read scope. It does not qualify an unrestricted
profile invocation: a separately authorized/confined complete copy, no network
or live writable paths, bounded execution/output and confirmed cleanup are caller
obligations. Raw JSON can contain private diagnostics and must remain local.
If that envelope/copy completeness cannot be established, the supported outcome
is preflight incomplete/unavailable and a hold, not a fake credential action,
synthetic green result or blind retry. Cache-only prefetch is a separate grant.

## Required before another release or canary

1. Bind the failed attempt to the exact candidate image and report only any
   already authorized, bounded issue categories. Do not declare RC102 healthy
   until CLI independently observes its recovery acceptance.
2. Identify each actual source rule from approved private evidence. Decide whether
   the cause is packaging/discovery, unsupported profile input, policy or another
   validation condition; preserve explicit owner choices and all original state.
3. If a source correction is necessary, add a representative synthetic failing
   regression without copying owner inputs, retain invalid-config refusal and
   real drift protection, then run the required qualification before a new release.

No runtime action was executed by Dashboard in producing this source finding.

Web has no additional approved static profile subcodes. CLI has been asked only
for already available fixed source subcodes, or an explicit unavailable result.
No new run, profile read, config/log export or credential acquisition is authorized
by that request. Actual rule diagnosis remains blocked until those facts exist or
a separate bounded diagnostic grant is obtained.

## Source-only taxonomy prepared; actual issue data unavailable

CLI now confirms that the captured receipt contains no individual issue subcodes.
The [fixed taxonomy and pure classifier](RC105_PLUGIN_ISSUE_TAXONOMY_2026-12-22.md)
are prepared for independent review at source3ae8ec41, with eleven synthetic tests
passing. The module classifies already permitted plugin-validation issue data;
it is not an image-manifest reader, profile observer or execution envelope.
An aggregate family/count without issue rows returns INCOMPLETE, not invented
subcodes. No actual owner issue was classified. A post-rollback copy cannot be
called the failed-attempt snapshot; CLI's source-only input-graph availability,
time relation and completeness plan remains required before any new capture.
All retry, promotion and new-release holds remain unchanged.


## Owner-approved current read-only result

A later owner-approved CLI relay reports current-profile strict config validation
exit0 / valid=true with zero reported issues, private derived-cache redirection and
owned cleanup PASS; RC102 serving health PASS. Full image entrypoint/gateway was
not executed and no profile repair, runtime retry or promotion occurred in that
session. Dashboard did not independently probe health or inspect private inputs.
This narrows the current supplied validation context, not the original two rules.
The [entrypoint-versus-validator source comparison](RC105_ENTRYPOINT_VS_VALIDATOR_2026-12-22.md)
records supported transform/selection differences and an unexecuted synthetic-only
repro proposal. The admitted current read-only view has no established global consistency or
failed-attempt snapshot equivalence; holds remain.

## Later bounded projection outcomes and forward source correction

CLI/Web subsequently relayed attempts2/3 under the separate owner grant: image-
sync-only current-profile projection failed with two issues, fixed categories
EXPLICIT_MEMORY_SELECTION_UNRESOLVED(1) and UNCLASSIFIED at ENTRY(1); owned cleanup
passed and CLI reported RC102 health passed. The three-attempt grant is exhausted;
no fourth diagnostic, reset, runtime retry or release is implied. These are current
projected-graph facts, not recovery of the original failed-attempt snapshot. No
raw issue detail, plugin identity, configuration or private trace was supplied.

[Forward source PR473](https://github.com/Maximilien-ai/clawmax/pull/473) contains
correction15273e51 and
[synthetic real-SDK evidence](https://github.com/Maximilien-ai/clawmax/blob/67d9102e/SYSTEM/docs/planning/COGNEE_SYNC_SELECTOR_FORWARD_2026-12-22.md).
The selector now requires a matching manifest with object configSchema before
removing its bundled fallback, and requires a legacy receipt's preferred target
instead of accepting a receipt alone. Full SDK refusal, owner choices and data
remain preserved. This is a necessary contract check, not full eligibility proof.

Eighteen synthetic pre/post validation cases pass against corrected source;
historical characterization also passes18/18 and the forward regression fails
against unchanged RC105 as expected. A renamed synthetic manifest gives valid →
invalid/1 under old sync and valid → valid after the fix. The public package-name
fixture yields the reported two categories after old sync but is **already
invalid/1 before sync**; it is not the admitted valid → invalid/2 reproduction
or attribution of the two actual issues to Cognee. Legacy config receipts remain
schema-invalid rather than silently repaired. Policy40, focused receipt/schema
regressions, TypeScript and broader entrypoint contracts passed locally. No CI
checks were reported on this source-only branch at the initial query.

Independent review and all future release/image/profile gates remain separate.
No version is assigned and published RC105 remains immutable, unaccepted and held.
Dashboard performed only synthetic developer validation; no owner profile,
gateway, backend, runtime retry, package deletion or publication action occurred.
