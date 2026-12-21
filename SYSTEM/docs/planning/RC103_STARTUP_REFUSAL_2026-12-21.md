# RC103 actual canary startup refusal — promotion hold

Status: actual MBP14 canary failed before authenticated readiness. Further promotion
is on hold. Existing Git tags and image digests remain immutable. CLI owns the
original update action's failure/rollback observation; Dashboard performed no
customer retry, config/key edit, restart or duplicate action.

Affected observed candidate: combined index
`sha256:8abed6aeaa8dba7e0d52c09fe2589568f505ee3cbb4e5e37f4d39fc92b2c4336`,
private source `4e61ebb2afe817fd21099571d5472bef1328abc4`, public base
`ce277b196985f5e482730053eafbf18ba94be522`. Generic native acceptance passed earlier;
that is not actual-canary acceptance and does not override this failure.

## Confirmed source finding

The static refusal is emitted by OpenClaw 2026.9.7's
`src/cli/gateway-cli/pre-bootstrap.ts`, not a Dashboard warning filter.
The release pins this upstream version in Dockerfile. Reproduction used its
source checkout at `c074824a27c96d3983043f9eeb33823cd1772d8c`; it did not use or copy
customer state and is not represented as an exact-container/profile reproduction.

1. `readGuardedGatewayRunConfig` reads the early selected snapshot with
   `pluginValidation: "core-only"` (pre-bootstrap.ts:185–205).
2. Startup preflight performs plugin-aware validation through
   `readConfigFileSnapshotWithPluginMetadata` (commands/config-preflight-snapshot.ts:130).
3. `readAdmittedConfigSnapshot` forwards that full snapshot to
   `beforeStatePreparation` (same file:306), which calls `recheckGatewayRunBootstrap`.
4. `describeGatewayRunConfigChange` compares the two validity booleans first
   (pre-bootstrap.ts:210–216). A difference immediately becomes
   `config validity changed`, before authored-input change comparison.
5. Recheck emits the selected-config-changed refusal and exits 1 (same file:623–665).

Consequently, the message alone does not prove a concurrent config-file write.
A difference can result from comparing different validation scopes. The boolean
transition can be either direction; the actual MBP14 direction and underlying
validation issues have not been established from the bounded refusal.

Dashboard's entrypoint already authenticates the gateway before starting Dashboard
writers (docker-entrypoint.sh:591–613). The existing entrypoint ordering therefore
does not establish that Dashboard was concurrently rewriting this config.

## Synthetic reproduction and preservation evidence

A disposable global extension named `startup-validity-fixture` declares a schema
requiring its `mode` to be `safe`. Its synthetic config deliberately sets `bad`.
Core-only admission accepts the core config; full plugin validation rejects the
schema. No other config writer or Dashboard process runs.

Two fresh gateway starts each exit 1 with the exact observed refusal:

```text
selected config changed during startup (config validity changed)
```

The second run compared all fixture files before/after: selected config unchanged,
zero changed existing files, zero removed files and zero created files. Separately,
`config validate --json` returned valid=false and the synthetic path
`plugins.entries.startup-validity-fixture.config.mode`, with an enum error; all
fixture files again remained unchanged. No customer config, raw logs or secrets
were requested or forwarded.

Local bounded evidence:
`/private/tmp/clawmax-rc103-validity-preservation-result.json` and
`/private/tmp/clawmax-rc103-validity-plugin-validation-result.json`.
This is a counterexample to treating the message as proof of disk drift, not proof
that MBP14 has this particular plugin/schema problem. Fixture preservation also
is not a blanket preservation guarantee for another profile or another CLI command.

## Source correction identified; actual recovery remains unqualified

Preserve the fail-closed guard. Keep the early core-only selection/trust phase,
but separate authored-input drift detection from later full-validation admission.
Compare equivalent validation scopes/generations for drift; if authored inputs
are unchanged but full validation rejects, refuse with a distinct, bounded
validation classification instead of the generic changed-config/retry message.
A real authored selection/config/environment change must remain a refusal.

Required regression cases: schema-invalid plugin with unchanged authored bytes;
actual authored input mutation during startup; unchanged valid configuration;
and backup/selection/env transitions. Invalid cases must remain stopped without
repair or secret changes. Surface sanitized issue classes, not arbitrary issue
messages/config values, before any operator-directed repair is considered.

That correction is a source-level diagnostic/admission fix proposal, not a shipped
fix for MBP14. Its actual validation failure still needs classification locally
under an approved preservation-safe path; no config dump is needed by Dashboard.
Do not suppress the guard, strip an explicit plugin setting, run doctor --fix,
clear receipts/leases, or infer a safe retry from the literal error text.
The existing CLI-owned failure/rollback path remains the operational boundary;
its outcome and preservation evidence are not inferred here.

No further MBA13/Paid/TE promotion is justified by earlier generic green runs.
Requalification needs the actual failure class corrected and representative
populated/profile startup acceptance, with normal protection and owner gates.

## RC104 forward correction

The demonstrated mismatch is now corrected in PR 467, candidate source
`2038b39848c378095806a4c2afa3aed47a9a4211`. Focused regressions and representative
synthetic persisted Cognee startup/restart fixtures pass; full qualification and
publication are in progress. See [RC104 evidence](RC104_QUALIFICATION_2026-12-21.md).
This does not resolve or identify the actual MBP14 validation issue by inference.
RC103 remains unaccepted and its immutable identities remain unchanged.
