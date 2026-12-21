# Cognee managed-install repair — December 19, 2026

Historical execution snapshot, superseded by the [December 20 publication record](../COGNEE_RELEASE_2026-12-20.md) and [December 21 RC103 qualification](../RC103_QUALIFICATION_2026-12-21.md).
No 1.9.12 stable/default or RC103 publication is established by this document.

## Correct root cause and implementation

Read-only native inventory on the owner-designated Paid target confirmed that the
shadowed global source is under
`$OPENCLAW_STATE_DIR/npm/projects/<project>/node_modules/@cognee/cognee-openclaw`.
The project's declared and installed Cognee version is **2026.9.2**. Its install
record is not in `openclaw.json`; OpenClaw recovers managed npm installations via
its installed-plugin index. The initial repair checked conventional `extensions/`
only, so it did not cover this real layout.

The corrected startup logic recognizes declared managed npm roots, both the legacy
flat npm root and per-project roots, as well as conventional global extensions and
explicit installs/paths. It verifies the package/plugin metadata, skips retained
uninstalled packages (even when their retention marker is malformed), and removes
only ClawMax's generated fallback path. Files, package versions, host input, explicit
allow/deny choices, memory slot, credentials and workspace/history data are preserved.
Fresh installs continue to discover the pinned bundle inactive by default.

- Maintenance implementation: `642e566905f535c7243f24b936815dea1a394942`,
  [PR #463](https://github.com/Maximilien-ai/clawmax/pull/463), `release/1.9.12`.
- RC103 implementation: `eeba95c9`,
  [PR #462](https://github.com/Maximilien-ai/clawmax/pull/462), `fix/cognee-discovery-rc103`.
- Native reproduction and functional verification use the published 1.9.11 runtime
  and published RC102 combined digest
  `sha256:3757d39d9939040cfd0d372645bd9af04296a9474d1b76eeed34a37d2e2f4136`.
  Only public runtime/plugin components are inspected; no private plugin source is copied.

## Verification and acceptance boundaries

The managed-npm fixture reproduces the exact warning before migration. After the
repair, native discovery selects one global Cognee source without duplicate
warnings, repeated startup remains stable, and explicit enablement loads the
selected package. Its actual HTTP ingestion, memory_search, memory_get,
re-registration and denied-backend behavior pass against a local mock. The fixture
hoists dependencies as a real npm project does; this matters for RC102's undici
provenance checks. Policy and entrypoint checks pass, including undeclared leftover
packages and retained/uninstalled package cases. The complete packaged smoke runs
both conventional-extension and managed-project scenarios on each architecture.

The owner explicitly authorized the mock because there is no available live Cognee
backend. Live embedding/graph quality is not claimed. Paid's pre-existing deny
policy was not removed or changed; repairing discovery does not override it.
No instance update, restart or warning-suppression configuration was performed.

Maintenance full integration/validation/coverage passed **370/370** on application
source `7f786ddd`, before the additional managed-project branch. Coverage was
77.91% statements/lines, 68.97% branches and 88.74% functions; these are measured
maintenance-line results, not an 80%-all-metrics claim. The managed-project delta
then passed focused native/functional tests, policy tests, entrypoint tests and
TypeScript. Full CI on the corrected source remains a separate release gate.

RC103's old privacy fixtures are corrected in `fe0c7475`: **92/92** agent-route and
**8/8** chat-turn checks, TypeScript and the unchanged cross-workspace isolation
regression pass. They now establish explicit workspace ownership and retain negative
checks for foreign/unattributed data. Live provider DAG completion remains separate;
the earlier provider-less run correctly persisted an empty-output failure.

Maintenance production audit has zero High/Critical and 14 Moderate remaining;
Dashboard owns Moderate review in the week-of-December-21 triage. RC103's unchanged
full security gate passes after cross-spawn 7.1.2 (`274e662f`). These are scoped
dependency results, not a complete security audit.

## Superseded build and release order

Build source `build-1.9.12-20261219.1` remains pinned to `36026413`. Its image workflow
[50577994540](https://github.com/Maximilien-ai/clawmax/actions/runs/50577994540) was
cancelled when the real managed-project gap was found. Both Build and push steps
were cancelled; manifest publication and registry smoke did not run. Never move
that tag or treat it as the corrected source.

1. Finish corrected-source CI and both-architecture packaged smoke. The replacement
   immutable source is `build-1.9.12-20261219.2`; confirm its exact SHA before dispatch.
2. The image workflow must prove **all 1.9.12 aliases absent** and old release tags
   unchanged before publishing. If any cancelled-build alias exists, stop and
   resolve publication identity; never overwrite it silently.
3. Build with `release_version=1.9.12`, matching workflow/source refs,
   `publish_latest=false`, `promote_only=false`. Record index/platform digests and
   verify actual GCP mirror and pull jobs; a green contract-only mirror is not enough.
4. Only after those gates pass, run the same immutable workflow/source ref with
   `promote_only=true`, `publish_latest=true`, and the exact verified index digest.
   It rechecks both architectures' version/source/Cognee contracts before changing
   latest, then verifies the exact default digest and unchanged rollback tags.
5. Publish stable `v1.9.12` and source assets at the accepted image source; never move
   published RC102 or 1.9.11 tags. CLI/Web own catalog/fleet defaults and customer
   updates. Keep their activation/deployment readbacks separate from public image
   publication and latest promotion. RC103 remains untagged pending its own gates.

Current logs: `/private/tmp/clawmax-1912-complete-cognee-smoke.log`,
`/private/tmp/clawmax-rc103-complete-cognee-smoke.log`,
`/private/tmp/clawmax-1912-managed-entrypoint-tests.log`, and
`/private/tmp/clawmax-1912-full-validation-release.log`.

## Durable validation/build links at the stopping point

- Immutable publication source: `d31185fd812002795a937ac336bda8fc931961f6`,
  `build-1.9.12-20261219.2`.
- [Replacement image workflow](https://github.com/Maximilien-ai/clawmax/actions/runs/50578919702):
  immutable preflight passed, proving the 1.9.12 aliases were absent and rollback
  identities matched. Both image builds are running; latest promotion is skipped.
- [Exact-source maintenance CI](https://github.com/Maximilien-ai/clawmax/actions/runs/50578980825).
- [Corrected RC103 source CI](https://github.com/Maximilien-ai/clawmax/actions/runs/50578985751).
- Exact publication-source local full validation is running; log
  `/private/tmp/clawmax-1912-managed-full-final.log`.
- Complete both-layout Cognee smoke passed on both runtime families; source policy,
  entrypoint tests and TypeScript passed. These local tests are arm64; amd64 and
  newly built-image acceptance are the running image workflow's responsibility.

No more human input is required for the authorized automated validation. The
remaining release/default actions must still wait for actual successful results.
After success, use the immutable `.2` source/workflow ref for digest-pinned default
promotion, verify GCP pull receipts, and then publish the stable tag/assets at that
source. Do not mistake later evidence-only commits on the branch for image source.
