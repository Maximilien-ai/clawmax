# Test10 RC87 → RC102 image-only source risk — 2026-12-22

**Image/env fallback is not qualified data rollback.** Source proves a per-agent
SQLite version boundary and new channel-history paths. Exact populated
RC87 → RC102 → RC87 reverse compatibility is **UNKNOWN / no evidence found** in
the bounded source/evidence review. No live Test10 input or execution was used.
This assessment informs the owner's ordinary Civo image-only update decision;
it does not make an unfinished full-state executor a route precondition or
authorize a deployment, migration, restore, diagnostic, retry or GCP move.

## Identity and evidence boundary

Requested combined indexes (provided by CLI/Web; not freshly pulled here):

- RC87: `sha256:778f96cd621a7354f7e2eac9c4e5f7b8ff85b540eecb87bfd343f65692f903d2`.
- RC102: `sha256:3757d39d9939040cfd0d372645bd9af04296a9474d1b76eeed34a37d2e2f4136`.
  Existing catalog handoff identifies publication4c64dc27-84d1-4162-9806-29e76cf31d1b,
  combined sourceeb9af8eb05988a7c5ed307e7aff3788a81107fab, original run45874203639.

Public tag sources inspected directly:

- RC87 `ae7667c09b5553e35ab9832a62643f39c3fda469`.
- RC102 `953e4b92011156e685be1485f27f12e60a803d2b`.

This is a public-source assessment. No new image-manifest/byte attestation,
private plugin implementation audit or installed profile acceptance is claimed.

## Known source risks

1. **SQLite version boundary; RC87 cannot read a schema24 agent store.**
   [RC87 Dockerfile](https://github.com/Maximilien-ai/clawmax/blob/ae7667c09b5553e35ab9832a62643f39c3fda469/Dockerfile#L3)
   pins OpenClaw2026.9.5; its immutable upstream source is
   `ec9c1a13db8938e5a3eaa51fca2e981cde2395a9` (annotated tag object
   `ce2a56d4f41a756662328f4098e303014fdbb38c`). Its
   [agent contract](https://github.com/openclaw/openclaw/blob/ec9c1a13db8938e5a3eaa51fca2e981cde2395a9/src/state/openclaw-agent-db-contract.ts#L26)
   requires schema21. The
   [older SDK guard](https://github.com/openclaw/openclaw/blob/ec9c1a13db8938e5a3eaa51fca2e981cde2395a9/src/state/openclaw-agent-db-schema-read.ts#L19)
   throws when `user_version` exceeds21. RC102 pins OpenClaw2026.9.7,
   upstream `c074824a27c96d3983043f9eeb33823cd1772d8c`, whose
   [contract](https://github.com/openclaw/openclaw/blob/c074824a27c96d3983043f9eeb33823cd1772d8c/src/state/openclaw-agent-db-contract.ts#L29)
   is24. Newly created or migrated schema24 data is therefore outside RC87's
   supported reader contract. No supported downmigration was established.
   This proves a version incompatibility, not that Test10 was migrated or that
   every transformation is mathematically irreversible.

2. **Normal RC102 boot can refuse existing schema21, and is not wholly read-only
   before refusal.** Its
   [entrypoint](https://github.com/Maximilien-ai/clawmax/blob/953e4b92011156e685be1485f27f12e60a803d2b/SYSTEM/dashboard/docker-entrypoint.sh#L553)
   runs `ensure_openclaw_cli`, config sync, conditional legacy JSON migration,
   then the new schema gate, followed by auth and gateway startup. The
   [gate](https://github.com/Maximilien-ai/clawmax/blob/953e4b92011156e685be1485f27f12e60a803d2b/SYSTEM/dashboard/openclaw-schema-gate.cjs)
   opens conventional agent stores read-only and requires both schema markers24;
   it does not perform schema21 →24 maintenance. Existing21 may fail startup.
   Sync already rewrites working config. Presence of legacy auth/session JSON
   invokes `openclaw doctor --fix --non-interactive --yes` **before** this gate.
   Thus a refusal does not prove that all state/config bytes stayed unchanged.
   This legacy path existed in RC87 too; it is not a newly introduced migration.
   The gate does not establish integrity or complete custom-path coverage.

3. **New named-channel history is not visible to the older path reader.**
   RC102's
   [storage identity](https://github.com/Maximilien-ai/clawmax/blob/953e4b92011156e685be1485f27f12e60a803d2b/SYSTEM/dashboard/server/lib/message-storage-identity.ts#L28)
   writes group/community data under `.v2` with hashed exact identities, retaining
   legacy bytes and ownership receipts. Its messages module prefers current data
   and conditionally reads owned legacy data. The
   [RC87 reader](https://github.com/Maximilien-ai/clawmax/blob/ae7667c09b5553e35ab9832a62643f39c3fda469/SYSTEM/dashboard/server/lib/messages.ts#L40)
   uses legacy sanitized filenames. Image reversal does not merge newer `.v2`
   history back; post-upgrade channel messages can be invisible in RC87 even
   though retained on disk. Direct-message path identity retains its contract.

4. **Configuration/policy can change across boot.** RC102 adds its bundled Cognee
   path and normalizes enablement, preserving existing explicit true. It no
   longer inserts the unconditional legacy Cognee deny. Removing an existing
   deny requires explicit `CLAWMAX_REMOVE_LEGACY_COGNEE_DENY=true` and writes a
   one-time config backup; no such environment setting is asserted for Test10.
   RC87 can reapply its own earlier policy on return. Both versions have config
   synchronization/normalization, and RC102 has Dashboard startup healing and
   agent registration writers. Restoring image/env alone does not restore the
   prior configuration, logical selections or every post-update write.

## What the existing tests do and do not establish

The exact RC102
[persisted fixture source](https://github.com/Maximilien-ai/clawmax/blob/953e4b92011156e685be1485f27f12e60a803d2b/SYSTEM/dashboard/scripts/sqlite-preflight-persisted.test.mjs)
covers synthetic forward maintenance/reopen/history preservation and a forced
transaction failure that rolls back version publication. That transaction rollback
is **not** a successful schema24 →21 downgrade or RC87 reverse-image test. Its
optional packaged-health fixture explicitly demonstrates that authenticated
health may pass with unavailable historical storage; health alone is insufficient.
The exact tagged TEST10_SQLITE_PREFLIGHT planning note still mentions schema21,
so its earlier dated narrative must not override RC102 executable gate24.
The read-only preflight itself explicitly grants no image rollback authority.

No exact index-pair populated reverse-image rehearsal, full config/settings/key
preservation test, schema24 downmigration, channel-history backport or private
combined-plugin state compatibility evidence was found. These remain UNKNOWN.
No global DB/config compatibility or new encryption-key conversion is asserted.
No new tests, builds, migrations or runtime probes were run for this document;
validation was source/tag/diff/contract inspection only.

## Owner-facing decision statement

The normal worker's audited image/env fallback can return the container selection
and settings it actually records. It cannot be described as restoring persisted
bytes or guaranteeing RC87 login/history/agent functionality after RC102 writes.
There are known schema-reader and history-reader incompatibilities after relevant
new-format writes, plus unknown target state and private-plugin compatibility.
CLI/Web own exact worker/PVC/env behavior and installed acceptance. Any acceptance
of this limited fallback is the owner's decision; this source note requests no
new full-state executor, customer data, profile probe or deployment action.
