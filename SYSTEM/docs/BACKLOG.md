# Backlog

Updated December 13, 2026. The [current audit and soft weekly plan](planning/DOC_AUDIT_2026-12-13.md)
supersedes dated candidate queues. GitHub has 91 open Dashboard issues:
28 high, 42 medium and 21 low. #452 still needs triage.
The [issue checklist](planning/RC102_ISSUE_CHECKLIST.md) retains individual open
criteria; its November counts are historical. The
[priority inventory](planning/ISSUE_PRIORITIES_2026-11-20.md) retains classification
rationale, not a current count. No closure is implied by source implementation.

## Now

- Resolve RC103 dependency/CodeQL blockers and validate exact combined source.
- Finish supported 1.9.11 MBA13 baseline, image identity, functional evidence and
  preservation acceptance with CLI/Web; no default promotion yet.
- Complete [one owner walkthrough](planning/RC102_OWNER_ACCEPTANCE_FULL_2026-12-12.md) on a verified RC103 preview:
  creation/counts, model/history continuity, workspace isolation, managed workflow
  handoff, stop/failure handling, logs and Activity/Budget.
- Retain #420 owner-assisted legacy recovery, #440 failed model updates,
  #216 long-history persistence, #437/#439 model/harness capability and #438
  truthful workflow results until their remaining acceptance evidence exists.
- Disposition security/destructive/runtime blockers #281/#285/#245/#237/#224/#187,
  security remediation #436, and exact image/install/restart evidence before 2.0.

## Next

- Review dependency PRs #454–457 independently and reconcile remaining reporter
  outcomes. RC101's 24 accepted issues stay closed unless reproduced again.
- First-use #396, artifact discovery #381/#382, workspace navigation #365/#350,
  delegation/role evidence #395/#394, and workflow continuation #388 retain their
  canonical issue criteria and priority labels.
- Preserve real-provider/OAuth, offline/private-clone restore, dual-instance and
  persistence gates in the [launch plan](planning/RELEASE_2_0_0_LAUNCH_2026-08-24.md),
  [dual-instance checklist](planning/DASHBOARD_2_0_DUAL_INSTANCE_GATE_2026-10-12.md),
  and [known limitations](KNOWN_ISSUES.md).

## Future and retained contracts

Public [plugin architecture](planning/PUBLIC_PLUGIN_ARCHITECTURE_2_0.md),
[Lifecycle](planning/PUBLIC_LIFECYCLE_PLUGIN_2_0.md),
[Activity Export](planning/PUBLIC_ACTIVITY_EXPORT_PARTNERS_2_0.md),
[models/gateways/email](planning/PUBLIC_MODELS_GATEWAYS_EMAIL_2_0.md),
[model fit](planning/PUBLIC_MODEL_FIT_2_0.md),
[score actions](planning/PUBLIC_SCORE_ACTIONS_2_0.md),
[offline upgrade recovery](planning/ONPREM_OFFLINE_UPGRADE_RECOVERY.md) and
[runtime observations](planning/INSTANCE_RUNTIME_OBSERVATION_V1.md) retain
unproven scope. Optional-memory replay #419 requires consent; tracing #418 and
major migrations #433 stay separate. Larger collaboration/HTML previews
#448/#442 and contributor PRs #292/#229/#228/#192 need independent decisions
and validation. Do not expand release scope ahead of stability.

The [November backlog snapshot](archive/BACKLOG_2026-11_SNAPSHOT.md) preserves
all older product/research proposals and criteria for reconciliation; moving it
is not a declaration that unchecked work is complete. Completed and superseded
candidate execution plans are in the [planning archive](planning/archive/README.md).
