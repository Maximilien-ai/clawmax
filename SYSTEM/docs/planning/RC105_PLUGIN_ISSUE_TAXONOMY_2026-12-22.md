# RC105 plugin-aware issue taxonomy v1 — diagnostic source preparation

This prepares source for independent review. It is not an SDK/image release,
observer, profile reader, execution grant, compatibility result or repair.
RC105 promotion and another release remain held until both actual issues are
understood. No actual owner issue payload was classified in this work.

## Deliverable and binding

Pure library: [rc105-plugin-issue-taxonomy.mjs](https://github.com/Maximilien-ai/clawmax/blob/3ae8ec4177988fc7884e722f29abdaea87f25eb3/SYSTEM/diagnostics/rc105-plugin-issue-taxonomy.mjs).
Synthetic tests: [rc105-plugin-issue-taxonomy.test.mjs](https://github.com/Maximilien-ai/clawmax/blob/3ae8ec4177988fc7884e722f29abdaea87f25eb3/SYSTEM/diagnostics/rc105-plugin-issue-taxonomy.test.mjs).
It exports `classifyRc105PluginIssues`; it has no imports, CLI handler, filesystem,
network, subprocess, logging or credential operations. Nothing is installed into
or changed in immutable RC105.

Caller supplies already authorized, bounded JSON-decoded data:
`{binding, validation: {valid:false, issues:[...]}}`. The required binding is the
exported `RC105_BINDING`: public source86f0cb2c8278ab0604cdfd287d9525a908817348,
upstream SDK c074824a27c96d3983043f9eeb33823cd1772d8c, combined image index
sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e.
The binding is a caller assertion, not an attestation: an approved caller must
independently establish the actual input/image provenance. Matching strings alone
never establish that a profile was checked or that any read is authorized.

Output contains only fixed `taxonomy`, `status`, capped `total`, `truncated`, and
sorted `counts:[{subcode,scope,count}]`. It never returns identities, hashes of
identities, paths, messages, values, allowed-value lists, source locations, raw
error objects, input ordering or inferred distinct-plugin counts. Unknown fields
and warning arrays are not inspected. Only the supplied `issues` array is counted.

## Fixed whitelist

Rules match conservative scopes plus anchored pinned emitter templates. Dynamic
text is used only privately for matching and is never emitted. Unusual identifier
forms, control characters, oversized input, unexpected wrappers or new templates
remain unclassified rather than being guessed from keywords.

| Fixed subcode | Pinned source rule represented; not an inferred remedy |
| --- | --- |
| CONFIGURED_PATH_UNAVAILABLE | `plugins.load.paths` and registry wrapper for `plugin path not found:`; unavailable in the observed namespace, not proof the owner's original path is absent |
| EXPLICIT_MEMORY_SELECTION_UNRESOLVED | Explicit `plugins.slots.memory`, direct `plugin not found:` template |
| EXPLICIT_MEMORY_SELECTION_BLOCKED | Explicit memory slot, direct `plugin present but blocked:` template with its fixed instruction suffix |
| PLUGIN_SCHEMA_ABSENT | Entry-root issue and exact `plugin schema missing for` template, with local identity consistency |
| MANIFEST_LOOKUP_FAILED | Correlated registry issue with `plugin manifest not found:` body; does not distinguish all underlying path/read causes |
| MANIFEST_SAFETY_REJECTED | Correlated registry issue with `unsafe plugin manifest path:` body |
| MANIFEST_PARSE_REJECTED | Correlated registry issue with `failed to parse plugin manifest:` body |
| MANIFEST_OBJECT_REQUIRED | Correlated registry issue with exact `plugin manifest must be an object` body |
| MANIFEST_CONTRACT_REJECTED | Correlated registry issue with `plugin manifest invalid |` body; does not claim which inner contract failed |
| NORMALIZED_ID_COLLISION | Correlated registry issue with the pinned normalized-ID collision template |
| UNCLASSIFIED | No unique whitelisted match, malformed row, unsupported identity shape, bound/control-character rejection or otherwise ambiguous input |
| OUT_OF_SCOPE | Outside the immutable startup guard's plugin-policy/discovery family; causes an INCOMPLETE report |

Fixed scopes are LOAD_PATHS, ENTRY, ALLOW, DENY, MEMORY_SLOT,
CONTEXT_ENGINE_SLOT and OTHER. These are source-schema categories, never actual
plugin IDs or arbitrary slot names. Two counts can refer to one underlying plugin
through multiple references. No code assigns an issue to Cognee.

The immutable guard prioritizes secret/source/plugin-config-schema classes before
`path.startsWith("plugins.")`. The library retains this precedence. A bare
`plugins` path is outside that bucket and is not silently reclassified. Missing
entry/allow/deny references are often warnings in the pinned SDK; the library does
not promote the warnings or classify direct stale-entry warning templates as
blocking missing-plugin issues.

## Source anchors and conservative limits

Pinned upstream SDK c074824a27c96d3983043f9eeb33823cd1772d8c:

- `src/config/validation-plugin-config.ts`: `pushMissingPluginIssue`, explicit
  memory-slot branch, and the missing-config-schema issue emitter.
- `src/config/validation-plugin-registry.ts`: explicit reference-path selection
  and registry diagnostic-to-issue promotion. This constructor drops the original
  diagnostic `code`; the library does not invent unavailable typed codes or join
  unrelated warnings to errors.
- `src/plugins/discovery-availability.ts`: configured-path unavailable template.
- `src/plugins/manifest.ts`: manifest lookup, safety, parse and object checks.
- `src/plugins/manifest-registry-build.ts`: invalid-contract and normalized-ID
  collision emitters. Version-compatibility warnings are not guessed as error causes.
- Public RC105 source86f0cb2c, `SYSTEM/patch-openclaw-startup-validation.mjs`:
  aggregate family precedence and bounded startup diagnostic.

The inspected emitter files were checked unchanged against pinned c074824. The
module is deliberately non-exhaustive: fallback UNCLASSIFIED is required for
unrecognized discovery, SDK, ownership, trust or policy diagnostics. It does not
infer a specific missing dependency, link, private plugin or owner setting.

Processing bounds: at most999 issues; path2048 characters; message8192;
errorCode128. Reports over the issue cap return INCOMPLETE with truncated=true
without processing rows. Overall input capture/JSON parsing limits belong to the
reviewed caller. Accessors/serialization hooks are not used to obtain fields;
JSON-data objects are the supported input, not arbitrary executable JS/Proxy objects.
No input/exception is stringified into a result.

Statuses CLASSIFIED/PARTIAL/UNCLASSIFIED describe diagnostic pattern coverage,
never validation success or permission. INCOMPLETE also covers missing/different
bindings, green/missing result envelopes, empty/oversized issue sets or an
out-of-family issue. Every non-fully classified result remains a diagnostic hold;
even fully classified results do not authorize repair, retry or another release.
Copy completeness and the distinction between an owner-profile condition and a
copy/image-environment condition still require separate approved evidence.

## Review and execution boundary

Ten focused synthetic tests pass: all mapped emitter patterns, same-plugin/two-rule
counts, unknown/ambiguous messages, family precedence, warning exclusion, binding
and malformed-input refusal, bounds, deterministic aggregation, unchanged inputs,
accessor/serialization-hook avoidance and no dynamic text in output. Node syntax
and git diff checks pass. No owner fixture or runtime image is executed.

Independent source review is requested before any caller integration. An approved
local caller may use this only on already permitted issue data, with the
[full preserved-copy completeness/confinement contract](RC105_PRESERVED_COPY_VALIDATION_CONTRACT_2026-12-22.md)
intact. The library supplies none of that envelope and grants no new capture,
profile read, provider resolution, native execution, observer, queued action or
cache-prefetch authority. Raw inputs and intermediate identifiers remain local.

The [actual MBP14 finding](RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md)
still has no actual rule subcodes. Preparing this taxonomy does not diagnose the
two actual issues or weaken the current hold.

## Captured evidence availability and time boundary

CLI confirms that individual issue subcodes are UNAVAILABLE in the captured
aggregate receipt. The library cannot expand `issueCount:2` and a family label
into issue rows; that input returns INCOMPLETE with no classified rows. Its total
of zero in that case means no supplied rows were classified, not that the original
startup had zero issues. Keep the original reported count two separately; never
manufacture two placeholder rows, substitute fixture results, or infer causes.
The synthetic aggregate-refusal test brings the focused suite to eleven tests.

A post-rollback copy is not the failed-attempt snapshot. Any source-only inventory
plan should distinguish the following **from already authorized receipts**, not
by executing a new scan: selected config/include graph; interpolation/dotenv facts;
consistent database snapshot; explicit/global/managed-npm/workspace plugin roots;
entrypoint transformation boundary; candidate runtime/user/SDK identity; and
required local credential-path facts. For each static category, report only
existing / absent / unavailable, failure-time / pre-attempt / post-rollback /
unestablished relation, and completeness established / incomplete / unknown.
No raw paths, IDs, file values, raw diagnostics or profile fingerprints are needed.
Where the receipt does not establish a fact, mark it unavailable/unknown.

Missing inputs require a minimal, separately reviewed capture/confinement plan
and the appropriate owner grant before any new read or execution. Even a later
complete copy can establish only its own time-bound facts; it cannot silently
reconstruct lost failure-time state. The library does not collect those inputs,
build an observer, prefetch an image or authorize any capture. An additional
no-profile manifest reader cannot identify the two actual profile issues and is
not part of this deliverable. All retry/promotion/new-release holds remain intact.


Independent Web review approved frozen classifier source
3ae8ec4177988fc7884e722f29abdaea87f25eb3 in its JSON-data-only library scope;
a clean git-archive export passed eleven tests and pinned emitter checks. That
approval does not approve caller integration, capture/provenance, confinement,
profile reads, execution, retry or a release. The actual historical issue codes
remain unavailable.
