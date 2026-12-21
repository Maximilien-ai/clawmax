# RC103 qualification — December 21, 2026

Status: corrected full integration/validation/coverage passed; source CI pending.
Candidate remains untagged and images unpublished.

## Fixed source and completed gates

- Merged baseline: `5517b7179c3f08922b73cb5e97b987f896334b77`
  on `release/rc103`. Follow-up validation repair source:
  `ce277b196985f5e482730053eafbf18ba94be522`,
  [PR #464](https://github.com/Maximilien-ai/clawmax/pull/464).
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
is still running tests. Keep the original failed runs in the record; the successful
full rerun is separate evidence, not a combination of prior totals.

Local diagnostics (temporary, not published release artifacts):
`/private/tmp/clawmax-rc103-full-validation-20261221.log`,
`/private/tmp/clawmax-rc103-entrypoint-clean-env-20261221.log`, and
`/private/tmp/clawmax-rc103-provider-validation-20261221.log`, and
`/private/tmp/clawmax-rc103-corrected-validation-20261221.log` (with matching `.exit`).

## Publication and rollout boundaries

After qualification, publish one immutable RC103 source tag, dispatch the public
test-image workflow through its checked helper, then the matching private combined
publisher with identical base/image tags. Record original public/private sources,
publisher runs, index and architecture digests, structured receipt, actual mirror
jobs and verified pulls in both admitted regions. A green source CI alone is not
that deliverable. Prior public image workflow duration was approximately 55 minutes.

The candidate's automatic asset workflow does not classify prereleases when it
creates a missing GitHub release. Before pushing an approved RC tag, first create
its draft prerelease at the exact candidate source, explicitly excluding it from
latest selection. The asset workflow can then attach to that existing release.
Publish the release as a prerelease after image qualification and recheck that
the stable latest-release API still selects v1.9.12. Do not change the fixed source
or briefly promote an RC to the stable default.

Relayed owner rollout order: MBP14 and MBA13 first, then Paid as the first Civo
canary; TE volunteer only in a separately agreed window with 30 minutes' notice.
CLI/Web own catalog registration and deployment gates. Protection, restore and
customer acceptance remain separate. No deployment, restart or customer
configuration change is performed by this qualification work.
