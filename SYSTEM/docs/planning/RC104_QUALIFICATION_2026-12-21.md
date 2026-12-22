# RC104 startup correction — qualification in progress

Updated December 22 after 01:54 UTC (December 21 local). **Publication HOLD:**
RC104 is tagged at the qualified source and its GitHub prerelease remains a draft.
The original public publisher failed ARM startup under emulation after uploading
both architecture images. Subsequent native acceptance passed both architectures;
the parent index, normal successful publisher authority and mirrors remain pending. RC103 remains
rejected after its actual MBP14 startup failure; its existing tags and image bytes
are preserved. CLI reports MBP14 recovered to RC102 and automatic RC103 retries
cleared. Dashboard makes no independent fleet-state claim.

## Source and behavior

Candidate `release/rc104`: `7e8c6222111880cfeed6319493a9b4a3241a9e7a`.
[PR 467](https://github.com/Maximilien-ai/clawmax/pull/467) contains the independently
approved runtime at focused-tested head `ec416d88933dc8938ceca9289ef0cb2eb1b84283`.
[PR 468](https://github.com/Maximilien-ai/clawmax/pull/468) adds exact-image native
Cognee acceptance; [PR 469](https://github.com/Maximilien-ai/clawmax/pull/469) adds
independently approved owned-container cleanup. Only three acceptance-harness files
differ from the initial merged runtime source `2038b398`; product/package files are unchanged.

- Runtime correction: `5d9489da8bcb919db4d86381be0c81c0a066296b`.
- Persisted Cognee upgrade fixtures: `ec416d88933dc8938ceca9289ef0cb2eb1b84283`.
- Upstream OpenClaw remains pinned to 2026.9.7, source
  `c074824a27c96d3983043f9eeb33823cd1772d8c`; the maintained build patch refuses
  unreviewed upstream function drift and is applied by local preparation and Docker.

The guard compares fresh core validation with prepared core validation. It also
checks authored/resolved inputs and config/state-selection signatures before
admitting a full snapshot. Invalid full plugin validation remains stopped with a
bounded static class/count, without arbitrary issue paths, values or retry advice.
Real authored/environment/selection drift remains a refusal. No runtime-state
repair, explicit-choice removal or customer retry is introduced.

This resolves the demonstrated scope inconsistency. The exact MBP14 invalidity
remains unconfirmed; this is not proof that its populated profile will now start.
See [the original failure finding](RC103_STARTUP_REFUSAL_2026-12-21.md).

## Evidence and remaining gates

| Gate | Result |
| --- | --- |
| New regression against original RC103 SDK | Fails with unchanged-config validity-drift refusal, as expected |
| Patched real SDK scenarios | 6 pass: invalid full, authored mutation, environment mutation, selection mutation, unchanged valid, authenticated startup |
| Upstream config snapshot/selection/recovery suites | 127/127 pass across 3 files |
| Dashboard TypeScript; builder/packaging contracts | Pass |
| Actual Cognee explicit/extensions/managed-npm layouts | All 3 pass discovery, mock ingest/recall, backend denial and 2 authenticated gateway boots |
| Persisted fixture preservation | Config, workspace files, synthetic key marker, owner-settings bytes and selected plugin implementation bytes preserved |
| Cognee transport/hardening tests | 8/8 pass |
| Full integration/validation | 589/589 pass on exact final source, including provider-backed chat/history/channel/workflow paths |
| Coverage | Statements/lines 82.46%, branches 81.09%, functions 85.61%; all unchanged 80% gates pass from the same raw data |
| Exact-source CI | [50929519687](https://github.com/Maximilien-ai/clawmax/actions/runs/50929519687), SUCCESS on 7e8c6222; pinned Node24.22.3,448/448, all80% gates |
| Independent source review | Web independently approves runtime ec416d88 and cleanup correction 1f9bed06; no blocking finding remains |
| Native probe ownership contracts | 8 cases pass, including daemon-owned container after client timeout/kill, early failure, INT/TERM and cleanup refusal; unrelated fixture preserved |
| Local candidate version | API and headless-rendered desktop header both show 2.0.0-test-rc104 |
| Public immutable image | [Original publisher 50936621117](https://github.com/Maximilien-ai/clawmax/actions/runs/50936621117) FAILED: ARM packaged Cognee readiness timed out under QEMU; both architecture images uploaded; parent index absent |
| Combined immutable image | Pending the complete public publisher result; normal matching publisher only |
| Published AMD64/ARM64 authenticated startup and persistence | [Native acceptance 50947503466](https://github.com/Maximilien-ai/clawmax/actions/runs/50947503466) SUCCESS on exact image source 7e8c6222, both architecture jobs |
| Public and combined GCP mirror destination/pull receipts | Pending |
| CLI MBP14, MBA13 and Paid acceptance | Not performed by Dashboard; publication does not dispatch these |

The shared native acceptance script now requires the packaged new Cognee upgrade
fixture before running generic populated persistence on the exact image/platform.
A unique owned probe name, independent bounded removal and EXIT/INT/TERM cleanup
avoid relying on the Docker client to stop the container. Execution is bounded at
600 seconds plus kill-after 10 seconds; cleanup at 20 seconds plus kill-after 5.
A successful fixture cannot qualify when cleanup is unconfirmed.

Earlier CI runs 50927634390 and 50928589964 were superseded/cancelled while acceptance
was tightened; neither is a final passing source receipt. The first local full run
stopped after live paths exposed a temporary launcher missing OPENCLAW_PACKAGE_ROOT.
Its failed log is retained as `...-attempt1-sdk-root-missing.log`; this was not
accepted as a product pass. The corrected launcher explicitly binds the same SDK
for CLI and native storage and passes an actual native credential-store preflight
using a synthetic credential. The complete new run on 7e8c6222 passes 589/589.
Its automatic coverage merge exits 1 after the default 4 GiB Node heap is exhausted
while merging approximately 3.1 GiB of raw process coverage. Reporter-only retry
with `NODE_OPTIONS=--max-old-space-size=16384` exits 0 using those same 1,351 raw
files and the same `--check-coverage --statements=80 --branches=80 --functions=80
--lines=80` flags. The wrapper failure and successful report are retained separately;
this is not a claim that the original wrapper exited 0. Pinned-runtime CI subsequently passed before tagging; its448/448 default checks
retain separate scope from the589-check provider-backed local run. CI coverage is
81.57% statements/lines,80.96% branches and85.10% functions, above all80% gates.
A fresh isolated Vite cache resolves the copied local dependency-cache requests;
the successful displayed-version screenshot is retained privately.

Synthetic fixture tests are not customer-profile acceptance. The key-marker check
proves byte preservation for that fixture; full product encryption tests remain
part of the complete suite. Cognee uses the owner-authorized local API mock;
live embedding/graph backend acceptance remains unverified.

Local evidence: `/private/tmp/clawmax-rc104-regression-before.log`,
`/private/tmp/clawmax-rc104-sdk-startup-tests.log`,
`/private/tmp/clawmax-rc104-sdk-upstream-tests.log`,
`/private/tmp/clawmax-rc104-cognee-upgrades.log`, and
`/private/tmp/clawmax-rc104-full-validation-20261221.log`, and
`/private/tmp/clawmax-rc104-coverage-report.log`.

## Fresh dependency findings and limits

Fresh audits at approximately 23:40 UTC against the candidate's unchanged
lockfiles report 4 Moderate production Dashboard entries, 11 Moderate full graph
entries including those four, and zero Cognee findings. High/Critical/Low/Info
are zero in all three reports. Dashboard dependency metadata records 317 prod,
258 dev, 33 optional, total 574 (overlapping categories); Cognee total 2 installed
package entries plus its bundle root. Raw `npm audit --json` exits 1 for Dashboard
because Moderate findings exist, and 0 for Cognee; the High-threshold CI gate is
recorded separately above.

Production entries are archiver 8.0.0, readdir-glob 3.0.0, minimatch 10.2.6 and
semver 7.8.5. Additional development entries are @eslint/config-array,
@typescript-eslint/parser, @typescript-eslint/typescript-estree, c8, eslint, glob
and test-exclude. Dashboard owns targeted remediation review by December 27;
a passing High-threshold gate does not remediate or accept the Moderate risks.

Raw reports: `/private/tmp/clawmax-rc104-{dashboard-production,dashboard-full,cognee-production}-audit.json`.
No RC103/stable risk acceptance or expired braces/picomatch waiver carries forward.
These public lockfile reports exclude assembled OS/SBOM, separately installed
OpenClaw/CLI graphs, private-plugin dependency graphs and external services.
Combined-image findings/source binding must be completed after publication;
this is not a complete image security audit or canary risk approval.

## Immutable release and operational boundary

Normal publication must retain exact public/private source, original publisher
receipts, index/platform digests, actual two-region mirror receipts and native
acceptance evidence. Do not move or rebuild RC103. Preserve stable 1.9.12/latest.
No tag or digest should be inferred from a successful source test.

After qualification/publication, CLI owns MBP14 first, then MBA13. Paid follows
only after its separate protection requirements; no fleet rollout, protection,
restore or user acceptance is implied. TechEquity requires its separate window.

Candidate content bindings (SHA-256):

- Dashboard lockfile: `67b2eb700189cced7b5f9a60d8dff32e7c4f1faf092f9fbd2f6735249611188b`.
- Cognee lockfile: `bb8bc0b603fb60949e3b27a85bf5be98bcdbfd6ddec1fe9f0369d69eca2ba706`.
- Dockerfile: `418f8e2f9c2715e11772276b9d80e88a2f54b6a7d8f79ea668fae69d9be4243c`.

These bind the public dependency/build assessment to source, not to an unpublished
image. Combined publisher main was read as `4e61ebb2afe817fd21099571d5472bef1328abc4`;
reconfirm its exact build source at dispatch and from the original receipt.

At approximately 00:05 UTC December 22, read-only OCI checks independently verified
RC103's original public/combined indexes and both architecture manifests, public
source label ce277b19, packaged version, and exact public-base layer prefix in
both combined platforms. Evidence: `/private/tmp/clawmax-rc104-rc103-preservation-before.json`.
Final post-publication preservation/default checks remain pending.

Additional retained-version source-runtime checks passed while CI ran: existing
public Cognee 2026.9.2 remained authoritative beside the 2026.10.13 fallback in both
extensions and managed-npm layouts. Each passed actual-module mock ingest/recall,
backend denial, two authenticated boots and selected-plugin/persisted fixture byte
preservation. The fixture adaptation was confined to scratch files; the frozen
candidate was unchanged. Logs: `/private/tmp/clawmax-rc104-legacy-cognee-{extensions,managed-npm}.log`.
These are source-runtime compatibility results, not published-image older-version
acceptance. Public bundled-lockfile audit counts do not cover arbitrary owner-installed
global plugin/dependency graphs.

Read-only pre-publication checks additionally confirm stable 1.9.12/latest still
resolve to index 6206fd09 and both RC103 indexes/platforms retain their original
identities. Evidence: `/private/tmp/clawmax-rc104-all-preservation-before.json`.

## Immutable tag and publication dispatch

After source qualification, preflight confirmed absence of the Git tag/release and
public/combined index and architecture tag names. Created draft prerelease first
with `--prerelease --latest=false`, then pushed `v2.0.0-test-rc104` once at
`7e8c6222111880cfeed6319493a9b4a3241a9e7a`. The maintained dispatch helper verified
that exact remote tag, passed dry-run and dispatched the normal public publisher
50936621117 at00:36UTC. No image publication/acceptance is inferred from dispatch.

Tag-triggered source CI50936621986 and Release Assets50936621839 run separately.
Public build expectation is60–75minutes with expanded Cognee fixtures; planned
checks near the midpoint and completion window. Matching combined publication,
original receipts, actual mirror pulls and native combined acceptance remain open.


## Publisher failure and immutable reconciliation

The original publisher failure is retained. Its ARM build/push succeeded, but
`gateway-upgrade.test.cjs` reached its 90-second readiness deadline while the ARM
image ran under x86/QEMU. Manifest, registry and lifecycle jobs were skipped.
Independent normal native run 50947503466 subsequently passed on both architectures
at 01:54 UTC. That passing run does not turn the original publisher green.

Existing public architecture manifests (read-only identity checks passed):

- AMD64: `sha256:be94f5bd01e04898a5d3e56889da04d9dc91281ede6066dc2ecaa62dc68c714e`.
- ARM64: `sha256:c9967d688c1751cb07d9b9a28e9945fbac1d60bbc021a8970d2ed50fbbb142de`.

No parent index exists yet. Neither occupied architecture tag may be rebuilt.
Validation-only source `a90642c524ed314188af888dfb6575596d1c4001` on
`ci/rc104-native-reconciliation` is committed/pushed for independent review before
activation. It moves publisher checks to native runners and adds normal-workflow
reconciliation of those exact children, requiring the original source/run and
successful build steps, refusing occupied parent tags, and retaining normal
registry/lifecycle/mirror gates plus distinct validation provenance. Fourteen
focused tests, builder/packaging contracts, YAML parse and diff checks pass.
It has not been dispatched. Production image/tag source stays 7e8c6222.

The source archive job 50936621839 and tag CI 50936621986 passed. The downloaded
archive checksum and embedded source were verified; archive SHA-256 is
`d4cb547680b3563f577e1458f688608b4cafe1cb623045998b928827e8c7866a`.
These assets do not qualify the incomplete image publication.

## Standing Cognee policy and stronger fixture limits

Owner policy: Cognee is disabled by default for RC104 and every future RC unless
explicitly changed by the owner. Preserve existing explicit opt-ins and opt-outs;
URLs, credentials and partner selection are not consent. PR 470 merged the
mandatory release-procedure rule at 58d317c6; the same rule is pushed in main docs
PR 465. Fresh image smoke asserts disabled registration and inactive discovery.

Additional synthetic RC103-to-RC104 compiled-runtime upgrade probes passed for
explicit and extensions layouts, with actual Cognee gateway mock-health hooks,
SDK journal-key byte preservation, native credential roundtrip and encrypted
Dashboard broker readback. Managed npm initially failed at the old-runtime boot
because the synthetic npm installation lacked the SDK peer link required by the
normal installer. Correcting only that fixture to model the stable runtime-host
path made the managed npm forward-upgrade probe pass with the same stronger
assertions. Missing-peer failure is retained as fixture evidence; no SDK peer
protection or customer configuration was changed. Earlier raw-source gateway
checks had module-alias limitations; these compiled-runtime results have separate
scope. The packaged baseline managed fixture proves direct-module functionality
and authenticated gateway health; it does not alone prove plugin gateway hooks.
The stronger local fixture is separate from native packaged-image acceptance.
Actual MBP14's invalidity class remains unconfirmed. No live Cognee backend was
used; all ingest/recall and hook checks use synthetic local mocks.

## Owner policy blocker — forward RC104.1

A subsequent actual SDK probe found that an existing global Cognee installation
with no explicit enablement entry still loads (`enabled: true`, `status: loaded`).
Fresh fallback default-off checks do not cover that case. RC104 remains unqualified
for the owner's standing default-off policy. Do not activate its reconciliation,
move its tag or rebuild its occupied children. The focused correction and new
qualification are tracked in [RC104.1 evidence](RC104_1_QUALIFICATION_2026-12-21.md).
