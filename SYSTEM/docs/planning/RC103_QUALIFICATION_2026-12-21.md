# RC103 qualification — December 21, 2026

Status: **PROMOTION HOLD — actual MBP14 canary failed before authenticated readiness.**
Earlier source/build/mirror/generic native checks remain recorded below, but do
not establish actual-canary readiness. See the [concrete startup source finding](RC103_STARTUP_REFUSAL_2026-12-21.md).
The exact emitted refusal is reproducible without authored file changes; the
actual profile's underlying validation failure remains unresolved. CLI owns the
original action's failure/rollback observation. No blind retry is qualified.

## Fixed source and completed gates

- Merged baseline: `5517b7179c3f08922b73cb5e97b987f896334b77`
  on `release/rc103`. Follow-up validation repair source:
  `ce277b196985f5e482730053eafbf18ba94be522`,
  [PR #464](https://github.com/Maximilien-ai/clawmax/pull/464), merged normally into
  `release/rc103` as `0883087747ba23f0bd5f6d6f5347f2cbe341b395`. The tag pins the
  exact tested source `ce277b19`, which is reachable from that merge.
  No published RC tag has been moved.
- Merged-source [CI 50668300957](https://github.com/Maximilien-ai/clawmax/actions/runs/50668300957)
  passed: 446 top-level checks, build, lint and dependency gates. This CI invocation
  does not establish live integration or validation-section acceptance.
- December 21 refreshed Dashboard dependency gate, `npm run security:audit`, passed
  with zero High/Critical advisories. Production has four Moderate findings;
  the full graph has 11 Moderate findings (including production). Dashboard owns
  review during the week of December 21. This is dependency evidence, not a
  complete security audit or acceptance of private plugins.
- The isolated Dashboard reports `2.0.0-test-rc103` through `/api/system`.
- Read-only GHCR preflight found the proposed RC103 public index, amd64 and arm64
  tags absent. Repeat the immutable-tag preflight immediately before publication.

## Full-suite reconciliation

The first exact-source isolated integration/validation/coverage run returned
**576/578** top-level checks. Coverage passed all four 80% gates: statements/lines
82.38%, branches 81.00%, functions 85.63%.

Two failures remain distinct:

1. The temporary runner inherited an npm-cache override while the entrypoint test
   expected its default. Repeating `docker-entrypoint.test.sh` with that override
   unset passed, including Cognee migration tests. No product change was required.
2. Without a configured provider, the managed kickoff workflow returned empty
   output and correctly persisted a failure. That run does not establish provider
   acceptance; chat and channel-isolation skips also remain explicit.

The configured-provider rerun finished **586/587**, with statements/lines 82.38%,
branches 81.08% and functions 85.63%. Managed workflow completion, agent chat and
channel-isolation checks passed. Its single failure was the AI-generator smoke's
hardcoded `gpt-5`, which the provider rejected as deprecated.

The focused repair uses documented `gpt-5.4-mini`, disables reasoning for the
minimal request, allows 64 completion tokens, and requires nonempty content rather
than accepting only a finish reason. Production model selection is unchanged.
TypeScript and the actual repaired live request passed (response `OK`). A fresh
full run on `ce277b196985f5e482730053eafbf18ba94be522` passed **587/587**, exit 0.
Coverage: statements/lines 82.38%, branches 81.07%, functions 85.63%; every 80% gate
passed. This includes actual provider-backed generator content, agent chat,
channel isolation and managed-workflow completion.
[Source CI 50879373595](https://github.com/Maximilien-ai/clawmax/actions/runs/50879373595)
passed on exact source `ce277b19`. Keep the original failed runs in the record; the successful
full rerun is separate evidence, not a combination of prior totals.

Local diagnostics (temporary, not published release artifacts):
`/private/tmp/clawmax-rc103-full-validation-20261221.log`,
`/private/tmp/clawmax-rc103-entrypoint-clean-env-20261221.log`, and
`/private/tmp/clawmax-rc103-provider-validation-20261221.log`, and
`/private/tmp/clawmax-rc103-corrected-validation-20261221.log` (with matching `.exit`).

## Public publication verified

- Immutable Git tag: `v2.0.0-test-rc103` →
  `ce277b196985f5e482730053eafbf18ba94be522`.
- Original [publisher 50885138712](https://github.com/Maximilien-ai/clawmax/actions/runs/50885138712)
  passed both builds, packaged Cognee checks, registry smoke and both lifecycle
  acceptance jobs. Public image:
  `ghcr.io/maximilien-ai/clawmax-dashboard:2.0.0-test-rc103`.
- Index: `sha256:dfae9eb3f2a1b6247fc9e98f4505cb53365179cfc9e6871b7cf5c5dbdff6ca59`.
- amd64: `sha256:0c0adf3c59112889d7b3932338a02dd275e9d4bd91a161199df7006c2061115d`.
- arm64: `sha256:9ad4402e02dbf58f8e9a2664cb25c3051b2d435b8ded822c79a6c3250eac1a01`.
- Original `gcp-mirror-target` artifact downloaded from that successful publisher;
  tag, index, source SHA and run ID match. This is publisher-issued evidence,
  not a locally constructed catalog receipt.
- [Public mirror 50896333300](https://github.com/Maximilien-ai/clawmax/actions/runs/50896333300)
  passed both actual regional jobs. Their receipts independently report the exact
  index above, amd64+arm64 and `pullVerified: true` at both destinations:
  `us-east1-docker.pkg.dev/clawmax-ai/clawmax-public/clawmax-dashboard` and
  `us-west1-docker.pkg.dev/clawmax-ai/clawmax-public/clawmax-dashboard`.
  Contract-test fixture logs were excluded from this verification.
- [GitHub prerelease v2.0.0-test-rc103](https://github.com/Maximilien-ai/clawmax/releases/tag/v2.0.0-test-rc103)
  is published with all three source assets; downloaded archive checksum passed.
  It remains explicitly a prerelease, excluded from latest. Fresh post-publication
  checks confirm GitHub latest is v1.9.12 and GHCR latest still equals the stable
  1.9.12 index `sha256:6206fd09696eda62f6f698faef9bdf98b3c2ef78edf99644d1fe357781442716`.

## Combined publication and native acceptance verified

- Original [combined publisher 50896748716](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50896748716)
  passed validation, runtime acceptance, build, native AMD64/ARM64 registry smoke
  and original mirror-target recording. Private source:
  `4e61ebb2afe817fd21099571d5472bef1328abc4`. Both dispatch inputs were
  `2.0.0-test-rc103`, extending the exact public base above.
- Image: `ghcr.io/maximilien-ai/clawmax-plugins:2.0.0-test-rc103`.
- Index: `sha256:8abed6aeaa8dba7e0d52c09fe2589568f505ee3cbb4e5e37f4d39fc92b2c4336`.
- amd64: `sha256:793c9554daa9a18ab000e70a0297f2c36e0d5da66fa4699dbb79f2280d43d225`.
- arm64: `sha256:7d21661610480f361bb7c9ed5a24f544d888fe617941f787345c484070b31f62`.
- [Combined mirror 50899504200](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50899504200)
  passed both actual regional jobs. Each real receipt reports the exact combined
  index, both architectures and `pullVerified: true`. Destinations:
  `us-east1-docker.pkg.dev/clawmax-ai/clawmax-private/clawmax-plugins` and
  `us-west1-docker.pkg.dev/clawmax-ai/clawmax-private/clawmax-plugins`.
- [Native acceptance 50899588150](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50899588150)
  passed populated persistence/startup on native `ubuntu-24.04` amd64 and
  `ubuntu-24.04-arm` runners. Input was the exact combined digest above and
  `public_ref=refs/tags/v2.0.0-test-rc103`. Workflow source is the private SHA above;
  the checked acceptance script comes from the pinned public tag.

## Original publisher-issued structured receipts

These are unchanged copies of the original successful publishers' downloaded
`gcp-mirror-target` artifacts. Platform digests above were independently read from
GHCR and matched to these index digests. Normal catalog verification uses the
original run/artifact authority; no catalog import was constructed by Dashboard.

Public:

```json
{"image_tag":"2.0.0-test-rc103","image_digest":"sha256:dfae9eb3f2a1b6247fc9e98f4505cb53365179cfc9e6871b7cf5c5dbdff6ca59","source_sha":"ce277b196985f5e482730053eafbf18ba94be522","run_id":"50885138712","workflow":"Test Container Image"}
```

Combined:

```json
{"image_tag":"2.0.0-test-rc103","image_digest":"sha256:8abed6aeaa8dba7e0d52c09fe2589568f505ee3cbb4e5e37f4d39fc92b2c4336","source_sha":"4e61ebb2afe817fd21099571d5472bef1328abc4","run_id":"50896748716","workflow":"Private ClawMax Plugins Image"}
```

## Security and approval boundaries

The [exact RC103 dependency/security packet](RC103_SECURITY_2026-12-21.md) records
fresh 21:14 UTC audits on public source `ce277b19`: Dashboard production has four
Moderate, full graph eleven Moderate including production, zero High/Critical;
optional Cognee production has zero findings. Expired legacy exceptions are not
active RC103 waivers. Remaining Moderate findings need normal risk review;
private/OS/toolchain graphs and the complete 2.0 audit are not claimed covered.
Dashboard follow-up review is due during December 21–27, by December 27.

Cognee actual-plugin ingest/recall used the owner-authorized mock; no live
embedding/graph backend was available. Source provider-backed chat/workflow
acceptance and native image persistence are separate verified gates. Neither
establishes customer acceptance or a live Cognee backend.

Web reports normal registrar `50900371712` succeeded and catalog publication
`8bcb98fc-8d80-44ea-b8b2-1efc07cfe2ae` matches this combined source/index and both
mirrors. This is attributed Web evidence, not a Dashboard catalog mutation or a
claim of approval by Dashboard. At initial registration Web reported
`not_approved` and `canary=false`; subsequent scoped approvals are owned and
reported by Web/CLI independently. Do not duplicate that registration. Exact-image
security/profile/access/canary approval remains with their normal process.

Relayed owner order is MBP14/MBA13 first, then Paid as the first Civo canary.
Protection/restore and installed owner acceptance remain separate; TE needs a
separate agreed window with 30 minutes' notice. Dashboard performed no customer
restart, configuration suppression, catalog import or deployment.

## Documentation follow-through and main review blocker

Maintenance active release links are updated; three superseded Cognee snapshots
are archived. Main-line [docs PR #465](https://github.com/Maximilien-ai/clawmax/pull/465)
awaits focused [PR #466](https://github.com/Maximilien-ai/clawmax/pull/466).
The latter has two independent commits: compatible cross-spawn remediation and
test-only ownership fixtures, with no production privacy change or broader RC
batch merge. Focused TypeScript/audit/invocation, 92 agent routes, eight chat-turn
checks and unchanged isolation regression passed. Full
[CI 50892678801](https://github.com/Maximilien-ai/clawmax/actions/runs/50892678801)
and CodeQL passed at `0cd0eb64a7eb9bbac36274432834bc13bdce1468`.

GitHub main policy reports `REVIEW_REQUIRED`; normal merge was blocked despite
all checks passing. Repository auto-merge is disabled. No administrator bypass or
policy change was used. PR #466 needs maintainer review/normal merge, then update
#465 from main and rerun its normal checks. This main review is not a prerequisite
to acceptance of the immutable RC103 source/images, which already contain the
qualified remediation.
