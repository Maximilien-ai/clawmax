# Cognee repair stopping point — December 18, 2026

Historical stopping point; see [current publication evidence](../COGNEE_RELEASE_2026-12-20.md) and [remaining RC103 gates](../RC103_QUALIFICATION_2026-12-21.md).

Owner requested RC103 plus maintenance 1.9.12 intended for 1.9 defaults, then
requested a stopping point within ten minutes. Source repair is committed/pushed;
release publication/default activation is still pending validation.

## Exact implementation and review

- Maintenance branch `release/1.9.12`, application/source checkpoint
  `340040c37637df966ac3afd64adc42eb473937de`. Cognee fix `cafeaca8`, version and
  immutable-publication preparation `8d078e8c`, independent security update
  `340040c3`. [PR #463](https://github.com/Maximilien-ai/clawmax/pull/463)
  targets `release/1.9.11`; published 1.9.11 tags remain unchanged.
- RC103 fix branch `fix/cognee-discovery-rc103`, application/source checkpoint
  `96e9c89ddfb437309a036dd3b3b0544fc2e2a5e0`.
  [PR #462](https://github.com/Maximilien-ai/clawmax/pull/462) targets
  `release/rc103`, whose base is `4953fc97`. The repair retains RC103's existing
  offline-retention hardening. Published RC102 is unchanged.
- The checkpoint-document commits after these SHAs contain evidence only. Record
  both the tested implementation SHA and final publication SHA; do not imply
  parent-source CI has validated a later head.

## Passed direct checks

Both published runtime families reproduce the exact duplicate warning using a
synthetic unreceipted global Cognee install and ClawMax's configured bundle.
After migration each native loader discovers one selected Cognee installation,
repeated startup stays duplicate-free, explicit activation reports loaded, and
original manifest/source bytes are unchanged. Actual selected-package ingestion,
`memory_search`, `memory_get`, re-registration and backend-denial contracts pass
against a local HTTP fixture with external networking disabled.

The owner confirmed there is no available live Cognee test backend and explicitly
authorized the mock. No live graph/embedding claim is made. A read-only Paid config
presence check showed enabled=true, denied=true, no explicit endpoint and no
Cognee credential. No owner config, deny entry, credentials or data was changed.

Cognee policy, entrypoint and Dockerfile tests pass. Both branch TypeScript checks
pass. Maintenance production build and six release-identity tests pass. Updated
simple-git's real-repository check/init/add/commit/status path passes.

Maintenance production audit moved from 8 High / 4 Critical to **zero High and
zero Critical**, retaining 14 Moderate over 366 production dependencies. RC103
production audit has zero High/Critical and four Moderate. Moderate follow-up is
Dashboard-owned in the week-of-December-21 triage. This is dependency evidence,
not a complete security audit. Image preflight for 1.9.12 now rejects High/Critical
production findings and protects published 1.9.11 aliases.

## Validation still running or unresolved

- Maintenance exact-implementation CI:
  https://github.com/Maximilien-ai/clawmax/actions/runs/50406595590 .
  It supersedes cancelled pre-security-update run 50404907636.
- RC103 exact-implementation CI:
  https://github.com/Maximilien-ai/clawmax/actions/runs/50404914631 .
  Final observed status: FAILED at `Reject high and critical dependency advisories`.
  The production-only audit above is clean at High/Critical, but does not cover
  that full CI gate. Inspect its advisory evidence and remediate before release.
- RC103 full local integration/validation/coverage is running in
  `/private/tmp/clawmax-cognee-rc103`, using pinned OpenClaw 2026.9.7 and the
  isolated Gateway/workspace supervisor. Log:
  `/private/tmp/clawmax-cognee-rc103-full.log`. The agents route suite reports
  **71 passed / 21 failed**, including history/reset/archive expectations.
  Cause/baseline disposition is not established; the full candidate is not green.
  Preserve these failures and investigate rather than hiding or skipping them.
- Corrected maintenance full validation is queued after RC103's local supervisor
  exits, avoiding shared temporary-output collisions. It guards implementation
  SHA `340040c3`, uses a disposable checkout and cloned maintenance dependencies,
  strips inherited provider API keys, and uses pinned OpenClaw 2026.6.11.
  Queue log: `/private/tmp/clawmax-cognee-validation-queue.log`.
  Result log: `/private/tmp/clawmax-1912-full-validation-final.log`.
  Runner: `/private/tmp/clawmax-1912-full-validation.py`.
- The invalidated first maintenance attempt forced `CLAWMAX_TEST_WORKSPACE`
  globally and broke independently isolated fixtures; it is not a valid source
  gate. The corrected runner removes that setting. Its old log is retained at
  `/private/tmp/clawmax-1912-full-validation.log`.

## Resume and release order

1. Read the final local logs and both exact-implementation CI results. Resolve
   failures, verify final source typing/affected suites, and commit/push any fixes
   separately. Run required checks against the actual final release head; do not
   treat this evidence-only checkpoint as tested implementation code.
2. For RC103, disposition the chat/history failures and complete the existing
   consolidated acceptance gates before merging/publishing the candidate. The
   Cognee fix alone does not establish readiness for TechEquity rollout.
3. For 1.9.12, finish exact-source full validation and CI, then verify remote refs,
   registry absence, package identity and the current release workflow inputs.
   Use the existing immutable release workflow with `release_version=1.9.12`,
   matching workflow/source refs, and `publish_latest=false` for initial publication.
   Its existing guard intentionally preserves latest during the build.
4. Verify both architectures' new Cognee smoke, packaged version, registry index
   and platform digests. Record CI/image identities and GCP mirror/pull receipts
   independently. Keep 1.9.11 as rollback; never overwrite its source/image tags.
5. Only after the identified image passes, publish the stable source/release assets
   and perform the separately authorized default promotion. User authorization for
   1.9.12 defaults is present; a successful build alone is not default activation.
   CLI/Web own their catalog/installer/fleet defaults and existing-instance updates;
   Dashboard owns this repository, public release and image evidence. No deployment,
   restart, configuration suppression or default change was performed in this task.

No RC103 or 1.9.12 release tag/image has been published by this task. The existing
untracked `SYSTEM/dashboard/server/schemas/.gitkeep` in the primary checkout was
present before work and is preserved. Temporary validation workspaces are isolated
artifacts, not owner application data.
