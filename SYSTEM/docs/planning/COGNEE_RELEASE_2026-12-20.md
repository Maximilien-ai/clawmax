# Cognee release status — December 20, 2026

Current status supersedes the December 18/19 stopping-point snapshots. Version
1.9.12 is the verified GHCR latest and stable GitHub release. Fleet deployment
and CLI/Web catalog activation remain separate and unverified.

For current RC103 source/publication/security results, see the [December 21 qualification](RC103_QUALIFICATION_2026-12-21.md); the RC103 section below retains its December 20 scope.

## Verified source and image

- Exact publication source `d31185fd812002795a937ac336bda8fc931961f6`, immutable
  `build-1.9.12-20261219.2`. Source CI
  [50578980825](https://github.com/Maximilien-ai/clawmax/actions/runs/50578980825)
  passed, and exact-source local integration/validation/coverage passed 370/370.
  Coverage: 77.91% statements/lines, 68.98% branches, 88.74% functions.
- Both architecture image builds and packaged Cognee smoke passed in
  [50578919702](https://github.com/Maximilien-ai/clawmax/actions/runs/50578919702).
  Registry pulls, platform aliases and unchanged rollback tags were verified.
  Overall workflow failed afterward on a duplicate `gcp-mirror-target` artifact
  upload added by Dashboard. Do not label the original workflow wholly green.
- Published index:
  `sha256:6206fd09696eda62f6f698faef9bdf98b3c2ef78edf99644d1fe357781442716`.
- amd64: `sha256:21a8ea3c5b74155af293d77c4be684d7f6b620edd739df7834addfbd5f1beafa`.
- arm64: `sha256:76d3df28eb39ad8e1a553b0e8a853876fae3b7dd6854f6cab651b3f512c00fb7`.
- Fresh production dependency audit: zero High/Critical, 14 Moderate remaining;
  Dashboard owns the week-of-December-21 follow-up. No complete security-audit claim.

## Corrected validation, promotion and mirrors

Validation-only fix `fcb1b54ad0e4c3f592659f7cb8b0f9270cf64bb5`, immutable
`validate-1.9.12-default-20261220.1`, removes the duplicate upload and records image
source separately from validation source. All ten release-identity regression tests
and workflow parsing pass. No published source or image tag was moved or rebuilt.

- Guarded exact-digest default promotion:
  [50668223409](https://github.com/Maximilien-ai/clawmax/actions/runs/50668223409).
  It rechecks both image architectures, original source, version and Cognee mock
  functionality before changing latest, then verifies latest and rollback digests.
  Passed: latest equals the published index above; protected rollback tags remain
  unchanged. The receipt distinguishes original image source from validation source.
- Manual both-region GCP mirror/pull validation:
  [50668229778](https://github.com/Maximilien-ai/clawmax/actions/runs/50668229778).
  Passed: actual us-east1 and us-west1 mirror jobs each returned pull-verified
  receipts for tag 1.9.12 at the exact index digest, including both architectures.
- Stable [v1.9.12](https://github.com/Maximilien-ai/clawmax/releases/tag/v1.9.12)
  points to original image source `d31185fd`. Release assets workflow
  [50669401525](https://github.com/Maximilien-ai/clawmax/actions/runs/50669401525)
  passed. Source archive, SHA256 file and install.sh are attached; downloaded source
  archive checksum passed. GitHub latest-release API explicitly returns v1.9.12,
  with draft and prerelease both false. Later validation/evidence commits are not
  the immutable image source.

## RC103 source completion

Corrected RC103 source CI
[50578985751](https://github.com/Maximilien-ai/clawmax/actions/runs/50578985751)
passed. [PR #462](https://github.com/Maximilien-ai/clawmax/pull/462) merged into
`release/rc103` as `5517b7179c3f08922b73cb5e97b987f896334b77`.
The workspace-owned fixtures pass 92 agent-route checks, eight chat-turn checks and
the unchanged cross-workspace isolation regression. Managed Cognee discovery and
mock ingest/recall pass on both runtime families. The owner authorized the mock;
no live Cognee service was available. Existing Paid deny policy remains untouched.

RC103 is not newly tagged, published or deployed here. Keep live-provider DAG and
consolidated owner acceptance gates explicit. CLI/Web own catalog/fleet activation
and customer updates. No instance restart, config suppression or deployment was
performed. Maintenance PR is #463; it includes later validation/evidence commits
that are distinct from the immutable image source.

## Next work

CLI/Web can consume the verified 1.9.12 artifacts and activate their catalog/fleet
defaults, then obtain Paid owner acceptance while preserving explicit Cognee policy.
For RC103, complete configured-provider workflow acceptance and consolidated release
validation before tagging or publishing; the merged repair alone is not RC readiness.
Dashboard's week-of-December-21 follow-up is the remaining Moderate dependency audit
and the outstanding RC103 acceptance gates.
