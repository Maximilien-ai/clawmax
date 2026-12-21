# RC104 startup correction — qualification in progress

Updated December 21, 2026. RC104 has not been tagged or published. RC103 remains
rejected after its actual MBP14 startup failure; its existing tags and image bytes
are preserved. CLI reports MBP14 recovered to RC102 and automatic RC103 retries
cleared. Dashboard makes no independent fleet-state claim.

## Source and behavior

Candidate `release/rc104`: `2038b39848c378095806a4c2afa3aed47a9a4211`, merged through
[PR 467](https://github.com/Maximilien-ai/clawmax/pull/467). Its tree equals the
focused-tested head `ec416d88933dc8938ceca9289ef0cb2eb1b84283`.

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
| Full integration/validation/coverage | Running; no release qualification claimed |
| Exact-source CI | [50927634390](https://github.com/Maximilien-ai/clawmax/actions/runs/50927634390), running on candidate 2038b398 |
| Independent source review | Requested against PR 467 / focused-tested head |
| Public and combined immutable images | Pending, no RC104 digests exist yet |
| Published AMD64/ARM64 authenticated startup and persistence | Pending |
| Public and combined GCP mirror destination/pull receipts | Pending |
| CLI MBP14, MBA13 and Paid acceptance | Not performed by Dashboard; publication does not dispatch these |

Synthetic fixture tests are not customer-profile acceptance. The key-marker check
proves byte preservation for that fixture; full product encryption tests remain
part of the complete suite. Cognee uses the owner-authorized local API mock;
live embedding/graph backend acceptance remains unverified.

Local evidence: `/private/tmp/clawmax-rc104-regression-before.log`,
`/private/tmp/clawmax-rc104-sdk-startup-tests.log`,
`/private/tmp/clawmax-rc104-sdk-upstream-tests.log`,
`/private/tmp/clawmax-rc104-cognee-upgrades.log`, and
`/private/tmp/clawmax-rc104-full-validation-20261221.log`.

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
