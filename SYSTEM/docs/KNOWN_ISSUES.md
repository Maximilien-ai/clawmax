# ClawMax Known Issues And Limitations

Updated December 13, 2026. Stable recommendation: v1.9.9; development: 2.0.0.

## Current release blockers

- **RC103 security/CI:** required CI fails the High/Critical dependency gate;
  the main run identifies cross-spawn advisories. The combined PR's CodeQL
  aggregate also fails. Earlier zero-High/Critical counts are historical.
  [Exact evidence and remaining gates](planning/DOC_AUDIT_2026-12-13.md).
- **Workspace privacy:** same-named agents could expose another workspace's
  history. Source fix `1c7e79bb` is on main and in untagged RC103; RC100/RC102
  images do not contain it. Full candidate validation, installation and owner
  acceptance remain open. [Workspace checklist](planning/RC103_WORKSPACE_CHAT_ACCEPTANCE_2026-12-12.md).
- **Legacy history #420:** names, models, shared pointers and timestamps cannot
  establish ownership. Unattributed history stays preserved and is not attached
  automatically. Owner-assisted recovery and private-clone restore proof remain.
- **Pending RC102 acceptance:** #440 model-change/502 and history preservation,
  #216 long replies, #338 managed handoff, #437/#438 run results, #439 real child
  delegation, authenticated Droid #313 and installed restart/upgrade behavior.
  Engineering fixes/tests do not establish live acceptance. Use the
  [consolidated checklist](planning/RC102_OWNER_ACCEPTANCE_FULL_2026-12-12.md).
- **1.9.11:** image CI passed; supported MBA13 update/rollback, real-agent baseline
  and preservation acceptance remain open. No current fleet/default claim.

## Completed acceptance removed from the active queue

RC101 original and follow-up acceptance closed 24 issues, including #370
Workflows selection, #371 Agent Status and #426 PDF task-list layout. Their
[accepted revision evidence](planning/archive/RC101_REVISION_ACCEPTANCE.md)
is retained. Reopen original issues if reproduced; no repeat walkthrough is due.
The [November known-issues snapshot](archive/KNOWN_ISSUES_2026-11_SNAPSHOT.md)
preserves older diagnostics and resolved acceptance narratives.

## Retained runtime and product limitations

These earlier observations remain unresolved unless the canonical issue or current
acceptance evidence establishes otherwise. Historical RC numbers and hosts do not
establish current installed state.

### RC85 does not yet establish resolution of Mike's wrong-model report

RC85 preparation addresses configuration validation and policy-denied model saves.
The RC83 report of a different model executing still needs same-agent saved
configuration and redacted runtime evidence. Duplicated chat errors/raw Markdown
also remain unresolved. See the [RC85 gate](planning/archive/RC85_RELEASE_GATE_2026-09-23.md).

### Installed-instance RC82 acceptance remains blocked

Public and combined image checks passed, but MBP14 encountered Podman storage
exhaustion and test10 redeployment selected the wrong cluster. These are CLI
deployment blockers, not evidence of successful runtime upgrades. RC83 isolated
source validation does not clear them. See the
[deployment handoff](planning/archive/RC82_CLI_DEPLOYMENT_HANDOFF_2026-09-22.md).

### Public Template Workflow execution is not yet admitted

The server compiles revision-owned Workflow graphs but the public execution
route deliberately returns `template_runtime_unavailable`. It still needs an
authority-enforced graph executor, correlated results, and settled cancellation.
Passing template application and Group chat does not clear this gate. OpenClaw
`2026.9.5` is the development baseline, not a verified cloud/on-prem rollout.
See [RC81 evidence](planning/archive/RC81_CLI_RC6_CHAT_HANDOFF_2026-09-20.md).

### Workflow communication can partially fail

A workflow can complete while an individual participant fails to post to its
required group or channel. Continue tightening communication-target resolution,
per-participant failure reporting, and the workflow success criteria.

### Shared live workflow context is limited

Participants in one workflow run do not always see peer replies during their
own execution window. Dashboard-backed thread posting works, but true live
shared-thread reasoning remains a runtime limitation.

### Local-model feedback is slow and coarse

Local models can have long silent periods before returning a complete response,
and instruction-following quality varies significantly by model. Progress UI
and local-model guidance need further work.

### Built-runtime gateway durability needs more validation

Cloud and on-prem startup is substantially more reliable, but durable gateway
supervision and reconnect behavior still require repeated real-environment
validation. Logs can remain noisy during reconnect windows.

### Long-running Podman instances can retain resources

RC40 soak evidence showed memory and PID growth that reset after restart. Track
the reproducible investigation in [issue #187](https://github.com/Maximilien-ai/clawmax/issues/187) and require a new external soak before 2.0 promotion; a healthy short smoke does not close this issue.

Capture the required 24-hour evidence against the exact candidate container with:

```bash
./SYSTEM/podman-resource-soak.sh \
  --container clawmax-dashboard \
  --output-dir ./clawmax-resource-soak-rcN
```

The collector defaults to 24 hours with five-minute samples and records the
container/image identity, raw Podman statistics, a tabular resource timeline,
and a process inventory for every sample. Run the documented repeatable workload
while it is active, then attach the evidence directory summary to issue #187.

An opportunistic snapshot of the local Linux/arm64 RC45 combined container after
about 44 hours showed `462.8 MB` and `24` PIDs. That is encouraging but is not
closure evidence: the run lacked a recorded baseline and controlled workload,
and RC45 predates the process-lifecycle fix being prepared for RC46.

## Workspace And Data Surfaces

### Delete and reapply can leave conflicting residue

Deleting or archiving a generated company and applying another template in the
same workspace can still expose stale agent, workflow, group, or output state.
Conflict preflight and cleanup remain active hardening work.

### DocHub navigation still has ambiguous-path edge cases

Most file-open paths are normalized, but links that provide only a basename can
remain ambiguous when the same filename exists in multiple workspace folders.

### Local metering can under-report usage

Some fresh local workspaces can show successful calls while token and cost
totals remain zero. Opik-backed and local aggregation paths still need alignment.

### Browser-local secrets are not agent-runtime credentials

Values saved under browser-local Workspace or Global Keys cannot be referenced by
agent chat. Runtime use requires a compatible assigned skill plus an explicit,
scoped broker grant or a supported integration-managed credential flow. Normal
mailbox passwords must not be requested or forwarded into an agent environment.

### Imported skills and plugins remain a trust boundary

Skills and plugins can add executable behavior, network access, and credential
use. Continue improving permission review, readiness diagnostics, command-output
visibility, and risk classification before enabling third-party capabilities.

## 2.0 Plugin Platform

The 2.0 work on `main` is a development track, not a production release.
The current v2 contract is intentionally declarative and does not execute
arbitrary frontend bundles or unrestricted server code.

Before promotion, 2.0 still needs:

- a documented decision and test for the supported manifest-action boundary;
- final zero-plugin, synthetic external-plugin, Lifecycle, and Review gates;
- local, managed/cloud, and on-prem restart/persistence validation;
- final plugin page/data loading and responsive checks;
- an exported release review plus the final RC38 security image/runtime appendix.

The plugin manager and public/external multi-architecture packaging baseline are
implemented. RC34 passed public and authorized combined image smoke; the final
candidate must repeat those gates after the last release change.

The historical RC38 source security review and findings register recorded no
open Critical/High findings in that review scope. Current dependency and CodeQL
failures above remain release blockers; the old review does not establish a clean
current candidate or replace image, restart, cloud/on-prem and digest evidence.

Deployment-managed plugin source remains external to this repository and is
never enabled by default in the public image. Lifecycle and Review are the
current public product plugins; `PLUGINS/test/plugin-*` content is synthetic
contract coverage and is never presented as a product.

## Tracking

- Active work: [BACKLOG.md](BACKLOG.md)
- Release state: [STATUS.md](STATUS.md)
- 2.0 architecture: [PLUGIN_SYSTEM_2_0.md](../../PLUGINS/PLUGIN_SYSTEM_2_0.md)
- Current launch plan: [RELEASE_2_0_0_LAUNCH_2026-08-24.md](planning/RELEASE_2_0_0_LAUNCH_2026-08-24.md)
- GitHub issues: [Maximilien-ai/clawmax/issues](https://github.com/Maximilien-ai/clawmax/issues)
