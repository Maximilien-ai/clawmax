# Backlog

**RC105 promotion hold:** CLI/Web report the actual MBP14 canary refused startup on two full-validation plugin policy/discovery issues. The two causes remain unidentified; recovery to RC102 is reported in progress, not independently verified. No retry or another release before diagnosis. [Source finding](planning/RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md).


**RC103 promotion hold:** the actual MBP14 canary exited before authenticated gateway readiness. Earlier generic native checks do not establish actual-profile acceptance. See the [startup source finding](planning/RC103_STARTUP_REFUSAL_2026-12-21.md). CLI owns the original failure/rollback observation; no blind retry or further promotion is qualified.


## December 21 release follow-through

[RC105 publication](planning/RC105_PUBLICATION_2026-12-22.md) is complete after
all required engineering gates. Next: CLI qualifies MBP14 first, then MBA13; Paid
follows only after separate protection requirements. Do not infer installed-profile
acceptance or fleet rollout. RC103/RC104 identities remain held and preserved.
Stable1.9.12/latest remain unchanged. Carry the reviewed startup/default-off fixes
and mandatory fixtures into every future RC source; normal main backport review
remains separate from this immutable release.

Review remaining Moderate dependencies by December 27 and respond to verified
canary feedback. Main security/fixture PR #466 is CI-green but requires normal
maintainer review; this docs PR depends on its main backport, while RC104 work is
independent. Next week's soft plan is unresolved stability/acceptance follow-up
before expanding scope. Historical inventories below retain their dated counts.

## Historical November 20 priorities: Now, Next and Future

[The complete priority queue](planning/ISSUE_PRIORITIES_2026-11-20.md) applies
exactly one priority and one triage state to every open ticket. Dashboard:
35 High / 58 Medium / 21 Low. Web: 3 High / 11 Medium / 4 Low. Four Web issues
retain `needs-triage` and provisional priorities until their app/owner or
remaining historical scope is clear; the other 128 issues are `triaged`.
Classification does not mean reproduced, implemented or released.

Repeated feedback leads within each tier. Safety, state loss and false success
can interrupt that order; larger new capabilities stay Future. Tomorrow's soft
starting batch is truthful workflow results #438, model admission #437 and child
runtime readiness #439, connected to the six-report delegation/progress issue
#395. Then prioritize first-use #396 (six reports) and artifact discovery #381
(four). Keep changes focused and validate actual workflows before expanding scope.

## November 20 SF feedback intake

[The completed new-report triage](planning/FEEDBACK_TRIAGE_2026-11-20.md)
reviewed all 31 new SF-window reports in the 104-report inventory. Seventeen
reports produced 15 issues: Dashboard #437–449 and Web #56/#57. Nine reports
reuse existing work; three positives, one supported request and four exact
duplicates were closed after replies. One screenshot-only report awaits
clarification. All reporters were thanked before issue creation; all complete
issue-link sets are saved. Notification requests remain separate from delivery.

Dashboard now has 114 open issues (283 total), up from 101 (270 total).
Runtime/model readiness and empty-success workflow results lead the new queue.
HTML previews and shared collaboration are scoped decision work after stability,
not implemented or promised release scope. Web restored the bounded feedback
read path; Dashboard verified it and closed Web #55. Current feature work and
release readiness retain their independent evidence requirements.

## RC98 closeout — November 16

Owner accepted #191/#194; both are merged. #434 Node 24.22.3 and coordinated
#435 React are merged through `6bf0dbf9` after green hosted checks; combined
source and the final release catalog checkpoint each pass 582/582 locally.
[Current progress](planning/RC98_PROGRESS_2026-11-16.md) records the dependency,
issue/feedback and image gates. Do not treat the older maintenance snapshots below
as a current PR inventory.

Eleven completed defects are closed, including #196. #216 remains open for its
complete route evidence; #331 retains complete wizard criteria. #420 requires
owner-assisted provenance for unverifiable older sessions. #418 tracing, #419
consent-bound offline replay, #426 PDF task lists and #433 supported major
migrations remain active. Confirmed #370/#371 UI gaps remain open. Optional or
broader contributor work #192/#228/#229/#292 requires separate validation.

All 52 open feedback reports have issues and saved replies. Close a report only
when every topic is addressed or traced to a canonical duplicate; reporter email
receipts remain separate from GitHub comments and queued notifications.

## November 14 dependency maintenance checkpoint

#227 is accepted and merged as `9ad021b0`; #223 is closed. Final CI passed and
exact chat product source `09249852` passed **574/574** local checks. No repeat
owner acceptance is needed. [Archived chat evidence](planning/RC98_CHAT_ACCEPTANCE_2026-11-12.md).

The first dependency batch has **#294 merged `2f62920a`** and **#297 merged
`5ebca2ad`**, and **#295 merged `4e4c11ef`**, all after green checks.
CI now uses [affected-path scope](CI_TEST_SCOPE.md): workflow/docs changes run
focused contracts and the unchanged audit; application/dependency/runtime/shared
or unknown changes and releases keep full validation. #297's required job took
33 seconds. No branch-protection checks were bypassed.

#300 (Archiver types) merged as `2337cd96`, and #299 (dev launcher) merged as
`4dffd39c`, after required CI and CodeQL passed. #301 (c8 coverage) merged as
`513349eb` after full required CI and CodeQL. Its five coverage contracts pass
on v11/v12. #303 (dotenv and live chat test repair) merged as `cbd1ee68` after
577/577 local integration/validation/coverage checks and required CI/CodeQL.
#302 (react-markdown) merged as `2979a628` after required CI/CodeQL passed and
the owner merged it. Eight rendering tests and eight browser cases pass on both
versions; strict frontend typing retains 290 baseline diagnostics with none added.
#384 merged as `d9d87c50` after **581/581** final local checks with byte-identical
operator registry, Linux runtime/build validation and green required CI/CodeQL.
#298 merged as `a9626631` after **582/582**, browser/PDF checks and green CI/CodeQL;
main and dependencies are synchronized. The thirteen compatible updates retain
the existing OpenTelemetry family; #418 tracks a supported migration.

#296 merged as `703d65eb` after eight bundle cases passed on macOS and both Linux
architectures, with green required CI/CodeQL. The package's patched transport audits
clean; new unbound offline replay remains disabled until #419 is addressed. No
Dependabot PRs remain. Six older product PRs remain; current work is
[#191 compatible-provider defaults](planning/PR191_ACCEPTANCE_2026-11-14.md), with
full Dashboard validation and a minimal external-provider check before RC use.
No additional owner acceptance is required for these test/dependency changes.
[Maintenance checklist and remaining queue](planning/DEPENDABOT_2026-11-14.md).

Initial triage is complete for **107 starting open issues**: primary type, area
and reported-impact priority, preserving existing labels. Dependabot automation
#273 is verified/closed, leaving **106 open and zero unlabelled**. There are 54
open feedback-labelled issues; no new provenance was inferred.
[Full triage table](planning/ISSUE_TRIAGE_2026-11-13.md). Current-source verification,
proven duplicate/already-fixed closures and per-topic reporter replies remain open
work. Last feedback audit: 73 reports, 52 open / 21 closed, all open linked; this
is not a new live intake audit. Scoring #243 is closed/notified; #413 remains partly
open. Stable remains v1.9.9; RC98 has not been cut. All release engineering and
installed/provider gates remain in the maintenance checklist.

The following dated checkpoints retain their original evidence and statuses.

## November 10 current acceptance checkpoint

Merged main is `da30720f`, including #385/#386/#349/#347/#341/#340. The earlier
seven feedback fixes, membership keyboard behavior, editing from Details and
dark-mode follow-up are owner-accepted; no repeat manual checks are needed.
PR #340 CI passed in about 23 minutes.

Candidate **`c938a49f`** fixes #404 channel history/recipient/session/browser
isolation and preserves ambiguous older histories for owner recovery. Exact-source
full integration/validation/coverage passed **570/570**, zero failures, in 11.7
minutes: 83.83% statements/lines, 81.48% branches, 92.11% functions. Required
storage/routing tests and four theme/viewport browser runs passed. Strict frontend
TypeScript retains its 291-diagnostic baseline with no new patterns.

Dev: **http://localhost:5180**, **`2.0.0-dev.c938a49f`**, workspace **RC98 Isolation
Acceptance**. The [current owner checklist](planning/RC98_ACCEPTANCE_2026-11-10.md)
records both human judgments accepted November 11: navigation clarity between
seeded chats and clarity of the legacy recovery notice. No owner checks remain.
[PR #417](https://github.com/Maximilien-ai/clawmax/pull/417) has security follow-ups
`50d180bb`/`602347c5`: paths, log formats, recipient iteration and stronger tests.
CodeQL analysis and aggregate gates passed on `602347c5`, zero open PR-ref alerts;
the production/test CSRF false positives have explicit HTTP/contract evidence.
Storage has 15 scenarios; security tests pass 133 HTTP and 103 contract assertions.
Current-head CI and the final full local rerun remain to verify. #404 and its
feedback stay open until the reviewed merge. No repeat owner acceptance is needed.
[Implementation evidence](planning/MESSAGE_ISOLATION_404_2026-11-10.md) and
[recovery/rollback guidance](guides/RECOVER_CHANNEL_HISTORY.md) preserve the boundary.

The pending chat audit found #339/#343 already implemented in `116db34b`; both
PRs were closed as superseded after four browser scenarios. #333 was closed with
evidence and a feedback reply. Actual incremental streaming (#225/#229) remains
separate. After #404, assess scheduler reliability #288 against current source
before implementing. RC98 has not been cut. CI/security, other concrete engineering
follow-ups, later feedback arrivals/delivery and matching public/private images
remain separate gates in the current checklist.

## November 8 historical acceptance and feedback checkpoint

Use the [current owner checklist and RC98 gates](planning/RC98_ACCEPTANCE_2026-11-08.md).
Budget #376/#377/#378 is ready at http://localhost:5180/templates,
`2.0.0-dev.5e273269`. Source is committed/pushed on
`fix/workspace-budget-persistence`; no new PR was created or merged.
Owner accepted all three on November 8 with `accept #376/#377/#378 merge and
give me next batch`. The existing #386 will be used for the authorized merge;
no new PR is needed. Merge and submitter-notification receipts remain separate.
Both desktop/mobile budget browser checks passed on this exact dev snapshot.
Real mobile creation/retry persisted zero without duplicate creation; a failed
budget read followed by rename preserved 42/enforcement off. Server types,
lint, build, client helper tests, 8 server budget cases and 8 dialog audit
assertions pass. The owner's first full run on `50ca52b7` passed 560/561 checks;
the sole Dashboard env failure read a local system key in a non-hermetic test.
`96292200` replaces that setup with isolated cold-start fixtures (35 cases),
restores required-CI coverage and reports failure diagnostics. `1f1f46a7` adds
a distinct budget-loading check: 12 parse/save cases and 19 load cases, with
corrected case-count labels. **The exact owner command rerun on `5e273269`
passed 562/562, zero failures**, including live agent/workflow integration.
Coverage: statements/lines 83.54%, branches 81.31%, functions 91.93%; observed
duration ~10.2 minutes. Log: `/private/tmp/clawmax-rc98-full-rerun-5e273269.log`.
The headline total counts suite/API checks, not each nested case/assertion.
Desktop/mobile UI and API identities were verified after restarting the dev.
Strict frontend types remain a baseline gate: 291 diagnostics
on both main and this branch, with identical lines. No new remote candidate CI
has run: the existing CI workflow does not run on this saved non-PR branch.

All four prior owner-accepted fixes (#351/#355/#367/#375) are merged in #385.
Their central feedback reports were read, answered and closed as addressed on
November 8 after Management login was repaired. Four email notifications are
queued/pending in the service digest when requested; a fresh #351 receipt
confirms its resolution email was sent at 14:05:17Z. Verify other deliveries
separately. Replies thank
submitters and state inclusion in a future ClawMax version, not a live upgrade.

Owner clarified feedback scope: **all feedback, regardless of event/date**.
Authenticated full-page/all-archive baseline is 73 reports (72 open/1 closed),
including 58 Dashboard, 8 Web and 7 Unassigned. Reconcile each report's complete
scope; reuse existing issues and create missing issues. Close supported fixes,
duplicates with canonical links, and acknowledged positives; retain concrete
unresolved work. Central Management remains the ownership/link source of truth.
Web/CLI-owned implementation requires its owning team's evidence/coordination.
Final authenticated all-page audit: **16 closed, 57 open**; 15 closures this pass
(4 accepted Dashboard fixes, 5 positives, 1 verified supported request, 3
duplicates and 2 Web-owned verified fixes). Created 35 scoped issues for 26
unlinked reports (Dashboard #387–416, Web/intake #37–41); existing #243 reused.
**Zero open reports lack issue links or replies; all expected multi-topic links
are present.** These issues track future work, not implemented RC98 scope.
Web/CLI #42 records keychain refresh/OAuth throttling seen during bulk updates;
controlled sequential retries completed the reconciliation and the one failed
notification request was retried. Recent email receipts remain asynchronous.

Evening soft scope: #349 → #347 → #341, after required review and current checks.
Their rebased test checks passed; #242, #298 and #384 failed full CI and remain
on hold. Twenty-six PRs remain open in the November 8 snapshot. RC98 is not cut;
acceptance, exact-source full gates, runtime/persistence and matching public/private
image validation remain separate requirements. Older counts/statuses below are
historical checkpoints, superseded by this section and the current checklist.

## November 7 PR rebase checkpoint and merge order

Rebased against merged main `ed02d56b816aa502d21691e1d35cb8aaf0e5b48a`
(#346 and #385 included). Fifteen existing PR heads were pushed with explicit
force-with-lease protection: #347, #349, #341, #242, #294, #297, #295, #384,
#296, #300, #301, #299, #303, #302, #298. #341 was retargeted from the old RC95
integration branch to main so normal CI runs. No PRs were created or merged.

Review/merge only after fresh CI and required review, in this order:

1. #349 — workflow secret redaction (rebased focused regression: 8 cases passed).
2. #242 — readiness score cap (rebased focused regression: 13 tests passed).
3. #347 — membership dialog keyboard behavior.
4. #341 — edit agent configuration from Details.
5. Separate tooling/dependency review: #384, #294, #297, #295, #296, then #298,
   #300, #301, #299, #303, #302. These are not automatically RC98 scope.

The first four touch independent production files. The package-update PRs
share package.json/package-lock.json; merge those serially and refresh/rebase
the next one after each merge. Apply the same pause/rebase/CI rule whenever a
previous merge changes the next PR's files. Old green checks are superseded.
Fresh CI typically takes ~40 minutes and may queue during this batch.

Unchanged pending conflict resolution: #340, #339, #343, #288, #191, #194,
#227, #228, #229, #292, #192. Do not merge these yet. Resolve/review focused
stability work before the larger runtime/streaming/export proposals; #192 also
needs the explicit consent/privacy boundary review. No conflict was resolved
by dropping either side. Detailed old/new SHAs, conflict paths and logs are in
`/private/tmp/clawmax-pr-rebase-20261107/report.json`.

## November 5 feedback: first acceptance batch

Inventory: [Web's reviewed 58-report backlog](https://github.com/Maximilien-ai/clawmax-ai/blob/a21b1eb86accba99a7757ee4aafbbe9dd546ca94/docs/operations/DASHBOARD_FEEDBACK_BACKLOG_2026-11-05.md).
These are reports, including two positive experiences, rather than 58 verified
current defects. Reproduce against identified current source/runtime, reuse
existing issues, and keep ownership/links in central Management Feedback.

- [x] **Engineering verified: #351 — Create Document preserves existing content.** Feedback-ID:
  `07250751-0985-4571-bd29-157a1f0f7b29`. Source fix `9c7a16db` on
  `fix/feedback-351-document-create`: atomic create-only write, HTTP 409 on
  conflict, retained path/content, ordinary Save preserved. Local docs routes
  (12 checks after validation/history follow-up), workspace document entries (3), frontend/server TypeScript and
  root lint passed, along with HTTP path-boundary checks (7). Desktop/mobile
  browser checks at 1440/390px passed for conflicts, retained drafts, failed
  storage and renamed retries; screenshots visually reviewed. Regression
  follow-up `01f7dbd2`; [draft PR #385](https://github.com/Maximilien-ai/clawmax/pull/385).
  Follow-up `0731c507` uses the shared mobile dialog and symlink-refusing path
  resolver; two worker threads verify a real concurrent create. Follow-up
  `74d57202` shares Create/Save validation and Git history; `a210742a` hardens
  write paths and replaces backtracking group-parser scans. Latest remote
  gates are recorded below; do not infer readiness from an older green run.
- [x] **Engineering verified: #355 — unsaved edits survive navigation.** Feedback-ID:
  `4f713580-97b7-406c-8acc-60d6594df325`. Source `77102031` retains independent
  in-memory document drafts, restores them on return, and warns before closing
  or reloading a tab with unsaved work. Desktop/mobile checks at 1440/390px
  prove file/page navigation, failed Save retention, persisted successful Save,
  Cancel isolation, and a late Save preserving newer edits and another file.
  Screenshots visually reviewed. These drafts are not durable after closing
  the tab; Save persists them to the workspace.
- [x] **Owner accepted #351/#355** with the explicit reply `accept #351/#355`.
  Together with the earlier #367/#375 acceptance, all four fixes in this batch
  now have owner sign-off. Remaining CI/mobile, merge/release and notification
  work is engineering-owned; there are no pending owner checks for this batch.
  Original acceptance flow: open [local Documents](http://localhost:5180/docs),
  version `2.0.0-dev.226a33d9` (close onboarding if shown). The disposable
  workspace contains `ORG/acceptance/A.md` and `B.md`.
  1. Use + New with path `acceptance/A.md` and different content. Expect a
     conflict and retained draft; cancel and verify A still contains `ORIGINAL_A`.
  2. Edit A without saving, switch to B and back. Expect the draft restored.
  3. Save A and reload. Expect the saved edit. Reply `accept #351 and #355`,
     or name the issue and failing step; either issue can be accepted separately.
- [x] **Engineering verified: #367 — workflow export/import preserves dependencies and type.**
  Feedback-ID `a06abc9f-a665-4d03-aff3-75db96869892`; commit `0af7b992`.
  Explicit empty dependencies round-trip. Import rejects unresolved upstream IDs
  before creating a workflow and explains how to resolve them; it never silently
  converts a dependent workflow into an independent one. 83 library and 25 route
  checks passed, plus frontend/server TypeScript.
- [x] **Engineering verified in preview: #375 — editor preserves every output.**
  Feedback-ID `a9649a5a-66ef-47ba-a6e5-f67d6e09ac3d`; commit `226a33d9`.
  Zero/one/multiple outputs survive unchanged saves; editing the primary retains
  additional types and metadata. Extra outputs are visible, and disabling the
  setting explicitly warns that all outputs are removed. Desktop/mobile browser
  checks passed, including failed-save retention/retry. Lint/typecheck passed.
  These browser passes were on the source preview against the real isolated API.
  The final packaged-URL rerun passed desktop but timed out locating mobile search;
  repeat that final mobile navigation check after the pre-flight timebox. Do not
  treat the final snapshot's mobile rerun as green. Live export/import passed.
- [x] **Owner accepted #367/#375** on `2.0.0-dev.226a33d9` with the explicit
  reply `accept #367/#375`. Scope: workflow dependency/type round-trip and
  preservation of additional output definitions. The outstanding final mobile
  rerun remains engineering-owned; this acceptance does not waive it.
  Original acceptance flow: at local Workflows, open
  `Flight acceptance child`, Edit and change the primary output label. Save and
  reopen: Details/Data must remain. Export and import its WORKFLOW.md in this
  workspace: the imported copy must keep its parent dependency and conditional
  type. Fixtures are disabled/manual; do not run them. Reply `accept #367/#375`
  or the failing step. Final snapshot is `2.0.0-dev.226a33d9`; latest CI is pending.
  Latest observed head `82189f44`: CodeQL passed; full test run
  [42371527591](https://github.com/Maximilien-ai/clawmax/actions/runs/42371527591)
  is still running. Merge/release, report closure and emails remain separate.
- [ ] **Next: #376–378 — workspace budget persistence.** Private report context
  still needs authenticated review; investigate reported group-message isolation early.
  Draft checkpoint on `fix/workspace-budget-persistence`: Create/Overwrite now
  reuse the zero-preserving budget helper, check budget-write failures, retain
  the created workspace ID for budget-only retries, and defer success notification
  until configuration is saved. The form uses the shared mobile dialog. The
  accepted dev snapshot is unchanged. This is not owner-ready: run creation,
  overwrite, transport/HTTP failure, retry-without-duplicate and desktop/mobile
  browser checks; implement #377's failed-read/metadata-only-save protection.
  TypeScript, lint, budget helper tests (8 assertions) and mobile dialog audit
  (8 assertions) passed before push. CI is expected to take about 40 minutes.
  This branch builds on #385; do not merge the budget draft before that base.
  CI currently runs only for PRs targeting main, so the draft temporarily targets
  main and includes its base commits; rebase it after #385 merges.

Current product source: `226a33d931118ca592f45a2f29b842867c0b1633`.
The original document checkpoint `fa70ac39` passed full CI and CodeQL. The
workflow additions passed 83 library checks, 25 route checks, lint/typechecks
and desktop/mobile preview browser checks. Live export/import on this exact
snapshot preserved dependencies, type and all outputs; unresolved imports were
rejected without creating a workflow. Its latest full CI remains pending at
[PR head checks](https://github.com/Maximilien-ai/clawmax/pull/385/checks).
Owner: Dashboard; remaining gate deadline: before PR #385 merge or RC98 cut.
The prior full test run took about 40 minutes;
check near halfway and expected completion plus one minute.
The document source passed 24 focused cases (12 docs, 9 parser/agent, 3 Git/path),
root lint and frontend/server TypeScript. The refreshed exact committed snapshot
also passed both browser scripts at 1440/390px with normal browser origins.
API/UI version and workspace identity match.
Local dev root:
`/private/var/folders/nv/8pltgq7960988zh0m43w7vf80000gn/T/clawmax-local-dev-bq7ZPP`.
Restart with `./SYSTEM/local-dev.sh --root` followed by that path to retain data.
Owner acceptance, merge/release inclusion and submitter notifications remain pending.

For every item, record source/CI, local verification, deployment and owner
acceptance separately. After verification and owner acceptance, email the
submitter (who may not be a customer): thank them, describe the resolved behavior,
and say it is addressed in a future version of ClawMax. Record delivery separately;
do not claim a release is live. Preserve all existing issue links, include full
Feedback-IDs in GitHub traceability, and keep private descriptions/screenshots
out of public issues. Customer communication and report closure are separate
operations. After this feedback pass, review remaining open PRs and issues.
The local Management CLI currently requires `clawmax-ai auth login`; replies,
email delivery and central link updates remain pending authenticated access.

Prepared email wording after acceptance (not sent):

- #351: Thank you for reporting the document creation issue. We have fixed the
  overwrite behavior so an existing document is preserved when its name is
  reused. This fix will be included in a future version of ClawMax.
- #355: Thank you for reporting the unsaved document edits issue. We have fixed
  document switching so your unsaved edits are restored when you return. This
  fix will be included in a future version of ClawMax.
- #367: Thank you for reporting the workflow export issue. We have fixed the
  export/import flow to preserve dependencies and workflow type. This fix will
  be included in a future version of ClawMax.
- #375: Thank you for reporting the workflow output issue. We have fixed editor
  saves to preserve additional output definitions. This fix will be included
  in a future version of ClawMax.

## RC98 readiness and pending PR inventory

Latest published test tag: `v2.0.0-test-rc97`. RC98 has not been cut in this pass.
The reviewed November 5 inventory has 58 Dashboard reports: two source fixes in
  the original document batch; the pre-flight workflow batch adds two more,
  leaving 54 awaiting review/disposition, including two positive
reports. Of the original inventory, 32 reports already had issue links and 26
needed triage, including those positives. These counts describe that handoff;
current private feedback state still requires authenticated Management access.
No source feedback was closed or emailed in this pass.

GitHub currently reports **28 open PRs and 92 open issues**. Open issues include
older implementation/reconciliation work and are not 92 verified current bugs.
The PR snapshot breaks down as follows; checks on older branches need fresh
review against current main.

| Last recorded test status | Count | PRs |
|---|---:|---|
| Running | 1 | #385 (this document batch) |
| Failing | 5 | #191, #242, #292, #298, #384 |
| No checks reported | 3 | #192, #228, #341 |
| Passing test check | 19 | #194, #227, #229, #288, #294, #295, #296, #297, #299, #300, #301, #302, #303, #339, #340, #343, #346, #347, #349 |

Separate merge-state counts (overlapping test statuses): six conflicts
(#228, #229, #288, #339, #340, #343); ten behind main (#227, #294–297,
#299–303). Eleven PRs are dependency/tooling updates (#294–303,
plus #384); the other 17 include product fixes, older runtime changes and #385.
The failing PRs concern OpenAI-compatible defaults (#191), readiness scores
(#242), OpenCode runtime support (#292), grouped packages (#298), and Node (#384).

Suggested next 48-hour sequence; scope remains subject to new evidence:

1. Finish #385's exact-source remote gates and owner check; merge only after
   acceptance, then authenticate Management and send each prepared reply.
2. Batch workflow preservation (#367/#375), then workspace budget persistence
   (#376–378). Reproduce each before fixing; combine only the owner's short
   acceptance flow. Score-over-100 reports have existing #243/#242 to reuse
   after private context/reproduction review. Investigate group-message isolation early.
3. Audit pending PRs for overlap/shipped work and fresh CI. Prioritize secret
   redaction #349 and focused stability fixes #346/#347/#341; resolve conflicts
   and failures separately. Review broader runtime/streaming/export features
   for explicit deferral rather than assuming all 28 belong in RC98. Keep
   source-dev restart/config preservation #317 in the active risk review.
4. Before choosing RC98: full integration, validation and coverage; identified
   current-source chat/group/workflow/restart/persistence evidence; explicit
   disposition of remaining material failures. Engineering owns these checks.
5. Cut the bounded candidate with exact `CLAWMAX_VERSION` in the local source
   `.env`, restart and verify visible/API identity. Build matching public then
   combined images from the same candidate/tag; verify amd64/arm64, registry
   smoke, version, discovery, source boundary and restart persistence.
6. Owner tests only remaining human/external acceptance: a short installed
   chat → group → workflow → restart flow on identified local/cloud targets.
   CLI/Web retain deployment authority for their environments. Record source,
   image, deployment and owner acceptance separately.

The owner queue currently contains only the three-step document check above.
Workflow/budget and RC98 runtime checks are planned, not ready-for-acceptance
claims. Engineering should finish and record their automated checks first.

## Earlier active backlog

- [ ] **Explicit model repair in Doctor** — When a runtime rejects an agent's
  model, offer the workspace new-agent default and a manual model picker. Show
  the proposed primary/backup changes, validate runtime support, require Apply,
  and retain repair evidence. Never silently change existing agents. RC95 now
  preserves the creation default and provides an unsupported-model warning/link;
  one-click repair remains future work.
- [ ] **RC95 preview acceptance and remaining PRs** — Dashboard: complete the
  [twelve focused reviewer checks and engineering gates](planning/RC95_PREVIEW_ACCEPTANCE_2026-10-27.md),
  resolve/disposition CodeQL alert #705 before RC95 release, and obtain lifecycle
  evidence for Daniyar PRs #227, #228, #229 and #288 before adding them.

- [ ] **RC93 residual CodeQL triage** — Dashboard: alert 579's session-key
  collision is fixed in `6faee7a7`; assess the six remaining command/path
  findings from RC92 PR #236, including CLI option parsing and local transcript
  symlinks. Keep RC93 images internal until this review supports a bounded
  disposition. See the
  [dated triage](planning/RC93_CODEQL_TRIAGE_2026-10-21.md).

- [ ] **RC89 development dependency advisory** — Dashboard: replace or update
  the Tailwind 3 `braces@3.0.3` chain when a maintained fix is available,
  remove the exact internal-RC audit exception, and verify full and production
  audits by October 17, 2026 UTC. Keep customer distribution gated on review.

> Last updated: October 21, 2026
> Completed and verified work is archived into [CHANGELOG.md](../../CHANGELOG.md) and historical notes under `SYSTEM/docs/**/archive/`.

## Current Priority: Dashboard 2.0 on MBP14 and test10

Use the [active dual-instance acceptance gate](planning/DASHBOARD_2_0_DUAL_INSTANCE_GATE_2026-10-12.md). The next candidate is not ready merely because PR #212 or source CI is green.

- [ ] Close [PR #212](https://github.com/Maximilien-ai/clawmax/pull/212) after required CI/review, keeping owner-scoped staging and dev-only no-tool chat distinct from production Template execution. Record the merge SHA.
- [ ] Obtain the user's complete post-#212 local integration/validation/coverage result; select and identify the next candidate only after source and runtime issues are resolved.
- [ ] Diagnose and repair MBP14's installed RC91 Codex plugin-path chat failure with CLI/on-prem ownership; verify the exact affected agent, core/plugin versions, direct chat, restart, and preserved state.
- [ ] Inventory test10's installed image/runtime and run the same identified next candidate through cloud chat, Group chat, Workflow, restart, and persistence acceptance.
- [ ] Validate matching public and private candidate images on amd64/arm64, including smoke, packaged identity, plugin discovery, digests, and the actual registry pull path for both targets.
- [ ] Finish the public, server-owned Template plan/apply/resource lifecycle and prove one authority-bound, read-only Collector Workflow run with idempotent restart and exact cleanup. The inert topology in PR #212 is a useful staging milestone, not completion of this item.

## Earlier RC89 Mini Sprint: Carried-Forward Detail

### RC89 blockers — stability, complete search, and installed-instance recovery

This section preserves earlier unresolved work; the dual-instance gate above is
the current priority. Older incomplete checks are not a claim that RC89 is ready.
Execution plan: [September 29–30 stabilization](planning/RC89_STABILIZATION_2026-09-29.md).

- [ ] **Clear Personal workspace without deleting it** — source implementation
  pushed (`d8c1145c`, `e39ef8b5`, `bc81b8e0`, `90b9adf5`); full/live acceptance pending.
  Two confirmations, scoped inventory, runtime cleanup, durable failure/retry and
  workspace identity preservation are implemented. An owned runtime-only keeper
  now supports clearing the final Personal agent on explicit keyed rosters.
  Shared-credential owners and legacy/ambiguous ownership still refuse cleanup.
  Native validation is blocked by missing dependencies in the local pinned
  OpenClaw cache; repair it before full/native acceptance. Credential relocation
  remains separate work, not implicitly authorized by keeper creation.
  Acceptance: [Personal workspace clearing](planning/PERSONAL_WORKSPACE_CLEAR_ACCEPTANCE.md).
  Current ordinary deletion only unregisters a workspace despite its permanent
  content-deletion warning; do not reuse that handler as a successful clear.

- [ ] **P0: Template apply split-state and persisted redaction sentinel** — CLI
  repaired MBP14's nine-agent apply, but the product defect remains. Prevent
  presentation/redacted config from entering authored config; journal filesystem
  and native-registration mutations before execution; reconcile ambiguous commits
  and exact owned rollback after failures/restarts. Never delete workspace files
  while leaving committed registrations behind. Require clean and upgraded RC87
  fixtures, scoped config fallback, bounded UI errors, and restart/idempotency tests.
  See the stabilization plan's September 29 late handoff and acceptance gates.
- [ ] **Dev responsiveness and BYOK save** — remove synchronous runtime probes
  from request-critical paths; decouple credential save from catalog discovery;
  bound requests and show pending/failure states. Diagnose gateway heap growth
  without discarding sessions or masking it by merely raising memory limits.
- [ ] **Rotated credentials** — verify effective Resend/Opik source precedence
  and current protected-store revision, reload affected consumers, verify bounded
  provider acceptance, and coordinate revocation. Never inspect/log raw values.
  Metering failures must show unavailable/stale, not authoritative zero usage.
- [ ] **Local-model admission and gateway recovery** — coordinate CLI's handoff:
  budget complete prompts/tools/history/reserve before dispatch, avoid unchanged
  oversized retries, persist terminal states, serialize drain/lease-aware recovery,
  and refresh readiness after recovery. Do not start competing gateways.
- [ ] **Agent Skills defaults to Available** — agent-origin navigation opens
  Available, while explicit Assigned navigation remains usable; test agent switches,
  deep links, empty/error states, and mobile.
- [ ] **Complete live workspace search (MUST before RC89)** — authorized workspace
  names, agents, workflows, groups, communities, skills, templates, and public host
  plugin objects. Progressive independent results, complete pagination, explicit
  source errors, stale-response fencing across workspace switches, correct links.
- [ ] **Responsive search trigger** — full Search + Ctrl/Cmd+K when the header has
  room; accessible loupe-only when constrained. Verify desktop/mobile, long workspace
  names, zoom, keyboard opening, focus restoration, and no header overflow.
- [ ] **Installed 2.0 RC recovery: Mike on-prem and owner's Mac mini** — separate
  evidence/targets, exact image/runtime/architecture, preserved volumes, rollback,
  upgrade, restart, chat, skills, workflow/history/brief and metering acceptance.
  Keep MBP14 evidence separate; its recovery does not validate those targets.
- [ ] **Joint CLI operations acceptance** — Maximilien-AI and AuctionsMax-AI:
  validate/plan/apply/inspect/retry/cleanup, supported skill/auth flow, Agent and
  Group chat, manual/scheduled workflows, briefs/reporting, persistence, and exact
  cleanup in isolated workspaces. Freeze scope to stability, simpler interactions,
  consistent status, and execution latency before RC89 image gates.
  September 30 CLI reply: approved pre-created fixtures support Agent/Group chat
  and Workflow execution; exact workspace cleanup and public Template lifecycle
  contracts remain blockers. Dashboard process observation is implemented in
  `7b8347d2` ([contract](planning/INSTANCE_RUNTIME_OBSERVATION_V1.md)); CLI
  consumption and real single-target restart acceptance are still pending.

- [ ] **RC86 on-prem offline upgrade recovery** — implement the versioned
  Dashboard backup/verify/restore contract, using OpenClaw's verified native
  archive for sessions/auth/SQLite and a separate inventory for Dashboard-owned
  data. Restore and migrate only into an empty candidate volume; never touch
  the original. Gate release on the private M4 RC57→RC85 fixture, locked and
  interrupted operations, insufficient space, preserved state, and rollback.
  See [offline upgrade recovery design](planning/ONPREM_OFFLINE_UPGRADE_RECOVERY.md).

- [ ] **RC85 release gate** — complete clean integration/validation with at least
  77% branch coverage, publish and validate matching public/combined images,
  then obtain Mike's installed-instance acceptance. Keep unresolved reports
  explicit in the [release gate](planning/RC85_RELEASE_GATE_2026-09-23.md).

- [ ] **Next RC after RC83: bulk agent budget limits (testing priority)** —
  let an operator select multiple agents on the Agents page and apply the same
  budget limit in one action. Team testing currently requires editing each
  agent individually. Show the selected count and proposed limit before
  applying. Make the current workspace budget explicit (including unset or
  unlimited state), and show each selected agent's current budget limit and
  current spend when available so the operator can make an informed decision.
  Label the spending period and data freshness; distinguish unavailable or
  stale spend from zero. Show workspace spend/remaining budget when available
  and explain the relationship between workspace and per-agent limits without
  implying that per-agent limits reserve or add funds to the workspace budget.
  Preserve unselected agents, support clearing selected limits,
  and report per-agent success/failure with retry of failed updates. Reuse
  existing per-agent budget semantics and authorization; do not introduce a
  pooled team budget. Cover input validation, mixed existing limits, partial
  failure, persistence, budget/spend context, missing/stale data, and
  desktop/mobile selection flows. Keep this out of
  RC83's validation-and-coverage scope.

- [ ] **RC83 coverage and image gate** — verify at least 75% branch coverage
  with the complete integration/validation suite, then build and validate public
  and matching combined candidates. Keep installed-instance acceptance separate
  from image publication. [Current evidence](planning/RC83_COVERAGE_AND_RUNTIME_2026-09-22.md).

- [ ] **Remaining Template runtime and deployment acceptance** — finish authority-enforced Template
  Workflow graph execution, correlated results and settled cancellation on
  OpenClaw `2026.9.5`; run complete integration/validation/coverage, then public
  and matching combined images, followed by MBP14 and test10 acceptance.
  Native source-build template apply/cleanup and agent/Group chat passed;
  keep schedules disabled and tester distribution on hold. Evidence:
  [RC81 acceptance](planning/RC81_CLI_RC6_CHAT_HANDOFF_2026-09-20.md).

- [ ] **AI Builder, agent channels, and branch coverage** — strengthen explicit
  AI Create behavior first, then implement Telegram, Discord, and Slack Socket
  Mode in ascending complexity behind a shared OpenClaw connection/binding
  contract. Target two engineering days with a third day reserved for
  sequential release spillover and external-provider evidence; publish a
  separate candidate after AI Builder and each channel, and reach at least
  71.2% branch coverage. RC51 is the focused usability/reliability follow-up:
  promote Channels into every primary agent menu, expose all released channels
  during manual and AI-assisted agent creation, and repair the LM Studio model
  authorization regression reported in issue #189. Plan:
  [MINI_SPRINT_AI_BUILDER_CHANNELS_COVERAGE_2026-08-31.md](planning/MINI_SPRINT_AI_BUILDER_CHANNELS_COVERAGE_2026-08-31.md).

## Future RC — OpenClaw follow-up (after today's stabilization)

Explicitly deferred: do not change today's pinned OpenClaw runtime or interrupt
the current integration/validation/coverage run for this work.

- [ ] **Follow up upstream reports** — check the previously submitted OpenClaw
  issue and fix, starting with the recorded [issue #152047](https://github.com/openclaw/openclaw/issues/152047)
  and [PR #152052](https://github.com/openclaw/openclaw/pull/152052), and correlate
  any later reports from the CLI handoffs. Record actual merge/release status;
  submission alone is not evidence that a released version contains the fix.
- [ ] **Evaluate newer runtime releases** — review release notes and known
  regressions against our current pin. Identify a candidate with evidence of
  improved stability; newer alone does not mean more stable. Prioritize credible
  upstream hints that address issues we actually experienced: gateway heap growth,
  oversized local-model requests/retries, drain/lease/watchdog races, config hot
  reload/cron recovery, redaction placeholders, and partial native registration.
  Map each claimed fix to its issue/PR, released version, and our reproducer;
  treat release-note hints as reasons to test, not proof of resolution.
- [ ] **Run an isolated upgrade qualification for a later RC** — test preserved
  state/schema compatibility, restore/rollback, plugin loading, template apply and
  recovery, Agent/Group chat, workflows, local-model limits, gateway memory/restart
  behavior, and CLI compatibility. Run full integration/validation/coverage and
  cloud/on-prem acceptance before proposing a pin change. Retire compatibility
  patches only after the upstream fix is verified in the candidate.

## Release Tracks

- [ ] **System → OpenClaw Plugins — installed inventory and enable/disable controls**
  — requested after missing external plugins blocked native gateway startup.
  Keep this distinct from the existing ClawMax product-plugin manager.
  - Show installed versions/source, configured-but-missing plugins, enabled,
    loaded, failed, and permission-review-required states. Show discovery scope
    warnings rather than presenting partial discovery as a complete inventory.
  - Initial scope is listing installed runtime plugins and enabling/disabling
    them where OpenClaw supports it. Restrict changes to administrators, disclose
    capabilities before required consent, confirm disruptive disable operations,
    and preserve exact prior selection for recovery.
  - Show action progress, actionable errors, persistent enable/disable history,
    restart requirements, and independently verified gateway readiness.
    Gateway unavailability must not hide inventory or supported controls.
  - Defer browsing/adding, installing, and updating plugins to a later phase;
    those will require verified sources, compatible pinned versions, explicit
    capability review, and backup/rollback evidence.
  - Installation is not OAuth sign-in, permission to read existing conversations,
    join meetings, or consent to transcript export. Preserve per-user data-egress
    controls, protect secrets, and keep recurring schedules disabled by default.
  - Verify administrator authorization, unsupported toggles, denied/revoked consent,
    failed enable/disable, restart recovery, and unrelated-resource
    preservation on cloud and on-prem; audit desktop/mobile presentation.
  - Prioritize missing-plugin diagnosis within stability work; do not
    hold the immediate native repair for this new UI or promise a release slot
    before the runtime acceptance gates are met.

- [ ] **RC81 — audit and expand ready-to-apply business templates (after stability)**
  — begin after the [RC80 cloud/on-prem stability gate](planning/RC80_STABILITY_AND_TEMPLATE_GATE_2026-09-18.md)
  passes; do not divert RC80 from runtime reliability.
  - Audit the complete existing Agent, Team, and Company template catalog:
    inventory, streamline instructions, remove stale assumptions and duplication,
    repair dependencies/references, and verify each retained template applies
    without editing its definition or prompts. Record fixes and application
    evidence per template; do not silently discard existing catalog entries.
  - Convert the existing **GTM agent** into a reusable Agent template, removing
    instance/customer-specific state, credentials, and conversation history.
    Identify and add a few complementary Agent templates based on audit gaps.
  - Add **at least five Team templates**. Proposed starters: marketing/GTM,
    sales/customer success, service operations/dispatch, finance/accounting,
    and consulting/project delivery.
  - Add **at least five complete small-to-medium-business Company templates**.
    Proposed examples: Shopify-style e-commerce retailer, HVAC service company,
    plumbing service company, solo consulting practice, and small consulting
    agency. Each should include appropriately sized marketing/sales, operations
    or service delivery, customer support, accounting/finance, and owner/management
    functions, with coherent Teams, Groups, and Workflows. A solo consultant may
    combine roles rather than inherit an oversized organization.
  - Make every starter apply with safe defaults and sample business context,
    without template customization. Distinguish successful application from live
    execution: explain required model/provider configuration and optional external
    integrations, never embed secrets, and keep recurring schedules and external
    side effects disabled until explicitly configured and authorized.
  - Acceptance: repeatable CLI-driven apply, inspect, smoke-test, cleanup, and
    reapply for every retained/new template in isolated workspaces on cloud
    (hosted LLM) and on-prem (local LLM); verify references, actual agent replies,
    Group communication, Workflow results, and preservation of unrelated resources.
  - Clearly label catalog entries, previews, and apply guidance as **starting
    points to review and adapt**, not complete businesses or production-ready
    operations merely because application succeeds. Keep optional business
    tailoring separate from the zero-customization apply path.

- [ ] **1.9.9 hotfix watch** — `v1.9.9` is promoted from RC6. Accept only reproducible release-blocking fixes on `release-1.9.9`; otherwise keep development on `main` for 2.0.

## 2.0 Top Priority

The release-blocking subset and current RC46 order are maintained in
[ClawMax 2.0.0 Launch](planning/RELEASE_2_0_0_LAUNCH_2026-08-24.md).
Items below that are outside that plan are follow-through work, not implicit
launch blockers.

- [ ] **RC46 bounded-resource gate** — issue [#187](https://github.com/Maximilien-ai/clawmax/issues/187) remains a stable-release blocker. The retained-descendant lifecycle defect and repeatable Podman collector are fixed on `main`; complete a controlled 24-hour combined-image soak with baseline, interval, peak/final RSS/PID, process inventory, architecture, digest, and workload evidence before promotion.
- [ ] **2.0 security release-artifact appendix** — the source audit, threat model, 29-family authorization matrix, dynamic boundary tests, findings register, SBOM/license inventory, dependency/secret scans, Medium-risk decisions, and RC43 historical image evidence are recorded. There are no unresolved Critical/High findings. Before promotion, replace the final-candidate artifact references with accepted RC46-or-later public and combined-image evidence, then append cloud/on-prem runtime evidence and the Review approver to [SECURITY_REVIEW_2_0_RC38.md](security/SECURITY_REVIEW_2_0_RC38.md).
- [ ] **Public Gmail and Microsoft 365 mail validation** — the shared capability/grant boundary, malicious-message tests, encrypted OAuth lifecycle, production identity adapters, persisted agent/plugin grants, short-lived runtime invocation, Partner connect/manage UI, and Gmail/Graph list/search/read/draft adapters are implemented. Raw scopes and header injection fail closed; no send operation exists, Graph excludes `Mail.Send`, and Gmail compose is contained behind a draft-only adapter. Remaining 2.0 evidence: dedicated Gmail and Microsoft test-account OAuth/mailbox validation, restart persistence, revocation/reconnect, then final candidate container validation. Never request normal mailbox passwords. Plan: [PUBLIC_MODELS_GATEWAYS_EMAIL_2_0.md](planning/PUBLIC_MODELS_GATEWAYS_EMAIL_2_0.md).
- [ ] **Activity Export reference receiver and pilot** — the per-user/destination consent receipt, canonical scoped events, secret/PII redaction, durable nonblocking outbox, status/revoke UI, immediate opt-out, authenticated/idempotent adapters, and multi-destination controls are implemented. Remaining work is the dedicated ClawMax.ai receiver/pilot and its cloud/on-prem interruption/restart evidence; Digo stays a separately consented follow-up until its external contract decisions are complete. Plan: [PUBLIC_ACTIVITY_EXPORT_PARTNERS_2_0.md](planning/PUBLIC_ACTIVITY_EXPORT_PARTNERS_2_0.md).
- [ ] **2.0 public plugin, AI-scoring, and model-fit foundation** — the RC15 public prompt-readiness baseline now scores Builder, agent, skill, template, workflow, plugin, and shared AI Editor prompts locally with domain-specific suggestions and privacy-preserving browser feedback metadata. The next foundation ranks only runtime-visible agent models and exposes reasons, caveats, alternatives, and confidence without claiming measured quality or cost. Next: public generated-artifact scoring, sourced capability/pricing catalogs, representative Eval evidence, token/cost/latency integration, opt-in feedback aggregation, calibration against an approved corpus, and domain-neutral plugin scorer/recommendation contracts. A plugin may add any combination of pages, APIs, data, actions, jobs, events, settings, skills, providers, docs, or extension points. References: [Prompt Readiness Scoring](features/PROMPT_READINESS_SCORING.md), [Public Model Fit 2.0](planning/PUBLIC_MODEL_FIT_2_0.md), and [PUBLIC_PLUGIN_ARCHITECTURE_2_0.md](planning/PUBLIC_PLUGIN_ARCHITECTURE_2_0.md).
- [ ] **Public Lifecycle follow-through** — V1 now provides read-only multi-agent and multi-workflow X-rays, proportional compressed timelines, five suggestions, retained execution/conversation/file metadata, and collapsible evidence. Follow with source links, redacted summary export, and evidence-backed lifecycle adapters for skills, templates, and communication surfaces; do not expose those object types until their real event and ownership sources are defined. Plan: [PUBLIC_LIFECYCLE_PLUGIN_2_0.md](planning/PUBLIC_LIFECYCLE_PLUGIN_2_0.md).
- [ ] **External plugin compatibility** — keep deployment-managed implementations, catalogs, and product-specific tests in their owning repositories. The public host may provide only generic adapters, schemas, and synthetic contract fixtures.
- [ ] **Plugin architecture MVP1 follow-through** — the first generic declarative v2 host contract, operator health diagnostics, deny-by-default enforcement, Agents-aligned page shell, persistent navigation/view preferences, and release-review export are merged. Continue with manifest-declared custom actions and action-specific grants, external packaging validation, plugin page/data loading speed, and DocHub/file-open polish.
- [ ] **DocHub remaining file-open polish** — continue tightening chat/status/notification file opens where visible file chips still fail to land in the correct DocHub entry, especially if a basename appears in more than one workspace location or if the source surface still lacks enough context to navigate safely.
- [ ] **Provider cooldown/auth surfacing follow-through** — the first operator-facing message cleanup shipped in `1.8.5`, with more workflow/result wording in `1.8.6` and `1.8.7`; keep refining workflow/result/log UX so users can tell transient timeout/cooldown windows from hard auth, quota, or config failures without reading raw fallback chains.
- [ ] **Template audit for lane/subdirectory assumptions** — audit organization and workflow templates for the same class of bug seen in CW reruns: hidden/helper dirs being treated as work items, ambiguous lane ownership, weak filesystem verification, or success reporting that does not re-check on-disk outputs. Prioritize templates that scan subdirectories, split work across multiple agents, or rely on reruns/idempotent regeneration.
- [ ] **Template markdown integrity manifest / checksum follow-through** — explore adding a lightweight integrity marker to exported `TEMPLATE.md` / agent template markdown (for example a hash over canonicalized sections or per-section checksums) so import can detect lossy edits, broken round-trips, or missing agent/workflow blocks before save/apply. Keep this generic: the goal is not to block legitimate user edits by default, but to warn clearly when markdown no longer matches a structurally sound template payload.
- [ ] **Tessl registry hardening (experimental)** — improve install guidance for Tessl security-review blockers, continue validating real OpenClaw-compatible tiles, and decide what “supported” vs. “exploratory” means before promoting Tessl beyond experimental.
- [ ] **Workspace auto-switch watch item** — likely fixed via request-local workspace context, but keep tracking until it survives more real multi-workspace/shared-dashboard usage without silent active-workspace drift.
- [ ] **OTP log-mode safety follow-through** — once real email OTP delivery is stable in cloud, treat `OTP_DEV_MODE=log` as explicit test/debug-only behavior: add a visible UI warning when enabled, document that production instances should leave it unset, and verify it is disabled on normal customer/demo environments after live debugging is complete.
- [ ] **Phantom workflow/company residue after archive/delete + reapply** — deleting or archiving generated companies must not leave stale agents, agent files, teams, workflows, dashboards, outputs, or execution artifacts that block reapply or show as "phantom" org/workflow state. Treat as active template-apply hardening until company delete/reapply is deterministic.
- [ ] **Multi-workflow/company apply conflict follow-through** — repeated applies into the same workspace can still surface workflow-level collisions, stale agent IDs, or hierarchy reuse behavior that is not fully detected/resolved during template apply. Capture crisp repros and tighten conflict preflight plus rename/remap behavior for overlapping company/workflow names.
- [ ] **Workflow/channel target mismatch follow-through** — some template/workflow-driven agent messages still fail with tool errors like `Unknown channel: leadership` even when the broader workflow run succeeds. Audit whether templates are referencing display labels instead of real channel/community/group ids, and harden channel resolution or error hints so agents can target the created communication surfaces reliably.
- [ ] **Gateway durability on built runtimes** — startup-time readiness is now better, but cloud/on-prem images still need validation that Gateway is started and kept healthy as a durable service without relying on manual desktop repair steps.
- [ ] **Cloud GitHub integration follow-through** — first pass shipped: cloud/hosted runtimes can now report GitHub readiness from a runtime `GITHUB_TOKEN` / `GH_TOKEN` plus a default repo, while local/dev and on-prem keep the `gh` CLI path. Remaining work is stronger API-backed verification, better token diagnostics, and eventual GitHub App/OAuth-grade cloud auth so cloud does not rely on CLI semantics at all.
- [ ] **BYOK / Partners wizard should stay in sync across mounted instances** — the top-bar `BYOK` and `Partners` entrypoints mount separate wizard instances, so browser-local storage updates can drift and show stale keys/readiness if the wizard does not resync after vault writes. Keep the browser-vault event-driven refresh path tested so saved keys persist visibly and readiness pills update immediately.
- [ ] **Workspace switch correctness/performance follow-through** — workspace activation now returns faster and mounted tabs reset more cleanly, but keep watching for stale cross-workspace state in Activity/Budget, agents, templates, docs, and workflow surfaces until repeated real-world switching proves the fix is fully stable.
- [ ] **Provider lifecycle registry follow-through** — `1.8.7` adds an audited first-party lifecycle registry for OpenAI, Anthropic, and Gemini selectors/warnings. Keep it updated from official provider lifecycle pages, preserve non-aggressive behavior for `openai-compatible`, and consider a future optional sync/cache command rather than hardcoded-only maintenance.
- [ ] **Activity/Budget can still under-report local workspace token/cost totals after fresh runs** — some new/local workspaces still show real call counts with `0.0k` tokens and `$0.00` cost even after agent chats succeed, which means tracing, usage extraction, or aggregation is still not fully aligned in the local metering path.
- [ ] **Replace ad hoc Docker OpenClaw packaging with a cleaner canonical install path** — current cloud stabilization uses an in-image build/package path for the pinned OpenClaw runtime. After cloud is healthy, replace that with a more explicit release artifact or canonical upstream distribution flow so runtime packaging is easier to reason about and less fragile.
- [ ] **Keep OpenClaw currency current** — check the tested 2.0 target (`v2026.6.34`) against upstream every couple of weeks, update the pin deliberately, and rerun chat/workflow/skills/gateway smoke before each upgrade cut.
- [ ] **Audit additional runtime tool packaging for built-in skills** — after cloud runtime stabilizes, review whether the base image should also package `bash`, `zip`, `unzip`, `tar`, `gzip`, and `file`/`less` for common agent skill flows without over-expanding image size.
- [ ] **Dangerous skill review and guardrails** — during security review, study known dangerous-skill patterns (for example [gricha/dangerous-skills](https://github.com/gricha/dangerous-skills)) and also review higher-quality public skill repos (for example `getsentry/skills`) to separate good patterns from risky ones; add guardrails so imported or AI-created skills cannot quietly introduce obviously dangerous behavior without explicit user review and warnings.
- [ ] **Cloud agent runtime validation after each test image** — cloud must be rechecked end-to-end after rebuilt images land: one agent chat, Skills page, Doctor output, partner checks, and `openclaw --version`.
- [ ] **Cloud logs pane still churns on reconnecting** — the logs/Doctor surface still shows repeated reconnect behavior on cloud instances, which makes diagnosis noisy and likely reflects unresolved websocket/log-stream stability issues.
- [ ] **CLI cloud publish workflow stages fixture OpenClaw into production image** — `clawmax-cli` cloud image publishing currently stages `.ci/fixtures/openclaw` into the build context for the dashboard image. That fixture contains the fake `openclaw.mjs`, so the published cloud image can never run real agent sessions until the workflow/build source is switched to a real OpenClaw checkout or release artifact.
- [ ] **Local-model chat quality and progress signaling** — local models such as `ollama/qwen...` now appear to execute, but direct/group chat still degrades on simple instruction-following (`MODEL_CHECK`), response latency is much slower, and typing/progress indication is misleading because agents appear idle for long gaps before dumping a full reply. Needs prompt/runtime tuning plus better in-product progress feedback for slower local models.
- [ ] **Group communications workflow can partially fail even when DAG is green** — test workflows can report overall success while one or more participants fail to post back into the target group/channel (`COMMS FAIL`), which makes workflow status misleading and hides real coordination failures. Need to audit per-participant channel-send error handling and workflow success criteria.
- [ ] **Shared live thread visibility during workflow runs is limited** — participants in the same workflow run do not reliably see each other's replies live inside their own execution context. The system test prompt is being adjusted to validate supported dashboard-backed thread posting, but true live shared-thread visibility remains an open runtime limitation if we want agents to reason over peer replies during the same run.
- [ ] **System test diagnostics should surface upstream model/quota failures before downstream step failures** — a cloud system-test run can appear to fail on later stages like GitHub even when the real blocker is an earlier LLM/provider quota/auth rejection. Tighten workflow/test result surfacing so upstream model failures are obvious and downstream stage noise is de-emphasized.
- [ ] **ClawMax Doctor: Restart Gateway action** — add an in-product `openclaw gateway restart` action when gateway is configured but not running, so users can recover skills/chat capability without leaving the UI
- [ ] **Native gateway usage polling / scope cleanup** — dashboard `sessions.usage` polling is currently disabled in favor of Opik-backed metering because the gateway path requires scopes like `operator.read` and creates repeated log noise. Revisit only if we need native gateway usage stats again.
- [ ] **Template apply tool readiness probes** — extend the new pre-apply readiness step with per-skill / per-tool checks so users can see whether assigned tools are actually usable before deploying a team
- [ ] **Event planning template customer validation** — keep collecting real event-planning feedback on the refined templates and capture any further domain-specific tweaks separately from the shipped `#95` engineering pass.
- [ ] **Notification burst grouping / deduplication** — the first active dedupe pass shipped in `1.8.5`; continue collapsing near-identical notification bursts (for example multiple agents updating the same file class during one workflow window) into grouped summaries like `4 agents updated MEMORY.md`, with optional drill-down into the underlying per-agent events.
- [ ] **Senso and external artifact result notifications** — file artifacts and GitHub issue/PR links now surface into `Results`, but Senso outputs and other external result types still need first-class notification hooks plus dashboard surfacing so users can see all meaningful agent outputs in one place.
- [ ] **First-run onboarding wizard follow-through** — the initial wizard should grow from simple route guidance into a richer setup flow: detect BYOK readiness, offer OpenClaw agent import vs. create-team paths, suggest templates by category/use case, and disappear automatically once the workspace is meaningfully initialized.
- [ ] **Workspace dashboard follow-through** — the 2.0 shareable snapshot, slug, refresh, presets, editing, ordering, and opt-in interaction baseline is complete. Post-2.0 work adds per-target permissions/audit, streamed progress, rate limits, and optional approvals before using shared dashboards with untrusted audiences. Archived baseline: [PUBLIC_WORKSPACE_DASHBOARDS_2_0.md](planning/archive/PUBLIC_WORKSPACE_DASHBOARDS_2_0.md).
- [ ] **Workflow customization form parity follow-through** — keep auditing template apply / workflow customization field handling so dropdowns, textareas, and other structured run-input fields always persist into workflow markdown/overrides correctly and do not trip false required-field validation.
- [ ] **Doctor messaging copy polish for managed runtimes** — the new managed-runtime guidance is directionally correct, but copy like “disabled in this Linux instance runtime” is still too broad. Tighten wording so it points at the managed runtime/supervision model, not Linux itself.
- [ ] **Template-guided onboarding** — onboarding should collect lightweight signals like category, focus, and free-form intent, then recommend a short list of best-fit templates using metadata + semantic matching + iterative AI suggestion.

## Hack / Research

- [ ] **AI Generate outputs TEMPLATE.md** — generate markdown format from wizard
- [ ] **Wizard exports as TEMPLATE.md** — download/save as markdown
- [ ] **Rate limit notification** — surface API rate limits as warning notifications with retry suggestion
- [ ] **Bulk import/export for OpenClaw agents** — multiple agents at once
- [ ] **Result artifact standardization** — selected templates should produce consistent visible outputs, not just chat traces
- [ ] **Template breadth publication** — publish additional non-showcase template specs after the selected flows stabilize
- [ ] **Demo / research hardening** — re-run high-value template flows end-to-end without manual unblocks and keep runtime mismatches visible

## Active Product Work

### Templates & Discovery
- [ ] **Template feedback, ratings, and promotion flow** — let users review proposal templates, submit feedback, and promote well-performing templates from idea/proposal status into more trusted catalog tiers.
- [ ] **User-owned template variants** — let users fork system and public organization, agent, and workflow templates into editable workspace-owned copies without mutating the shipped catalog; support AI-assisted edits through the same explicit save boundary.
- [ ] **Template upgrade / reapply-over-existing flow** — support upgrading a workspace that already applied a template when the template changes later; compare the current workspace against the newer template, show likely conflicts plus likely safe updates, and guide the user through update vs. replace decisions instead of forcing manual delete + reapply.
- [ ] **Surface old template versions in the UI** — template saves already archive prior versions on disk under `.versions/`; add a lightweight “Previous versions” surface so users can inspect older versions, compare against the current one, and optionally restore or copy content from an earlier snapshot.
- [ ] **Small-business marketing template pack** — create suggested starter templates for marketing planning and budget allocation across Instagram, Facebook, YouTube, and Google News/Ads, including audience focus, budget planning, and channel prioritization flows. Expect some variants to use uploaded historical data or external API keys.
- [ ] **Event template customer validation** — get real event-planning feedback on the new proposal templates and decide whether they should stay under `personal`, gain a dedicated category, or expand into more specialized event packs.

### Workflows & Coordination
- [ ] **Execution artifact visibility** — surface files and other durable outputs produced by active and completed agent/workflow runs in notifications and dashboards, with links to the owning workspace evidence instead of relying only on Activity or chat traces.
- [ ] **Agent-to-agent direct messaging follow-through** — validate and polish the post-merge user flow for direct messages.
- [ ] **Monitor + completion workflows** — recurring status aggregation, auto-complete, and richer workflow supervision
- [ ] **Project context in agent identity on template apply** — kickoff gives context but should also write to `IDENTITY.md` so agents remember across sessions
- [ ] **DAG auto-advance on cron triggers** — cron-triggered completions should also advance DAG
- [ ] **Community rules and constraints** — define reusable rules/constraints at community level, inherited by all groups

### Integrations & Runtime
- [ ] **OAuth clean-room auth test** — run end-to-end on a fresh machine/config and document exact setup failures
- [ ] **Security follow-through** — re-check auth-required API coverage, cookie/session behavior, and production env defaults after OAuth rollout
- [ ] **Google/Apple auth** — add after GitHub (lower priority for v1)

### Launch Readiness
- [ ] **Maintenance status page handoff / review** — web-team issue opened in `Maximilien-ai/clawmax-ai-web#19` for the status/details page linked from the new dashboard maintenance banner. Follow through on final URL, ownership, scheduled/in-progress/completed copy, and precise data-safety wording before broader operator rollout.
- [ ] **Deployment handoff verification** — verify the public repo Docker/Podman contract is sufficient for downstream deployment teams and document any gaps without forking the contract
- [ ] **Launch smoke checklist** — run one short end-to-end smoke path covering login/BYOK, template apply, workflow trigger, company dashboards, delete/reapply, and integrations save/apply
- [ ] **Signup/invite path verification** — verify the user-facing signup and invitation path is coherent from ClawMax.ai through first dashboard access
- [ ] **First-user operations checklist** — prepare the minimum runbook for triaging auth, provider, template-apply, and workflow-execution issues during early user onboarding
- [ ] **Refresh feature demo videos** — replace the legacy workflow/add-agent backup recordings with current feature videos for agents, templates, workflows, skills, BYOK/models, organization/team apply, Builder/Designer, and DocHub/document flows. Keep [DEMO_VIDEOS.md](DEMO_VIDEOS.md) as the source of truth for recording status and file inventory.

### Quality & Testing
- [ ] **Dashboard regression automation** — coverage for OAuth/auth, agent edit/model save, template apply, workspace switching.
- [ ] **Clean-room CI hardening** — keep `SYSTEM/test.sh` deterministic, GitHub Actions trustworthy on `main`.
- [ ] **AI Builder evaluation corpus expansion** — keep the external Builder eval file current with real prompts, expected routing outcomes, and ambiguity/confirmation cases so recommendation quality can be improved without regressing.
- [ ] **AI Builder open template-family taxonomy** — continue expanding Builder’s template-family hints without turning them into a closed whitelist; unknown domains should still fall back cleanly to `refine existing` vs `create new` template choices.

### UX & Product Polish
- [ ] **Authenticated extension image selection** — update the cloud/on-prem control plane to accept an authorized separately distributed image override, attach the required registry pull secret, and report the selected image and pull remediation without silently substituting synthetic public fixtures.
- [ ] **Builder `/question` mode** — treat `/question ...` as a conversational question for the Builder agent, preserve the current recommendation and prompt, include bounded session context, and display the answer in the transcript without initiating generation.
- [ ] **Plugin multi-term and multi-tag discovery** — finish validation of AND-style multi-term search and toggleable multi-tag filtering across active, archived, and suggested plugin collections, including mobile overflow and accessible pressed states.
- [ ] **Plugin relationship graph navigation parity** — validate shared zoom controls for contributed relationship views at desktop/mobile sizes and add pointer/touch panning if tester feedback shows native scrolling is insufficient.
- [ ] **Score review and confirmed actions** — implement the public score/subscore/evidence schema, read-only review dialog, previewed improvement actions, permission/revision checks, audit, rerun, and undo described in `planning/PUBLIC_SCORE_ACTIONS_2_0.md`.
- [ ] **Client console simplification follow-through** — pass `#1` shipped across Builder, client navigation, Templates, Agents, and Skills, and the next pass landed for Workflows, Communications, Organization, and more Skills consistency. Continue with remaining Builder/Agents/template-apply follow-through and use real client feedback to decide what should stay visible vs. move behind `Actions`, tabs, or progressive disclosure.
- [ ] **Mobile responsiveness audit** — run a focused pass across login, top bar, notifications, agent cards, chat, dashboards, template apply, and integrations wizard on narrow/mobile widths; fix clipped popovers, off-screen dialogs, awkward stacking, and tap-target issues before broader external demos.
- [ ] **Bulk actions from notifications** — dismiss works, but pause/restart/open chat not yet inline
- [ ] **Mobile notifications panel positioning** — on narrow/mobile layouts the notifications popover can render off-center and partially off-screen instead of switching to a properly centered or full-width mobile-friendly sheet.
- [ ] **Notification testing & validation** — verify all notification types fire correctly with real agent activity
- [ ] **Evaluate AG-UI for agent-driven UI surfaces** — explore using the AG-UI standard/framework for notifications and agent chat so agents can render richer UI, collect structured user input, and drive interactive flows; consider the same pattern for template apply and workflow run modals if it fits cleanly.
- [ ] **System agents use best available model** — default to the best available configured provider model instead of a fixed mini model
- [ ] **BYOK provider preference** — when a user has multiple providers, let them choose a preferred default
- [ ] **AI Builder session export / DocHub polish** — Builder sessions can now save/download as markdown and land under `SYSTEM/Builder Sessions/...`; remaining work is naming/index polish, Builder-specific browsing affordances, and deciding whether to offer summary-only vs. full-transcript exports.
- [ ] **AI Builder remote session / feedback sharing UX polish** — Builder now has optional remote share scaffolding plus local-only status messaging; remaining work is better opt-in/disclosure UX, stronger disabled/error states, and product decisions around manual vs. automatic sharing.
- [ ] **Asset/IP cleanup for login and presentation visuals** — replace Star Wars-like robot elements (for example the R2-D2-style figure visible in current demo/login imagery) with owned or clearly safe ClawMax artwork across login screens and presentation assets to reduce copyright risk before wider external use.
- [ ] **Agent/workflow logs filtering** — by agent or tag
- [ ] **Workspace stats dashboard** — aggregate view with pause/disable

### Skills
- [ ] **ClawHub install CLI hardening** — validate and harden the `clawhub install` CLI path across local, cloud, and on-prem runtimes now that ClawHub is the first/default registry in the dashboard; keep search/browse and install behavior aligned and document any env/runtime prerequisites before treating it as fully stable.
- [ ] **Add skills to agents directly from agent flows** — allow assigning/searching/adding skills from agent creation, agent detail, or agent edit flows without forcing a separate trip to the Skills page.
- [ ] **Agent-scoped skills page/panel** — add a dedicated `Skills...` entry from agent detail/edit that shows current agent skills plus search/browse to add more in place.
- [ ] **Imported Shipables/Tessl skills emoji/metadata** — imported skills should preserve richer registry metadata beyond current provider/source pills.
- [ ] **Platform audit for built-in skills** — continue auditing built-in system skills for true OS/runtime compatibility so Linux/on-prem/cloud only sees supported skills and install guidance, not just registry filtering. The first pass now hides known mac-only skills and adjusts `1password`/`himalaya`, but the catalog still needs a fuller review.
- [ ] **Skills publish to SkillsHub** — package and publish workspace skills to GitHub/registry

### Research / Self-Management
- [ ] **ClawMax self-management MVP** — deploy Dev Team on ClawMax repo, test autonomous PR review + triage
- [ ] **Mac Mini deployment** — 24/7 agent team managing ClawMax repo

### Infrastructure & Deployment
- [ ] **Workspace import and restore UI** — add the in-product counterpart to workspace export so authorized users can validate and restore a workspace without manual file-level operations.
- [ ] **Auto-backup** — optional scheduled backups
- [ ] **Decide cron ownership with native OpenClaw** — make an explicit design decision on whether recurring workflow scheduling should move fully to OpenClaw, stay split, or remain ClawMax-managed before doing more scheduler work.
- [ ] **Gateway process management (CLI team)** — supervisor, health check, start/stop isolation, and gateway-down notifications

### Future / Lower Priority
- [ ] **Group chat jitter on mobile** — improved but not eliminated
- [ ] **Template tag filtering**
- [ ] **Cloud infrastructure setup**
- [ ] **Multi-tenant workspace isolation**
- [ ] **Cloud management dashboard (ClawMax.ai)**
- [ ] **Cloud APIs for remote management**
- [ ] **Billing integration**
- [ ] **Template marketplace**
- [ ] **Remote agent installation**
- [ ] **Remote setup/management/updates**
- [ ] **On-premise management dashboard**
- [ ] **Docker/Kubernetes packaging**
- [ ] **Blaxel template stabilization branch follow-through** — continue the Blaxel-specific hardening work on branch `feat/blaxel-template-stabilization`: sandbox naming fidelity, durable process management, explicit preview creation, stale-run evidence rejection, and deciding which demo helper files should be harvested vs. discarded before merging anything back. The branch currently preserves the removed `PARTNERS/blaxel`, `blaxel-app-studio`, and `rag-to-sandbox-launch-team` assets from `main`.
- [ ] **Redis template stabilization branch follow-through** — continue Redis-specific runtime/template hardening on branch `feat/redis-template-stabilization` when the Redis flows start showing repeated partner-specific execution or memory-contract issues; keep Redis-specific commands and readiness rules out of generic template/chat paths until that work is explicitly folded back. The branch currently preserves the removed `PARTNERS/redis` and `redis-memory-research-desk` assets from `main`.
- [ ] **Template audit / canonization branch follow-through** — continue the reusable cross-template lessons on branch `feat/template-canon-audit`: partner skills integration, repo-root deploy context, explicit final deliverables, runtime/tool evidence requirements, and other template audit learnings that should be applied broadly where they make sense.
- [ ] **Keep partner-specific templates off `main` until stabilized** — Blaxel and Redis partner templates should remain isolated on their partner branches until they have a stable runtime/tool contract. Avoid reintroducing them into the shipped catalog on `main` prematurely.

## History

- Shipped work lives in [CHANGELOG.md](../../CHANGELOG.md)
- Historical hack planning lives under `SYSTEM/docs/hacks/**/archive/`
