# Cognee discovery repair — December 18, 2026

Scope: RC103 and maintenance 1.9.12. The owner confirmed Paid runs Dashboard
1.9.11 and login, existing history and new chat work, but Cognee still reports
`duplicate plugin id resolved by explicit config-selected plugin`.
This report does not establish Cognee backend functionality or a deployment fix.

## Cause and repair

Startup appended the immutable `/opt/clawmax-cognee` fallback whenever
`plugins.installs.cognee-openclaw` was absent. OpenClaw independently discovers
legacy global extensions without that receipt, so it found both copies and
selected the explicit bundle. RC102 reproduces the exact warning too.

The repair checks global extension manifests, including scoped directories,
and explicit installations/paths before adding the fallback. It removes only
ClawMax's generated bundled path when an existing installation is authoritative.
Plugin files, host config, dataset/API settings, allow/deny policy, memory slot,
agent/history state and explicit enablement remain untouched. Fresh installs
still discover the pinned bundle with Cognee inactive by default.

## Direct verification

- Published 1.9.11 image from the authenticated us-west1 public mirror: synthetic
  global plus configured bundle reproduces the duplicate before migration; after
  migration native OpenClaw lists one Cognee source with no duplicate diagnostic.
- RC102 combined image `sha256:3757d39d9939040cfd0d372645bd9af04296a9474d1b76eeed34a37d2e2f4136`:
  same reproduction and repair. Only the public OpenClaw/Cognee runtime was used;
  no private plugin source or owner runtime state was accessed or copied.
- Both tests repeat startup/discovery, preserve the global manifest/source bytes,
  then explicitly enable Cognee and require native status `loaded`.
- The actual selected package performs HTTP ingestion and callable `memory_search`
  and `memory_get`, including re-registration and explicit unavailability on a
  denied backend. These run against a local synthetic API with external networking
  disabled. They verify plugin/client contracts, not live graph/embedding quality.
- Unit cases cover unreceipted/scoped global discovery, host policy reapplication,
  stale bundle paths beside install receipts, unrelated plugins, deny/enable/config
  preservation and restart idempotence. Entrypoint and Dockerfile contracts pass.
- The image smoke now includes these native discovery and functional regressions
  on each packaged architecture instead of checking only inactive discovery.

## Release gates

The fix must be committed/pushed on both owning release branches. Published RC102
and 1.9.11 tags/images stay pinned. Before publication record exact source,
TypeScript, affected/full suites, CI, both platform digests, packaged versions,
smoke and mirror results. Initial host TypeScript used newer development modules
and failed on existing simple-git/archiver types; reinstall maintenance-lock
modules before treating that result as source validation.

A real designated Cognee service still needs a synthetic ingest/recall check
under its existing authorization. No owner messages may be reused as test data.
Record this separately from API-fixture coverage and the owner's accepted basic
chat/login/history check. CLI/Web own customer installation and defaults; this
repository does not infer deployment or change fleet settings from an image build.
