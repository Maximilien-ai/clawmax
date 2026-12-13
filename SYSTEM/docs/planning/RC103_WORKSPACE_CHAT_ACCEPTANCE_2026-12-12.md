# RC103 workspace chat isolation acceptance

Status (December 13): source fix pushed; main and combined-source CI failed the High/Critical dependency gate. RC publication, deployment and owner acceptance remain pending. See the [current audit](DOC_AUDIT_2026-12-13.md). The owner reports mbp14 is running RC100. Existing RC100–RC102 tags stay pinned; RC103 is an untagged candidate until validation completes.

## Reproduction and source

The owner saw history after creating `gtm-strategist` in a new workspace during a demo. Dashboard reproduced the same behavior with synthetic Personal and Demo workspaces, the same agent ID/model, and a shared runtime session index. Before the fix, Demo's history returned Personal's fixture message. No owner transcripts or customer runtime state were read or modified.

Fix: `1c7e79bb61cace6132b8990b239ff5b271a3d032` on main. [Full CI/coverage](https://github.com/Maximilien-ai/clawmax/actions/runs/49009465525).

The first server-owned conversation seed now includes the canonical workspace identity. Exact workspace sessions cannot fall back to the global agent-name pointer or newest transcript. Legacy browser chat keys are interpreted in the current workspace; a bound seed from a previous workspace is rejected before execution. Successful new replies persist the exact conversation in the workspace record.

History lists and direct archive reads, restores and deletes enforce the same ownership boundary. `current:` links must name the actual current conversation. Runtime transcript files already belong to a workspace; their ownership remains usable. Legacy JSONL recovery requires bounded runtime session-header metadata matching that workspace. Transcript and native database bytes remain untouched by history reads.

## Validation

- Regression reproduced before the fix and passed afterward with two same-named agents: independent first seeds, empty new history, independent JSONL/native contexts, shared semantic-pointer rejection, timestamp-derived native ambiguity, archive list/read/restore/delete isolation, stale-workspace send rejection, and unchanged Personal/native bytes.
- TypeScript: `npx tsc --noEmit` passed on Node 24.19.0.
- Agent execution: 77 tests passed.
- Dashboard conversation persistence: seven tests passed, including distinct first seeds before either workspace has a conversation record.
- Chat route readiness/gateway edges and route contracts passed.
- Runtime transcript/session suites and native history read-only, branch/compression/error suites passed.
- Agent runtime route edges passed. No UI component was changed.
- The regression is registered in `SYSTEM/test.sh`; full source CI/coverage is a separate pending gate. Full integration/validation and public/private matching image evidence are required before calling the RC ready.

## Owner walkthrough after the verified candidate is available

Use disposable workspaces and a name shared between them; preserve existing demo/Personal agents and conversations.

1. In the first workspace, create an agent and send a recognizable message. Reopen it and verify the reply/history persist.
2. Switch to a second workspace and create an agent with the same ID and model. Open chat: it must start empty. Send a different message.
3. Switch between the two workspaces and reload. Each chat and History list must contain only its own conversation. After a Dashboard restart, repeat the check.
4. Clear the second chat. The first workspace's messages and history must remain intact. Continue an ended conversation in its owning workspace.
5. Recheck existing Personal history. If an older conversation cannot be attributed, report the recovery state; do not attach a guessed newest session or delete/rewrite native records.

## Legacy recovery limit

An agent name, model, global pointer or copied identity timestamp does not establish workspace ownership. Older unscoped native history without a durable workspace conversation receipt is not attached automatically. Unattributed archive files remain stored but are excluded from automatic access. This is a deliberate privacy boundary, not a claim that owner-assisted recovery is implemented. [#420](https://github.com/Maximilien-ai/clawmax/issues/420) retains the explicit ownership/recovery UI work; [#214](https://github.com/Maximilien-ai/clawmax/issues/214) tracks broader chat reliability. Existing accepted history evidence does not establish safety for same-named agents across workspaces.

## Release boundaries

No RC103 image, GCP mirror, mbp14 update or owner acceptance is established here. Never retag RC100 or another published candidate. Dashboard 1.9.11 preparation is a separate maintenance line and does not include this 2.0 fix unless separately backported and validated.
