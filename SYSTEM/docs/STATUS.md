# ClawMax Status

Updated December 13, 2026. Stable recommendation: **v1.9.9**. Development: **2.0.0**.

- **1.9.11 maintenance:** source and multi-architecture image CI passed on
  `550e8b56`; MBA13 installed baseline, supported update/rollback and acceptance
  remain open. It is not a stable/default promotion.
- **RC102:** published immutable candidate `953e4b92`, with public/combined
  image and mirror receipts. Owner acceptance remains open.
- **RC103:** untagged combined source `4953fc97`; [PR #458](https://github.com/Maximilien-ai/clawmax/pull/458)
  includes the RC102 batch plus main's workspace-isolation fix `1c7e79bb`.
  Required CI fails the dependency gate; CodeQL aggregate also fails. No RC103
  image, installed upgrade or owner acceptance is established.

The [December 13 audit](planning/DOC_AUDIT_2026-12-13.md) records CI links, source identities,
current issue counts and today's/next week's soft plan. Use the
[consolidated acceptance checklist](planning/RC102_OWNER_ACCEPTANCE_FULL_2026-12-12.md) and
[workspace-isolation evidence](planning/RC103_WORKSPACE_CHAT_ACCEPTANCE_2026-12-12.md) for the next verified preview.

The owner last reported mbp14 on RC100; this is not a fresh runtime observation.
CLI and Web retain deployment ownership. Health alone does not establish readiness.

See [Backlog](BACKLOG.md), [Known Issues](KNOWN_ISSUES.md),
[launch gates](planning/RELEASE_2_0_0_LAUNCH_2026-08-24.md),
[release checklist](RELEASE_CHECKLIST.md) and [documentation index](README.md).
Earlier detailed checkpoints are [archived](archive/STATUS_2026-11_SNAPSHOT.md).
