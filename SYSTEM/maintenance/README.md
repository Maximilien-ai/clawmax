# Offline agent-schema adapter — frozen source checkpoint

**Tonight's live in-place path is STOPPED** after failed isolated Linux executable
qualification. No more loader experiments, Linux replay, live schema attempt or
release is requested. Preserve both original instances and their data/keys. The
component is reusable source for the separately owned backup → replacement →
restore path after its own qualification; it is not an installed migration tool.

## Source and evidence

Base SDK: `c074824a27c96d3983043f9eeb33823cd1772d8c`.
Initial source96d731f17595cbb260c6440051cde32f75415f9d passed11 real-SDK tests
(10.79s). CLI independently reviewed that private-library scope and reproduced
11/11 (11.25s); this was component approval, not operational admission.

The final hardening suite passed **14/14, exit0, 15.90s** on Node24.19 using the
clean pinned SDK source worktree and existing dependency tree. No further run
is needed to repeat unchanged proof. Covered:

- Genuine old public shared-schema17 DDL and genuine agent21/22 inputs convert
  to24 under the real gateway maintenance lock and existing-schema SDK lease.
  Full shared DDL/ownership/version remain unchanged; shared synthetic config
  row, transcript payload and config/key/workspace/plugin file sentinels survive.
- Missing, mismatched and wrong-owner metadata refuse before SDK mutation of
  either store. Symlink, hardlink, WAL-link and incomplete inventory refuse;
  refused metadata/path fixtures preserve original database bytes.
- Historical layout is compared read-only with frozen21/22 DDL before any SDK
  operation. Unsupported shape refuses before mutation of a later store.
- Committed WAL content participates in inspection and survives conversion.
- A genuine live gateway lock and a separate concurrently held real maintenance
  lease refuse without stealing authority or changing agent bytes.
- Durable publication intent survives a synthetic interruption. Fresh invocation
  verifies the completed24 store, does not migrate it again and finishes the
  next store. A second completed invocation performs zero migrations.
- Fixed result fields exclude fixture IDs/paths/backend exceptions. Proof hashing
  streams64KiB chunks and caps **combined DB/WAL/SHM/journal bytes per store at
  256MiB**, with at most128 conventional stores. No silent cap increase.
  Unconfirmed scratch cleanup cannot return success.

Earlier upstream core conversion proof16/16 (20.55s) is retained; it was not rerun
for this checkpoint. This suite does not prove a power-loss process-kill resume
or transactional rollback of every shared/quarantine/log side effect.

## Exact executable gap and stop

A full **non-Vitest** synthetic smoke using the existing supported tsx loader
worked locally with the SDK as the working directory. It exercises this engine
and bridge, genuine21/22→24, shared17 preservation, a synthetic key sentinel and
repeat-with-zero-migrations. Its source file SHA256 is
`c710e45f51b921a42d4ad37ec1459f02b74d6764fd03d6b592b00bfd8c9b73cb`.

CLI independently froze a four-source snapshot and ran that smoke on cached
Linux amd64 Node24.19 with source read-only, root read-only, network disabled,
owned tmpfs, no profile/credentials and a60s host bound. It **FAILED** with fixed
category `ESBUILD_PLATFORM_OR_LOADER`, exit1; exact owned cleanup was verified.
The CLI's captured source hashes identify that snapshot; do not relabel it as a
Linux test of subsequent hardened bytes. The dependency failure is not fixed by
source guards. Dashboard's prepared host dependencies contain no Linux esbuild
optional binary. No package/image pull, new compiler framework or live workaround
was substituted. The failed Linux qualification stops tonight's in-place path
before the02:47UTC decision cutoff; it is not a pending replay gate tonight.

An existing jiti registration was tried on synthetic data only; imports reached
SDK maintenance, which refused with `SDK_OR_IO_REFUSAL` and zero attempts. Input
versions21/22, shared17 and the synthetic key remained. Both failed jiti and
initial wrong-working-directory tsx logs are retained. No custom loader was
published or retained. No further loader investigation is part of this checkpoint.

## Contract and remaining gaps

`offline-agent-schema.mjs` exports a private-library adapter;
`offline-agent-schema-sdk.mjs` binds it to internal source APIs, not the broad
Doctor command. Inputs explicitly name a complete conventional inventory, owned
state root and separate private operation directory. The library never starts a
gateway, loads a plugin repair route or dispatches a customer action. The owner
must separately stop noncooperating writers, deny network, confine writes and
processes, preserve originals/keys, bind the dependency artifact and own the
operation directory exclusively. Writer/inventory assertions are not proof.

Supported old shapes are deliberately restricted to the **exact frozen21/22
schema layouts**. Harmless custom/additive layouts may refuse; no repair or
expansion of the manifest follows. Custom paths, external stores, unknown
versions and empty/incomplete conventional inventories do not become qualified.
The runtime preserves a bounded subset of table counts and validates canonical
schema/ownership; that is not a complete semantic backup or restore proof.

The SDK is allowed to write shared lease/integrity/quarantine state and SQLite
sidecars during admitted maintenance. Its logging can contain local IDs/paths;
only the exported result is fixed-output. The execution envelope must keep raw
logs and ledger private, emit reviewed fixed output and bound/clean owned child
processes. The library alone is not an OS sandbox or whole-process hard deadline.
A source Git identity check is not dependency/loader artifact attestation.

No Linux-qualified standalone artifact is delivered. Also unqualified: final
owning worker execution envelope, complete target inventory, data/key preservation
and rollback custody, real hard-kill/ledger-publication failure recovery, target
storage/auth/history acceptance and any final cutover. Earlier successful stores
are partial completion after a later failure; image/env reversal is not rollback.
Pending ledger publication or ambiguous state must remain held for reconciliation.
No actual Test10/Paid schema or current readiness is inferred from source tests.

Next integration belongs to the worker backup/replacement/restore source path,
retaining originals until restored acceptance. This checkpoint grants no deletion,
replacement, cutover, runtime update, diagnostic, new release or fourth use of the
old exhausted max3 profile session.

## Fixture provenance and reproduction boundary

`fixtures/openclaw-state-v17.sql` is the exact public OpenClaw schema from
`ec9c1a13db8938e5a3eaa51fca2e981cde2395a9`, file
`src/state/openclaw-state-schema.sql`, SHA256
`afb4b0d058587ac6d8b0c68517d26152a4c127ed80321e69ab7939382910b672`.
Upstream license is retained. No private implementation or input was copied.

The integration file imports pinned public SDK source through the prepared
SDK's shared Vitest configuration. The standalone smoke creates only disposable
synthetic state; use the existing tsx loader with SDK working directory for local
source reproduction. These are source/developer proofs, not an operator runbook.
No new Dashboard image/version is assumed by eventual maintenance-artifact work.
