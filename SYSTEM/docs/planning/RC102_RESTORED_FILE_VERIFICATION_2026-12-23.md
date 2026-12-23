# RC102 restored-file verification source contract

Scope: source inspection only, for umbrella CLI PR253's inactive workspace-only
restore. No new fixture/app/profile run. Target Dashboard source is
`953e4b92011156e685be1485f27f12e60a803d2b`; exporter RC87 is
`ae7667c09b5553e35ab9832a62643f39c3fda469`. Existing synthetic evidence is
`SYSTEM/diagnostics/workspace-transfer-rc87-rc102.cjs` at
`e48646503ae9b30d11c60e2b1f39c3c69a1307a3`. This is an implementation contract,
not a claim of deployed acceptance or authorization to read a candidate.

## Archive-to-target mapping

The held, audited ZIP is the inventory authority, not manifest `includes`, source
directory assumptions, or an API listing. RC87 exports workspace contents under
one sanitized workspace-name root and appends `SYSTEM/export-manifest.json` under
that root. It does not exclude an already present export-manifest; a repeated
export can therefore contain duplicate manifest names. Refuse duplicates rather
than choosing one. RC87 workflow-run bytes are not transformed by its exporter.

RC102 `lib/workspace-import.ts` extracts first, chooses the single non-hidden
top-level directory, reads its `SYSTEM/export-manifest.json`, then copies that
directory's **contents** into the destination. Thus ZIP `root/relative/file`
maps to `destination/relative/file`, with no extra `root` directory. It neither
rewrites embedded source paths/IDs nor consumes/deletes the export manifest.
The manifest itself must match its held-ZIP bytes after import; its workspace ID,
path and timestamps describe the source, not the new registry binding.

For the shared verifier, admit exactly one root and reject entries outside it,
duplicates, ambiguous normalization, links/special entries, traversal and prefix
conflicts before upload. This is stricter than the importer's root chooser, which
can ignore top-level regular files or hidden directories. Bound entry counts,
per-entry and total bytes, verify ZIP CRC/decompression and hash each regular
file's uncompressed bytes privately. Do not emit names or contents in public
receipts. These are requirements for the new verifier, not existing test coverage.

The importer filters every case-insensitive `.git` path segment (splitting both
slash styles), even if the held ZIP contains one. Prefer refusing such an archive
at admission; otherwise this exclusion must be explicit in the expected set.
No other generic exclusion, redaction or rename occurs during copy. In particular,
the manifest persists and nested runtime/auth artifacts are not automatically
removed: worker scope admission must already have refused them.

Compare exact relative regular-file sets, sizes and hashes and directory topology
(including explicit empty ZIP directories and necessary ancestors), with nofollow
confinement for all target components. There is no importer-generated-file allowlist
inside the imported destination. An unexplained extra/missing/changed entry is a
hold, not a reason to widen that allowlist. ZIP Unix mode preservation is unsupported:
the existing fixture demonstrates source0755 -> imported0644 at umask022. Do not
claim restored executability, ownership or timestamp equivalence from byte equality.

## Destination, registration and generated state

Default destination is `os.homedir()/.openclaw/workspaces/<sanitized target name>`;
an explicitly admitted `targetPath` overrides it. Name precedence is trimmed
`targetName`, manifest workspace name, manifest workspace ID, then Imported Workspace.
Destination must not exist. Import calls its own `registerImportedWorkspace`,
**not** `WorkspaceManager.createWorkspace` or `initializeWorkspaceStructure`.
It therefore does not generate AGENTS/archive, ORG Markdown, SYSTEM files or Git
metadata in the imported tree. Extraction/copy creates only archive directories
and their parents. Other runtime writers are outside this source guarantee;
unexpected changes must be held under the actual candidate contract.

Registration adds `{id,name,path,createdAt,lastAccessedAt,color,tags}` to the registry.
ID is sanitized from the chosen name with numeric collision suffixes, not guaranteed
to equal source manifest ID. Timestamps are new. `activate=false` leaves the existing
active ID unchanged. Binding verification must use the exact operation's target,
returned ID/name and fresh on-disk registry bytes; require unique ID and path,
expected metadata, retained baseline registrations and unchanged active selection.

Registry path: constructor override, otherwise `CLAWMAX_WORKSPACE_REGISTRY_PATH`,
otherwise `HOME/.openclaw/dashboard-workspaces.json`. `loadRegistry` caches objects;
`saveRegistry` directly writes JSON without atomic rename/fsync transaction.
GET list/detail uses cached state. Existing e486 fixture proves a save failure can
leave destination files and cached registration while the on-disk registry lacks
that record. API200/list/detail alone cannot prove disk binding or crash durability.
Even a fresh file read proves current bytes, not power-loss durability. A lost POST
response remains UNKNOWN: no automatic repeat POST or verifier-driven repair.

Manager loading can reconcile `OPENCLAW_WORKSPACE`: select a matching registration,
or rewrite the default registration and initialize a scaffold at that configured
path. Missing/bad registry can create a default registry. Neither is an importer
extra-file entitlement. Preserve the candidate baseline and verify the intended
inactive binding without calling manager load/create as a diagnostic repair.

## Private temporary retention

HTTP route `routes/workspaces.ts` writes compressed body to
`(process.env.TMPDIR || os.tmpdir())/clawmax-workspace-import-*/workspace.zip`.
The importer separately creates `os.tmpdir()/clawmax-workspace-zip-*` and extracts
the full root there. Both contain sensitive workspace material. Neither code path
has success/failure `finally` removal. Failures can retain partial extraction and,
after copy starts, partial or complete destination material. No supported import
status/reconcile/temp cleanup endpoint is provided. A worker must retain its own
bounded operation state and reviewed cleanup/custody policy; do not scan/delete
arbitrary matching temporary directories. This packet does not authorize cleanup.

## Evidence boundary

Existing e486 fixture checks seven roundtrip file byte matches, group-history
readability, inactive selection, duplicate destination refusal, executable-mode
loss, and registry-save orphan/cached-versus-disk divergence. It does not establish
an exhaustive file-set verifier, deployed HTTP behavior, physical nofollow envelope,
or crash consistency. No new run was performed for this packet. A passing new
file/binding verifier still ends at RECONNECT_REQUIRED; agent registration,
credentials, owner activation (which syncs workflows), chat/history acceptance and
cutover remain separate.
