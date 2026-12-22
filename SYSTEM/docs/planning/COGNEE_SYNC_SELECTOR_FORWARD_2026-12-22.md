# Forward Cognee sync selector correction — 2026-12-22

Source-only correction and synthetic proof for independent review. No candidate
version assigned, publication, gateway execution, owner-profile run, retry or
canary acceptance. Published RC103/104/105 tags and image bytes remain unchanged.
Cognee remains disabled by default; preserve explicit opt-ins and opt-outs.

## Boundary and admitted result

CLI/Web relayed the owner-authorized three-attempt session as exhausted:
current-profile strict validation passed; image-sync-only projections failed with
two issues, fixed categories EXPLICIT_MEMORY_SELECTION_UNRESOLVED and
UNCLASSIFIED at ENTRY. Cleanup passed; CLI reported RC102 health passed. These
are attributed, bounded current-profile observations, not Dashboard deployment
verification or historical reproduction. No private inputs were requested/read.
The two actual detailed causes remain unconfirmed. No further profile run or
release is authorized by this source work.

## Public source defect and focused change

Immutable RC105 public source `86f0cb2c8278ab0604cdfd287d9525a908817348`
recognizes a replacement manifest by `id` alone. It can remove its generated
bundled path for a manifest which the pinned SDK rejects because `configSchema`
is absent. A truthy legacy install receipt also removes that path without an
installed target.

The correction requires the matching ID and a non-null, non-array object
`configSchema` for global, managed, explicit-path and receipt-target replacements.
Receipt resolution prefers nonblank `installPath`, otherwise `sourcePath`; a
missing preferred target cannot be rescued by the secondary source. Preserve
receipt contents, operator paths, manifests, owner enablement and settings.
Only generated bundle-path selection changes. Unit tests cover absent/null/array/
string schemas and empty/stale/preferred/source-only receipts.

This is a necessary manifest-contract check, **not full discovery eligibility**.
It does not duplicate SDK safety, runtime-entry, category, backup-resource or
schema validation. Full SDK validation remains required and fails closed. A
malformed owner installation is neither deleted nor repaired, and its genuine
validation error remains visible.

## Real SDK strict pre/post proof

Developer-only test `SYSTEM/test-cognee-sync-strict.mjs`: 18 sequential synthetic
cases, each running actual `openclaw config validate --json` before and after the
exact extracted sync block. Uses the compiled OpenClaw 2026.9.7 developer SDK
at source `c074824a27c96d3983043f9eeb33823cd1772d8c`; referenced manifest/config
validation emitters are unchanged. This is compiled developer-runtime evidence,
not a claim of immutable image qualification. Fixture code only registers an
empty synthetic plugin; no private plugin implementation is included.

| Synthetic case | Immutable RC105 pre → post | Corrected pre → post |
| --- | --- | --- |
| Valid global, managed or explicit path; true/false | valid → valid | valid → valid |
| ID-only global/managed/explicit, real public package name, explicit memory selection | invalid/1 → invalid/2 | invalid/1 → invalid/1 |
| ID-only global, renamed synthetic package, memory selected | valid → invalid/1 | valid → valid |
| ID-only copies, explicit false | invalid/1 → invalid/1 | invalid/1 → invalid/1 |
| Legacy `plugins.installs` config receipt, both booleans and manifest shapes | invalid/1 → invalid/1 | invalid/1 → invalid/1 |
| Fresh bundle, unset entry/allow/slot | valid → valid, disabled | valid → valid, disabled |

For the public package-name fixture the two post-sync synthetic issues are the
manifest `configSchema` rejection at ENTRY and unresolved memory selection. The
already-reviewed pure classifier maps them to the same two fixed categories as
the admitted report. **That fixture is already invalid before sync**, so it does
not establish the actual valid-to-invalid mechanism or attribute either owner
issue to Cognee. The renamed synthetic fixture establishes a narrower real
valid-to-invalid selector regression with only the memory issue.

The pinned SDK rejects legacy `plugins.installs` as an unrecognized config key.
Receipt cases deliberately preserve that error; they are selector regression
coverage, not a supported receipt-migration or healthy-profile claim.

Both historical-characterization and corrected modes pass 18/18. The forward
regression against immutable RC105 fails as expected. The same tests preserve
explicit choices, installed manifest bytes, receipt contents, gateway/agent
settings and synthetic workspace/encryption-key sentinel bytes. No full gateway,
network backend, doctor, package deletion or owner state is involved. Child env
is constructed without inherited credentials; HOME/state/cache/tmp/workspace
are owned fixtures. Validator children have TERM at 60s, KILL at 65s, bounded
output and owned process-group cleanup. This is not an OS network sandbox claim.
Initial fixture assertions incorrectly assumed legacy receipts were supported;
failed logs were retained and expectations corrected to actual strict output.

Reproduce with task-owned SDK/source paths (no owner profile):

```sh
CLAWMAX_TEST_OPENCLAW_ROOT=/path/to/compiled-pinned-sdk \
CLAWMAX_TEST_RC105_ENTRYPOINT=/path/to/source/SYSTEM/dashboard/docker-entrypoint.sh \
node --test SYSTEM/test-cognee-sync-strict.mjs
```

For historical characterization only, set `CLAWMAX_TEST_SYNC_EXPECT=historical`
and point at the immutable RC105 entrypoint; its SHA-256 is checked against
`a41c9a4ba00a065bdcc934a0aed7ec720a7738fd47b5ae8fb480069de4afbcd8`.
Run the default expectations against that old source to observe the regression.

## Remaining qualification

Focused policy/default-off tests passed (40 layout/choice cases plus receipt and
manifest regressions); syntax and whitespace checks passed. After source15273e51 was committed and
pushed, TypeScript (`tsc --noEmit`) and the broader `docker-entrypoint.test.sh`
contracts passed (exit0). The branch worktree uses the unchanged lockfile and the
existing task-owned RC105 npm-ci dependency tree via an ignored symlink.
PR: https://github.com/Maximilien-ai/clawmax/pull/473. No CI checks/runs were
reported for the branch when queried; local proof is not a CI success claim.
Independent source review, complete integration/validation/coverage, final pinned
runtime CI, both published-image native startup/authentication gates, security
assessment and normal immutable publication remain separate future gates.
No new dependency or security audit claim is made here. No live backend tested.

## Independent source review

Web independently approved frozen final67d9102ef6965ae1f06076b38aa23eceff21931f
(production15273e51 unchanged; final delta docs only). Its clean git-archive review
passed policy tests and18/18 real compiled-SDK strict pre/post cases on Node24.19.
Immutable105 failed the forward fallback regression as expected; the separate
historical renamed-package test confirmed valid/0 → invalid/1 memory issue,
versus corrected valid/0 → valid/0. Genuine global/managed/explicit manifest
errors and invalid receipt refusal remained. No blocker found within this narrow
necessary-check correction. This is source approval only: no proof of the actual
owner valid → invalid/2 cause, full eligibility, release/image qualification or
installed acceptance. No private input read, new tag/image/runtime action or new
profile diagnostic was approved. The max3 session remains exhausted.
