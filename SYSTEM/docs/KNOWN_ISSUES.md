# ClawMax Known Issues And Limitations

**RC105 promotion hold:** CLI/Web report the actual MBP14 canary refused startup on two full-validation plugin policy/discovery issues. The two causes remain unidentified; recovery to RC102 is reported in progress, not independently verified. No retry or another release before diagnosis. [Source finding](planning/RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md).


**RC103 promotion hold:** the actual MBP14 canary exited before authenticated gateway readiness. Earlier generic native checks do not establish actual-profile acceptance. See the [startup source finding](planning/RC103_STARTUP_REFUSAL_2026-12-21.md). CLI owns the original failure/rollback observation; no blind retry or further promotion is qualified.


**Updated**: December 21, 2026
**Stable version**: v1.9.12
**Development track**: 2.0.0 / RC105 published; customer acceptance pending

The confirmed startup defect compares core-only and plugin-aware validation
validity as though both had the same scope. [RC104](planning/RC104_QUALIFICATION_2026-12-21.md)
separates drift from full validation and preserves invalid-config refusal; focused
source/full CI and native AMD64/ARM64 image acceptance pass. Publication remains
on hold after the original publisher ARM-emulation startup timeout; immutable
reconciliation and matching combined/mirror qualification remain pending. The actual MBP14
validation trigger remains unconfirmed, so no safe retry or customer acceptance is
inferred from that correction.

RC104 also leaves an existing global Cognee installation implicitly enabled when
no explicit entry exists. The owner requires default-off for this and future RCs.
[RC105](planning/RC105_QUALIFICATION_2026-12-21.md) fixes that gap while preserving
explicit opt-ins/outs; all required source/image/native/mirror gates pass and RC105 is published; installed-profile acceptance remains pending.
RC104 tag/image bytes remain immutable; no old-image retry is qualified.

Current limits: Cognee functionality is verified against an authorized mock, not a
live embedding/graph backend. Customer deployment, restore/protection checks and
owner acceptance remain separate. [RC103 qualification](planning/RC103_QUALIFICATION_2026-12-21.md)
records the passed source/publication/native gates and remaining security/owner acceptance limits. Its December 21 dependency audit has zero
High/Critical, four production Moderate and 11 Moderate across the full graph.
Dashboard owns Moderate review during the week of December 21; this is not a complete
security audit. The December 20 maintenance production audit retained 14 Moderate.

## Historical November 16 issue inventory

The following retains its original scope and counts; it is not a current runtime or issue census.

**Last Updated**: November 16, 2026
**Stable Version**: v1.9.9
**Development Track**: 2.0.0 on `main`

## Active Issues

The November 16 audit closed eleven verified completed defects: #196, #197,
#220, #222, #275, #277, #279, #283, #289, #308 and #337. The snapshot has **100**
open issues, all labeled and triaged. This does not establish that every remaining
report is reproduced or fixed. [Progress and evidence](planning/RC98_PROGRESS_2026-11-16.md).

### Dependency audit residuals

Current candidate audit reports 574 dependencies with **10 Moderate**, **zero
High/Critical** and zero Low advisories. Dashboard owns Moderate remediation
before stable 2.0 promotion; dependency categories overlap. The raw audit exits 1,
so this is not a claim of an entirely clean or complete security audit.

### RC98 retained UI and validation gaps

#370 Workflows List select-all and #371 Agents Detail Status still contain
undefined references; retain them as open defects. The candidate's strict frontend
check has 289 diagnostics versus 290 on baseline, with no additional identities.
Green aggregate tests are not proof that these paths work. #216 needs full legacy
POST session-identity route evidence; #331 retains complete wizard criteria.
Historical security scan disposition, installed/provider acceptance and matching
public/private image validation remain separate release gates.

### PDF task-list export layout (#426)

In 2.0 development, exported PDF task lists can repeat checkbox markers and put
labels on separate lines with excessive spacing. Reproduced on main `5fbce719`
and during #421 dependency validation; the pre-render document definitions are
identical, so the update does not introduce this defect. Generated PDFs were
rendered and inspected with network access disabled. Dashboard owns the fix in
[#426](https://github.com/Maximilien-ai/clawmax/issues/426). This limitation is
retained after dependency merges; see the
[November 16 checkpoint](planning/DEPENDABOT_2026-11-16.md).

### Agent chat #223/#227 merged; retained runtime limitations

The [current chat checklist](planning/RC98_CHAT_ACCEPTANCE_2026-11-12.md) records
**574/574** exact-source checks on `09249852`, including real native context
reset/resumption, focused persistence/polling/runtime contracts and four responsive
theme runs. Owner acceptance and final CI are complete; #227 merged as `9ad021b0` and #223 is closed.
Legacy transcript-only archives cannot promise continuation; a runtime mismatch
blocks Continue. Actual external Claude/Droid provider execution is not claimed.
Strict frontend typing retains 290 baseline diagnostics. Same-query CodeQL adds no
findings and removes 47; retained raw findings need Dashboard disposition before
RC98 promotion. This is not a complete security audit or RC readiness claim.

### Prompt-readiness #243/#242 complete

Scoring weighting and both thin Builder dividers are owner-accepted. #242 merged
as `420e35bc` after CI passed; #243 is closed. The scoring-only feedback report is
closed and its thank-you/future-version email was verified sent. Broader #413
panels/sidebar remain open. [Archived evidence](planning/RC98_ACCEPTANCE_2026-11-12.md).

### Scheduler #287/#288 merged; retained release boundaries

The [November 11 scheduler checkpoint](planning/RC98_ACCEPTANCE_2026-11-11.md)
records a 571/571 full local pass, exact-source CI, native cleanup and UI evidence.
Owner accepted the wording; #288 merged as `4d3d686a`, and #287 is closed.
Two Dashboard writers sharing one workspace remain outside its single-process
claim; manually renamed legacy jobs require owner review. Degraded legacy cleanup
is an unresolved operational condition, not proof duplicates stopped. Same-query
local CodeQL adds no findings, while the raw baseline still needs reconciliation
with existing dispositions before RC98. Strict frontend typing retains 291 baseline
diagnostics; no complete security audit or RC readiness is claimed.

### #404 addressed; legacy recovery and rollback limitations retained

The owner accepted #404, PR #417 merged as `0de68dae`, and its linked feedback is
closed as addressed. Existing ambiguous history remains preserved and blocked for
owner recovery, including after conflicting names are removed. New named-channel
writes use `.v2`; older builds cannot read those writes and may show stale legacy
history after rollback. Use full backups and the [recovery guide](guides/RECOVER_CHANNEL_HISTORY.md).
Source completion does not establish an installed-instance upgrade.

### RC95 source preview gates

The [RC95 preview](planning/RC95_PREVIEW_ACCEPTANCE_2026-10-27.md) is available for
local acceptance. The candidate CodeQL aggregate gate reports existing High
CSRF alert #705, also open on main; origin-admission tests pass, but the alert
has not been dismissed. Dashboard owns its disposition before RC95 release.
Client TypeScript retains 291 existing diagnostics with no new diagnostics in
this preview. Four remaining Daniyar PRs require lifecycle evidence before
inclusion; they are not part of the preview or reviewer queue.

### RC91 installed chat compatibility on MBP14

An MBP14 agent chat reported `ERR_PACKAGE_PATH_NOT_EXPORTED` while loading a
captured Codex plugin path. Available evidence suggests a packaged OpenClaw
core/plugin version mismatch, but the exact affected agent's model and a
successful installed-instance repair have not been verified. Preserve volumes
and rollback while CLI/on-prem ownership checks the installed image, core,
plugin, and affected agent, then repeat direct chat, restart, and persistence
acceptance. Local dev chat does not close this installed-instance issue. See
the [active dual-instance gate](planning/DASHBOARD_2_0_DUAL_INSTANCE_GATE_2026-10-12.md).

### Template staging is not public Template execution

PR #212 stages inert, owner-scoped Template topology and offers a localhost-only
no-tool chat path for dev inspection. It does not yet admit the public
server-owned plan/apply/resource lifecycle or a Collector-backed read-only
Workflow run. Do not advertise execution, credential delivery, or production
Template deployment until authority, digest, broker, restart/idempotency, and
cleanup evidence passes. Test10 deployment and acceptance on the next candidate
also remain unrecorded.

### Internal RC development dependency advisory

On October 3, 2026, `npm audit` reported five high severity dependency nodes,
all tracing to one `braces@3.0.3` advisory
([GHSA-vfj7-8cjw-p6xm](https://github.com/advisories/GHSA-vfj7-8cjw-p6xm))
through the Tailwind 3 build toolchain. The production-only audit reported zero
high/critical findings and five moderate findings. No patched npm release of
`braces` was available. Internal RC CI temporarily accepts this exact advisory
only when it remains outside the production dependency graph. On October 18,
2026, npm still published `braces@3.0.3` as latest and offered only a Tailwind
3-to-4 major upgrade as automated remediation. The narrowly scoped exception
therefore expires November 1, 2026 UTC while that migration is evaluated. It
fails on another high/critical finding or an affected production dependency.
Dashboard owns dependency replacement or an upstream fix by that date. This
dependency check is not a complete security audit or customer distribution
approval.

This document lists confirmed product limitations that remain relevant to the
active release tracks. Historical snapshots are kept under
[`archive/`](archive/).

## Runtime And Workflows

### RC85 does not yet establish resolution of Mike's wrong-model report

RC85 preparation addresses configuration validation and policy-denied model saves.
The RC83 report of a different model executing still needs same-agent saved
configuration and redacted runtime evidence. Duplicated chat errors/raw Markdown
also remain unresolved. See the [RC85 gate](planning/RC85_RELEASE_GATE_2026-09-23.md).

### Installed-instance RC82 acceptance remains blocked

Public and combined image checks passed, but MBP14 encountered Podman storage
exhaustion and test10 redeployment selected the wrong cluster. These are CLI
deployment blockers, not evidence of successful runtime upgrades. RC83 isolated
source validation does not clear them. See the
[deployment handoff](planning/RC82_CLI_DEPLOYMENT_HANDOFF_2026-09-22.md).

### Public Template Workflow execution is not yet admitted

The server compiles revision-owned Workflow graphs but the public execution
route deliberately returns `template_runtime_unavailable`. It still needs an
authority-enforced graph executor, correlated results, and settled cancellation.
Passing template application and Group chat does not clear this gate. OpenClaw
`2026.9.5` is the development baseline, not a verified cloud/on-prem rollout.
See [RC81 evidence](planning/RC81_CLI_RC6_CHAT_HANDOFF_2026-09-20.md).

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

The source security review and findings register are complete with no open
Critical/High finding. This does not replace final-candidate image, restart,
cloud/on-prem, and exact-digest evidence.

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
