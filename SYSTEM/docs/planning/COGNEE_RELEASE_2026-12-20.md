# Cognee release status — December 20, 2026

Current status supersedes the December 18/19 stopping-point snapshots. No deployed
fleet/default or stable GitHub release is inferred from image publication.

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
- Manual both-region GCP mirror/pull validation:
  [50668229778](https://github.com/Maximilien-ai/clawmax/actions/runs/50668229778).
- Both were dispatched and are pending final results. Verify their actual jobs and
  receipts; skipped mirror jobs or an artifact-only success are not mirror proof.
- After those gates pass, create stable `v1.9.12` at the original image source
  `d31185fd`, verify release assets and explicit stable/latest release selection.
  Do not tag the later workflow/evidence commits as the image source.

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
