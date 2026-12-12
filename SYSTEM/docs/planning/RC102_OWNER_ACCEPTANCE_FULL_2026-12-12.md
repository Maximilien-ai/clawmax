# RC102 batch: full owner acceptance checklist

This consolidates the outstanding RC102 walkthrough, retained RC100 checks and the newly reproduced workspace-history privacy regression. The owner reports mbp14 is on RC100. RC102 source is tagged at `953e4b92011156e685be1485f27f12e60a803d2b`; its batch is not merged into main. The new privacy fix is on main at `1c7e79bb61cace6132b8990b239ff5b271a3d032`. The untagged `release/rc103` branch combines them for validation. Do not replace either published tag.

RC100 can be used to prepare disposable fixtures and capture baseline behavior. Acceptance of new fixes requires a preview/image verified to contain the RC102 batch and, for check 6, the new history fix. A historical localhost link or green health endpoint alone is not a verified preview. Image publication, installation and upgrade acceptance remain separate.

Record **Pass / Fail / Blocked**, displayed version, workspace, agent/workflow ID, and a short observation for each check. A blocked provider/runtime is not a pass. Keep keys, raw customer conversations and other private data out of evidence. Use disposable workspaces/agents and recognizable synthetic messages.

## First pass: core acceptance

- [ ] **1. Create with AI and saved model — #331/#441.** Open Create with AI using the existing BYOK configuration. The saved default is selected, AI generation is available, and the generated identity/role/files are appropriate. Create the agent: its card, list and workspace count update without a reload.
- [ ] **2. Plain creation and workspace counts — #350.** Create a plain agent without AI. It appears and is usable. Switch between workspaces with different known agent counts: the selector and Agents page agree, including immediately after creation and after reload.
- [ ] **3. Model change with existing history — #440.** On a disposable agent with a known conversation, change to a supported text model, reload, and confirm the saved selection and existing history. Send a new real message. If any update fails, the UI must explain failure; do not accept a silently changed model or lost history. Record a 502's time and endpoint, without credentials.
- [ ] **4. Long replies and continuity — #216.** Ask for several paragraphs ending with a unique final line. Close/reopen chat and reload: both sides and the complete final paragraph remain. Clear starts an empty conversation; History/Continue restores the selected ended conversation. Confirm the same after an approved Dashboard restart.
- [ ] **5. Existing chat without rechecking BYOK — retained RC100 observation.** Open an existing agent's history and send a real message without visiting Check Key first. It should load and reply with the saved configuration; report indefinite loading or a requirement to revalidate the same key.
- [ ] **6. Same-name workspace privacy — new fix, unavailable in RC100/old RC102.** In two disposable workspaces create the same agent ID and model. Chat with distinct markers in each. The second agent initially has no history. Switch, reload and restart: current chat and History stay separate. Clear/Continue in the second workspace does not change the first. Stop if another workspace's content appears. Engineering also tests direct archive read/restore/delete and stale-workspace requests.
- [ ] **7. Managed workflow handoff — #338.** Run **RC102 managed handoff**, or an equivalent two-step researcher → writer workflow. Give the researcher a unique phrase; require the writer to quote it. Confirm actual step order and that the writer uses the researcher's output. Reopen history: both outputs remain visible.
- [ ] **8. Failed workflow truthfulness — #437/#438.** Inspect an existing failed/unsupported-model/empty-output run if available. Its failed step, reason and missing required output are visible; downstream work must not be presented as successful. Creating synthetic failure conditions is engineering-owned, so lack of a suitable live run can be recorded as Blocked rather than forcing a model/Gateway failure.

## Second pass: logs, spending and documents

- [ ] **9. Logs pause/resume — #359/#360.** While the test agent produces activity, pause and resume the Logs view twice. Historical lines do not multiply and new events appear once. Download the log and compare order and timestamps with the view. Offset/fractional timestamps remain intact; untimed continuation lines do not acquire invented occurrence times.
- [ ] **10. Activity and Budget — #361/#362.** Select the same workspace and time window after the live turns. Totals and agent/day breakdowns agree, then remain coherent after refresh. A failed refresh must show an error/stale state, not a believable zero. Engineering simulates service failures; do not deliberately disrupt the provider. The view is an observed, bounded window, not a claim of complete account billing history.
- [ ] **11. Markdown links/images — #365.** Open a document with relative links to another Markdown file and a relative image, including a file in a sibling folder. The target/image resolves relative to the current document, remains in its workspace, and does not send you to Builder. Click a document link in its PDF export if applicable.
- [ ] **12. Group-chat file links — #382.** In a disposable group conversation, open an agent/workflow document link or a mentioned filename. It opens the file in that group's workspace. Where two files share a basename, use the full path: ambiguous/missing files should explain the problem instead of opening a different workspace's file.
- [ ] **13. Document entry points — #381.** From an agent/workflow context, locate and open its document using Documents/the corresponding document action. Check that the label and destination are understandable. If access is denied, show an access error rather than a misleading empty list or broken preview. Engineering covers synthetic 403s.
- [ ] **14. Onboarding persistence — retained RC100.** In one fresh empty workspace, skip onboarding and refresh: it stays dismissed and the selector works. In another fresh workspace, create the first agent: onboarding disappears without refresh. Do not reset a populated workspace for this check.

## Conditional live checks

- [ ] **15. Claude Code/Droid Stop — #249.** If either runtime is installed and authenticated, start a disposable workflow, Stop while active, and reopen its history. Work actually stops and the terminal cancellation is retained. Repeat for the other runtime only if configured. Running/queued cancellation contracts are engineering-owned.
- [ ] **16. CLI agents followed by normal creation — #312.** If enabled, create Claude Code and Droid agents using their own runtime models, then create an OpenClaw agent using a provider-qualified model. The first two creations must not prevent the third or break Gateway readiness. Do not hand-edit the model allowlist. Existing migrated-policy recovery needs the owning CLI/operator path.
- [ ] **17. Authenticated Droid 0.247.0 — #313.** Only on a machine already configured with that version, send one successful agent chat turn and run a disposable workflow. Neither fails on disabled-tool selector validation. No CLI/app upgrade is required just to run this checklist.
- [ ] **18. Real delegation/harness evidence — #439.** If a configured parent can delegate, run a task requiring the installed child model/harness. Verify the child actually runs. If that harness is disabled, the persisted child failure identifies the model/harness and remedy; it must not silently select another runtime or report success. Native harness/model contracts already pass; a parent-to-child live run remains independent acceptance.
- [ ] **19. Upgrade/restart preservation — installed-candidate gate.** After CLI/Web supply the supported exact-image update and rollback path, verify an existing workspace's agents, both sides of history, selected extensions and access to encrypted secrets. Confirm Gateway readiness plus a real reply, then repeat after restart. Do not recreate the instance, rotate keys, or change defaults as a shortcut.

## Optional regression sweep: already accepted in RC101

The owner accepted all 20 RC101 follow-up issues on November 24. They are not outstanding acceptance work. Repeat only when convenient or when a regression is suspected:

- Documents: rapid switching/editing, mixed-case Markdown, binary-file messaging, PDF entities/checkboxes/code.
- Agents: Actions → Status, Escape/focus and live logs.
- Search and skills: keyboard highlight visibility and successful skill export.
- Organization: nested-team filtering, repeated collapse/expand and document/output navigation.
- Builder: Suggested requests scroll, request generation and result-panel toggle without losing prompt/conversation.
- Workflows: correct initial run status and persisted Basics/Execution/Participants plus remaining editor tabs, manual schedule, limit and input/output selections.

## Engineering gates: not owner homework

- Full combined-source TypeScript, integration, validation and coverage; regression fixtures for malformed data, unavailable services, interrupted model resets and provisioning cleanup (#315).
- Exact combined source identity, dependency/security dispositions, public and matching private image builds on AMD64/ARM64, version identity and registry smoke; GCP mirror and pull receipts where required.
- Owner-assisted recovery for unscoped history (#420) and private-clone/offline restore proof. Old data stays intact; do not guess an owner from a shared name, timestamp, global pointer or newest session.
- A failed earlier event/model-change request is not explained merely by green unit tests. Retain installed-instance evidence and unresolved conditions separately.

## Suggested result format

`Check 7 — PASS — <displayed version> — <workspace/workflow> — Writer quoted the researcher's marker; both outputs survived reload.`

Start with checks 1–7, then 9–14. Do conditional checks only where configured. Each live turn may use the selected provider's normal quota. Existing accepted tests do not need to be repeated to claim progress on this batch.
