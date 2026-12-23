# RC105 preserved-copy validation: source contract and limits

Source review only. No owner profile, candidate process, container, provider or
network probe was executed. This document grants no native prefetch, profile mount,
observer, credential acquisition, startup or update action.

## Decision

The supported command inside immutable RC105 is `/usr/local/bin/openclaw` with
argv `config validate --json`. It is a **plugin-aware configuration/schema and
strict-facts check**, including executable-provider path checks. It is suitable
only as one step in an independently authorized, confined preserved-copy check.
It is **not** a complete startup, plugin-runtime, credential-resolution or backend
acceptance gate. The command alone supplies no process-wide network sandbox,
filesystem confinement, hard overall deadline or host cleanup guarantee. RC105
contains no packaged runner establishing that entire preserved-copy contract.
Where CLI cannot supply and verify that envelope, the supported outcome is
**preflight unavailable/incomplete; hold**, not an inferred compatible profile.

## Immutable binding

- Public source/acceptance script: `86f0cb2c8278ab0604cdfd287d9525a908817348`.
- Public index: `sha256:1410f4c1c71f7a1e21f315e8275bef02a704c59f2700f4f35cf3da0ce0ab2cc8`.
- Combined index: `sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e`;
  combined source: `d6740e5034eaa1b4bd1f8bd38799997fe07b727e`.
- Both platform children and source/layer verification are in the
  [publication packet](RC105_PUBLICATION_2026-12-22.md).
- OpenClaw 2026.9.7 upstream source: `c074824a27c96d3983043f9eeb33823cd1772d8c`,
  plus the maintained RC105 build patches. The CLI/config source paths cited below
  were compared with that pinned commit and are unchanged. Use the image's compiled
  CLI, not a developer source wrapper or another installed CLI/SDK.

## What the source establishes

At the pinned upstream commit, these paths define the contract:

- `src/cli/config-cli.ts`, `runConfigValidate`: calls
  `readConfigFileSnapshotWithPluginMetadata({observe:false, prepareValidation:"strict"})`,
  then `finishConfigValidationForCli`; reports JSON, exiting 1 for missing/invalid
  configuration or validation exceptions. Success reports `valid:true` with warnings.
- `src/config/io.snapshot.ts`, `readConfigFileSnapshotWithPluginMetadataFromContext`:
  prepared non-observing reads enter `withArtifactPreservingStateReads`.
  Suspicious recovery requires both explicit recovery and observing reads; this
  command does not enable them. Parsing/defaults/migrations in memory are not proof
  that the original profile was rewritten or healed.
- `src/config/io.context.ts` and `io.plugin-metadata.ts`: inspect configured agent
  workspaces, manifests, installed-index records, bundled-discovery policy and
  deferred migration facts. This is more than core-only/SQLite-only validation.
- `src/config/validation.ts` and `validation-plugin-config.ts`: plugin schema and
  strict semantic checks; defaults may be applied to the in-memory validation value.
  This does not execute the selected plugin as a gateway service.
- `src/cli/config-cli-validation.ts`, `finishConfigValidationForCli` and
  `collectConfigSecretProviderErrors`: canonical executable-path checks, not secret
  provider execution. The no-selection CLI check skips plugin-integration provider
  materialization. A valid result does not prove any credential can be resolved.
- `src/cli/command-catalog.ts` / `command-path-policy.ts`: exact config/validate
  skips generic config repair/bootstrap; default plugin-runtime loading is never
  and state-store guard is skipped. Network-proxy bypass means no proxy routing,
  **not** an egress-denial guarantee.
- `src/cli/dotenv.ts`: CWD and global runtime dotenv inputs are read. The artifact-
  preserving state scope is not a blanket ban on other filesystem reads/writes.
  `src/state/openclaw-state-db-readonly.ts` scopes database reads to artifact-
  preserving snapshot machinery; scratch work and cleanup can still occur.

## Required preserved-copy inputs and fidelity

CLI must privately inventory and preserve the entire reachable input set; no fixed
single-file copy is sufficient for arbitrary owner configuration:

1. Selected config, all transitive includes and original include-root policy;
   preserve bytes, path resolution, symlink targets and relevant permissions.
2. A consistent shared-state snapshot including SQLite/WAL-related artifacts and
   metadata used for install records, discovery policy and deferred migrations.
   Copying only an active database file cannot establish snapshot completeness.
3. Every configured agent workspace and workspace-local plugin discovery root;
   explicit load/install paths; global extensions including scoped packages;
   declared managed npm roots/projects, package metadata, retained/uninstalled
   markers and installed-index references. Preserve manifests, schemas, dependencies
   and SDK peer-link layout. Use the candidate's shipped SDK/bundled fallback.
4. The applicable dotenv and interpolation environment, selected profile/state
   roots, referenced local files and executable paths with target-image OS/user/
   permission semantics. Missing or remapped facts must be classified as incomplete;
   do not insert dummy credentials, disable plugins or rewrite config to obtain green.

Absolute paths/links must resolve only to preserved copies or immutable candidate
files. If preserving authored paths requires mapping copies at their original
in-container locations, that is a caller-owned preparation step; it must never
expose live host paths, replace the candidate SDK or repair owner links. A native
Mac CLI result is not Linux candidate-image compatibility proof.

Credential references may be schema-checked without executing providers. Do not
invoke keychains, exec/plugin providers, login shells, cloud metadata or network
services to fill gaps under this contract. Required unavailable interpolation or
provider-path facts mean incomplete validation. Secret values and raw config/JSON/
stderr remain private and must not be forwarded to Dashboard/Web.

## Caller-owned confinement, bounds and cleanup

This is a source-level requirement list, **not a qualified wrapper or execution
instruction**. Before any separately granted run, CLI must establish:

- Exact immutable image/platform and normal runtime user; bypass mutating image
  startup/repair entrypoints. No gateway startup, policy-repair fixture, install,
  update, doctor fix, state migration or plugin activation command.
- No live profile/workspace/home mounts and no host, engine, SSH or credential
  sockets. Preserved inputs read-only; scratch, logs and caches confined to uniquely
  owned private locations. Deny process egress independently of the command.
- Explicit config/state/home selectors and reviewed minimal environment; contain
  dotenv lookup. `OPENCLAW_CONFIG_READONLY=1` is defense in depth, not confinement.
  `NODE_DISABLE_COMPILE_CACHE=1` avoids the ordinary compile cache. Deferring shell
  fallback (`OPENCLAW_DEFER_SHELL_ENV_FALLBACK=1`) must not be misrepresented as
  equivalent resolution when the owner depends on shell-sourced inputs.
- A fixed host deadline, descendant/process cleanup and bounded output capture.
  The validate subcommand has no overall timeout/cleanup flags providing these.
  Preserve input fingerprints before/after; terminate and reap owned work, confirm
  owned scratch cleanup, and hold if cleanup or copy preservation is unconfirmed.
- Classify exit 0/`valid:true` only as static validation of the supplied facts.
  Inspect warnings/completeness privately. Missing inputs, read/snapshot failures,
  timeout, denied required access and cleanup errors must not become a green result.
  Share only bounded classes/counts and image/source identity, not raw diagnostics.

No runnable container action is supplied or authorized here. Cache-only native
prefetch needs its own grant and cannot be repurposed into this execution check.
No fake queued action or credential request is needed for this source finding.
