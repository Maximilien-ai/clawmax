# RC103 qualification — December 21, 2026

Status: full integration/validation/coverage, source CI, public image publication
and both public GCP mirror pulls passed. Combined publisher is running; its
mirrors and native acceptance remain pending. Not canary-qualified yet.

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
- Draft prerelease has all three source assets; downloaded archive checksum passed.
  The stable latest-release API still selects v1.9.12. Keep the RC draft until its
  matching combined qualification completes.

## Combined qualification in progress

- Normal [combined publisher 50896748716](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50896748716)
  is running from private source `4e61ebb2afe817fd21099571d5472bef1328abc4`.
  Both `base_tag` and `image_tag` are `2.0.0-test-rc103`; expected output is
  `ghcr.io/maximilien-ai/clawmax-plugins:2.0.0-test-rc103`.
- The combined tag was confirmed absent immediately before its single dispatch.
  Record actual combined index/child digests and the original structured artifact
  when the publisher succeeds. Prior observed duration: approximately 13 minutes.
- Actual combined-image mirrors/pulls in both regions remain pending.
- Then run normal Native Published Image Acceptance against the exact combined
  digest with `public_ref=refs/tags/v2.0.0-test-rc103`. Its runners are native
  ubuntu-24.04 amd64 and ubuntu-24.04-arm, with populated persistence/startup
  checks; prior observed duration was approximately ten minutes.
- Main-line documentation [PR #465](https://github.com/Maximilien-ai/clawmax/pull/465)
  awaits focused [PR #466](https://github.com/Maximilien-ai/clawmax/pull/466),
  source `0cd0eb64a7eb9bbac36274432834bc13bdce1468`. Its independently committed
  dependency fix and test-only ownership fixture correction pass TypeScript,
  audit, functional invocation, 92 agent routes, eight chat-turn checks and the
  unchanged workspace-isolation regression. Normal
  [CI 50892678801](https://github.com/Maximilien-ai/clawmax/actions/runs/50892678801)
  remains pending; no main gate is waived and no broader RC batch is merged.
  Maintenance active links are updated and three superseded snapshots archived.

## Publication and rollout boundaries

The fixed source tag and public publication above are complete. The matching
private combined publisher is already running; obtain its remaining qualification
evidence without dispatching a duplicate build. Record original public/private sources,
publisher runs, index and architecture digests, structured receipt, actual mirror
jobs and verified pulls in both admitted regions. A green source CI alone is not
that deliverable. Prior public image workflow duration was approximately 55 minutes.

The candidate's automatic asset workflow does not classify prereleases when it
creates a missing GitHub release. Before pushing an approved RC tag, first create
its draft prerelease at the exact candidate source, explicitly excluding it from
latest selection. The asset workflow can then attach to that existing release.
Publish the release as a prerelease after image qualification and recheck that
the stable latest-release API still selects v1.9.12. Do not change the fixed source
or briefly promote an RC to the stable default. The draft safeguard was applied
before the RC103 tag push; do not create or move the tag again.

Relayed owner rollout order: MBP14 and MBA13 first, then Paid as the first Civo
canary; TE volunteer only in a separately agreed window with 30 minutes' notice.
CLI/Web own catalog registration and deployment gates. Protection, restore and
customer acceptance remain separate. No deployment, restart or customer
configuration change is performed by this qualification work.
