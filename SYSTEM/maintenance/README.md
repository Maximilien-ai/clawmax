# Pinned offline agent-schema adapter (source only)

This is not an installed command, runtime grant or qualified Test10 procedure.
It exports a conventional-inventory adapter and a source bridge bound to SDK
c074824a27c96d3983043f9eeb33823cd1772d8c. No broad Doctor/CLI bootstrap.
The caller must separately stop noncooperating writers, deny network, confine
writes/processes and retain originals/keys. There is no automatic live retry.

First directly tested source: 11/11 real-SDK integration cases pass (10.79s).
Exact old SDK shared17 DDL +genuine agent21/22 fixtures migrate to24 under the
real gateway lock and existing-schema maintenance lease. Shared schema/metadata,
synthetic history and config/key/workspace/plugin sentinels are preserved.
Missing/mismatched/wrong-owner metadata and aliases refuse before SDK mutation.
Publication-interruption intent is reconciled without remigrating the completed
store, then a later store finishes. Earlier core conversion suite passed16/16.

Review is concurrent with remaining qualification. In particular, live lock and
WAL contention, fully preflighted unsupported shapes, hard process termination,
cleanup/output bounds, final runtime/artifact binding and caller confinement are
not yet all qualified. No current-target readiness is claimed. Source follow-ups
will be separate commits and failed logs retained.

Only the exported result is fixed-output. SDK logging is not suppressed/captured
by this library; the owning envelope must retain it privately and emit only the
reviewed fixed result. Ledger content includes local paths/ownership/counts and
must remain private. The adapter requires an existing private operation directory
outside state. It assumes exclusive operation-directory custody by its caller.
Counts are bounded subset-preservation checks, not full semantic backup/restore.

Fixture openclaw-state-v17.sql is exact public OpenClaw schema from
 ec9c1a13db8938e5a3eaa51fca2e981cde2395a9 (v2026.9.5), source
 src/state/openclaw-state-schema.sql, SHA256
 afb4b0d058587ac6d8b0c68517d26152a4c127ed80321e69ab7939382910b672.
Upstream license is retained alongside it. No private implementation or input.
