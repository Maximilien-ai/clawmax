# RC105 default-off correction — qualification history

Updated December 21, 2026 local (December 22 UTC). RC105 was published as a prerelease on December22 at13:08:12UTC after all
required automated gates passed. The entries below retain chronological evidence;
[the publication packet](RC105_PUBLICATION_2026-12-22.md) is the current result.
Customer-profile acceptance remains separate.

## Why a forward patch candidate

The owner requires Cognee disabled by default for this and every future RC unless
explicitly requested otherwise, preserving existing explicit opt-ins and opt-outs.
RC104 source `7e8c6222111880cfeed6319493a9b4a3241a9e7a` defaults the generated
fallback off, but an existing global installation without an enablement entry
still reports `enabled: true`, `status: loaded` in actual SDK discovery. Merely
installing/configuring a backend is not enablement consent. RC104 therefore remains
unqualified for this policy even though its native generic acceptance passed.

RC104's tag and both uploaded architecture manifests are occupied and immutable;
no parent index was published. Corrected bytes require a new immutable candidate. The owner selected RC105,
superseding the unpublished RC104.1 name. No RC104.1 tag or image was created.
RC103's original tags/image bytes remain unchanged and its actual MBP14 startup
failure remains rejected. [RC104 history](RC104_QUALIFICATION_2026-12-21.md) retains
the original publisher failure and subsequent native classification separately.

## Focused source and review

- Default-off runtime: `3a0a6ba7607b08b4cbb273846cb18d94ab099457`.
- Stronger layout/actual-gateway fixtures: `65fecfd26b34beeecd5f7aa97c7628aec7d4a021`.
- Per-boot observation correction: `1341ae876d971a9950ad58bb7c996acd76f56d91`.
- [PR 472](https://github.com/Maximilien-ai/clawmax/pull/472), branch
  `fix/rc104-cognee-default-off`; merged/frozen candidate is `86f0cb2c8278ab0604cdfd287d9525a908817348`.

The entrypoint applies unset enablement defaults to bundled fallback, explicit,
global extensions and managed npm selections. It preserves explicit boolean
values and allowlist/slot choices, backend config and installed package bytes.
Invalid authored enablement values remain for normal validation; no silent repair
is introduced. Existing deny/global-disable policy still governs activation.

The maintained startup scope correction from RC104 remains: equivalent core
snapshots establish drift, invalid full validation has a separate bounded refusal,
and real authored/environment/selection drift still stops startup. The exact
MBP14 invalidity class remains unknown; there is no safe-retry claim.

## Validation

| Gate | Evidence |
| --- | --- |
| Regression on original RC104 | Fails extensions/missing enablement assertion; separate actual SDK probe reports enabled/loaded |
| Config transform cases | 40/40 across four layouts; missing entries, missing/empty entry, backend-only, explicit true/false, allowlist/slots and invalid values |
| Existing entrypoint suite and builder/packaging | Pass |
| Actual compiled SDK layout fixtures on 1341ae87 | All three pass: default-off inventory; explicitly enabled actual-plugin mock ingest/search/get/denial; two authenticated boots with a new mock-health hook on each boot |
| Hook-counter regression | 2/2 pass, including two calls in boot 0 and no new calls in boot 1 |
| Independent review | Web independently approves runtime 3a0a6ba7, final tests 1341ae87 and actual compiled managed fixture |
| Full local integration/validation/coverage | PASS on frozen 86f0cb2c: 589/589, wrapper exit 0; coverage statements/lines 82.36%, branches 81.05%, functions 85.63%, unchanged all-80% gates. Prior stale-dependency failure retained separately |
| Pinned-runtime source CI | [50952371962](https://github.com/Maximilien-ai/clawmax/actions/runs/50952371962), SUCCESS on frozen86f0cb2c:448/448, coverage81.57% statements/lines,80.96% branches,85.10% functions; pre-merge50951227969 superseded/cancelled |
| Immutable publication, both architectures, combined and mirrors | Public publisher50958297131 SUCCESS, public two-region mirror50965947542 SUCCESS; matching combined50969829135 in progress |
| RC105 native published-image authenticated startup/persistence | Public AMD64/ARM64 PASS in50958297131; combined native acceptance pending |
| CLI MBP14, MBA13 and Paid acceptance | Not performed; not implied by publication |

The managed-npm test fixture now includes the host SDK peer link created by the
normal installer. Earlier missing-link failures are retained as fixture fidelity
failures; no peer audit or installed owner state was changed. Gateway tests use
an explicit local mock and disable session capture. Direct module functionality
and actual gateway plugin hooks are separately asserted. These tests do not
establish live embedding/graph backend acceptance.

Separate stronger compiled RC103-to-RC104 local probes already passed actual SDK
journal-key byte preservation, native credential readback and encrypted Dashboard
broker readback for explicit/extensions/managed layouts. Their source/runtime
scope is retained in RC104 history; they do not substitute for new image gates.

## Workflow qualification and immutable boundaries

[PR 471](https://github.com/Maximilien-ai/clawmax/pull/471), validation source
`a963e4fb636f1055b8137939e5d207e0480917ec`, moves publisher and registry checks to
native runners and adds guarded reconciliation of existing immutable children.
For a new RC105 build the normal build path is intended, without reconciliation
inputs. The old RC104 reconciliation must not be activated. Twenty-one local
publication contracts pass. Initial image-action CI passed at a90642c5; final-head
CI 50950307120 failed synthetic artifact download visibility and only that failed
synthetic job passed on attempt 2. Attempt 1 remains a failed artifact-visibility
observation; this does not rewrite its result. PR 471 merged normally into 86f0cb2c. No image rebuild is part of that retry.

Private [workflow-only PR 12](https://github.com/Maximilien-ai/clawmax-plugins/pull/12)
at `484097540bb4eaeecf7bbb45fb26e68e671c26a4` admits full numeric RC patch tag refs
in the existing native acceptance gate. Exact digest and both-platform admission
remain required. Input contracts and existing root image suite pass; normal
review, all normal private validation/runtime checks and CodeQL passed; PR 12
merged normally at `d6740e5034eaa1b4bd1f8bd38799997fe07b727e`. No private
implementation was changed or copied public.

Before tagging: freeze the final source after approved workflow changes, complete
required source/integration/validation/coverage gates, verify displayed/API version,
then dispatch normal public and matching combined publishers. Record exact public,
combined and validation sources; original successful publisher receipts; parent and
platform digests; actual pulls from both admitted mirror regions; native startup
and persistence evidence. Do not overwrite RC104 or RC103 tags/bytes.

## Security and operational limits

Dependency lockfiles are unchanged from the recorded RC104 audits: four production
Dashboard Moderate entries, eleven full-graph Moderate entries including those
four, zero Cognee findings, zero High/Critical in those public npm graphs. Fresh audits on frozen 86f0cb2c repeat those counts: raw production/full Dashboard
audit exits 1 for Moderate findings; Cognee exits 0. Bind final image evidence
after publication. TypeScript passes. Rendered/API version `2.0.0-test-rc105` is verified after the full run,
using an isolated Dashboard and headless Chrome. The earlier RC104.1 version
check remains separate historical evidence. Dashboard owns Moderate remediation
review by December 27. These counts exclude assembled OS/SBOM, separately installed
SDK/CLI/private-plugin graphs, external services and arbitrary owner installations.
No previous waiver or security acceptance automatically carries forward.

Stable 1.9.12/latest remain unchanged. CLI qualifies MBP14 first, then MBA13; Paid
follows only after separate protection requirements. TechEquity needs its separate
window. No customer dispatch, repair, restart, protection or acceptance is implied.


## Clean dependency correction during final qualification

The first final local attempt exited 1: 572/589 passed and 17 failed, with old
archiver exports and a missing marked installation in the borrowed primary
node_modules tree. Its independent coverage report exceeded all unchanged 80%
gates, but that did not qualify the failed suite. The failed log and coverage
summary are retained separately. Installed the exact frozen candidate lockfile
with `npm ci`, then verified installed archiver/marked/c8 versions against that
lock and the required ZipArchive constructor. TypeScript and representative ZIP,
Markdown and initial-render failures now pass. The corrected full wrapper refuses
symlinked/borrowed dependencies and is rerunning with the same flags/thresholds.
Source/image bytes and lockfiles are unchanged. Pinned source CI has its own clean
installation and remains a separate gate.

Final-entrypoint 86f0cb2c supplemental old/new compiled-runtime probes now pass
all three layouts with initially missing enablement kept off, then explicit
opt-in functionality and two authenticated boots with fresh plugin health hooks.
Actual SDK journal-key bytes, native credential readback and encrypted Dashboard
broker readback remain preserved. Logs: `/private/tmp/clawmax-rc104-1-{explicit,extensions,managed-npm}-real-preservation-final.log`.


## Owner naming decision

The owner selected `2.0.0-test-rc105`. Candidate branch `release/rc105` points
to the unchanged frozen source `86f0cb2c8278ab0604cdfd287d9525a908817348`.
Existing source CI and full test execution continue on the same source. Their
earlier local RC104.1 environment and scratch log names remain historical
provenance; they are not relabeled as RC105 image or displayed-version acceptance.
No RC104.1 release/tag/image exists. The already merged private patch-tag workflow
support is retained but is no longer a prerequisite for the selected base RC105.
Normal tag/public+combined publication, native image acceptance and actual mirrors
will use RC105 after qualification. Cognee remains default-off for this and all
future RCs unless explicitly changed by the owner, preserving explicit choices.


## Final local source gate passed

The corrected full integration/validation run on unchanged frozen source86f0cb2c
exits0 with589/589 passing. Coverage is82.36% statements/lines,81.05% branches
and85.63% functions; all unchanged80% thresholds pass without a reporter retry.
The raw log retains its earlier RC104.1 scratch name and local version setting.
After completion the ignored local environment was changed to RC105; actual API
and rendered desktop header both report2.0.0-test-rc105. No source code or
published identity was changed for that local check. Local Node is24.19.0; pinned
Node24.22.3 source CI50952371962 remains separately required before tagging.

Evidence: `/private/tmp/clawmax-rc105-source-local-receipt.json`,
`/private/tmp/clawmax-rc104-1-final-validation.log`, and
`/private/tmp/clawmax-rc105-version-desktop.png`. Earlier stale-dependency failed
run/coverage remain retained and are not counted as passing qualification.


## Immutable tag and normal publisher dispatch

All final source gates passed before tagging. Pinned Node24.22.3 CI50952371962
passes448/448 with all unchanged80% coverage gates. Local full589/589 and RC105
API/rendered identity pass separately. Final preflight confirmed unused public/
combined RC105 parent identities and absent Git tag; candidate branch remained86.
Created the GitHub prerelease as a draft with latest=false, then pushed
`v2.0.0-test-rc105` once at `86f0cb2c8278ab0604cdfd287d9525a908817348`.
The maintained helper verified the exact remote tag, passed dry-run and dispatched
the normal public publisher once: [50958297131](https://github.com/Maximilien-ai/clawmax/actions/runs/50958297131),
created02:54:55UTC December22. No reconciliation inputs or old104 reuse were used.

Native public publisher expectation:45–60minutes. Check around its midpoint and
completion window, then additional sparse checks only as warranted. Tag CI
50958275432 and Release Assets50958275437 run separately. The draft must remain
unpublished until normal public/combined/native/mirror gates and original receipts
are complete. Matching combined source must be reconfirmed at dispatch; expected
main metadata source is d6740e5034eaa1b4bd1f8bd38799997fe07b727e.

No RC104.1 tag/image was created. RC103/RC104 and stable1.9.12/latest remain
unchanged. Publication does not approve catalog/canary/customer operations.


Release Assets50958275437 completed successfully. Downloaded all draft assets;
verified archive checksum `390a51b5b9935b49f225cf178689b96c754aaec55961a58afcb9f73df14ac5ef`, embedded Git source86f0cb2c,
startup patch presence and exact corrected entrypoint SHA-256a41c9a4b.
Receipt: `/private/tmp/clawmax-rc105-release-assets-receipt.json`. The installer
was not executed. Source archive qualification does not qualify an image.


## Public image qualified; matching combined publisher started

Normal public publisher [50958297131](https://github.com/Maximilien-ai/clawmax/actions/runs/50958297131)
completed SUCCESS. Both native builds, both registry smokes, both native lifecycle
acceptance jobs, parent manifest and publication provenance passed. Tag-triggered
CI50958275432 also completed SUCCESS on exact source86f0cb2c.

Original `gcp-mirror-target` artifact was downloaded and strictly checked: version
2.0.0-test-rc105, image source86f0cb2c8278ab0604cdfd287d9525a908817348,
run50958297131, workflow Test Container Image. Public index:
`sha256:1410f4c1c71f7a1e21f315e8275bef02a704c59f2700f4f35cf3da0ce0ab2cc8`.

Public platform manifests, independently read with matching source/version labels:

- AMD64: `sha256:0db00f93e403f712daca4572f21483564e9bebc01ea75f4f73dcc4ab740a6b03`.
- ARM64: `sha256:76082372485901c0d8d2ecc0a7aa999259f576e89e65daee685ee1be989720a9`.

Actual public mirror [50965947542](https://github.com/Maximilien-ai/clawmax/actions/runs/50965947542)
completed SUCCESS. Parsed only the two actual region-job JSON receipts, excluding
contract fixtures: us-east1/us-west1 destinations under clawmax-public, same exact
index above, both architectures, pullVerified=true. Mirror workflow source is
1c7e79bb61cace6132b8990b239ff5b271a3d032, separate from image source.
Receipt: `/private/tmp/clawmax-rc105-public-mirror-receipts.json`.

Reconfirmed reviewed private main d6740e5034eaa1b4bd1f8bd38799997fe07b727e
and absence of another manual combined publisher. Dispatched the normal matching
private publisher once with base_tag=image_tag=2.0.0-test-rc105:
[50969829135](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50969829135),
created04:11:53UTC December22, actual source d6740e50. Expected20–30minutes;
check near midpoint and completion. Original combined receipt/index, both native
combined acceptance jobs, actual private mirrors and final source/layer/security
binding remain required. The GitHub prerelease stays a draft; no customer dispatch.


## Combined image and mirrors passed; final native gate running

Normal combined publisher50969829135 completed SUCCESS on reviewed private source
d6740e5034eaa1b4bd1f8bd38799997fe07b727e: validate, host runtime acceptance,
build, both native registry-smoke jobs and original mirror receipt all passed.
Strictly verified original receipt binds version2.0.0-test-rc105, that private
source, actual run50969829135 and workflow Private ClawMax Plugins Image to index
`sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e`.
Combined platform manifests:

- AMD64: `sha256:f70f7f18167f0bdf3109631ad72ac9ce404cf7b74cd05e86be6f73504bba86d5`.
- ARM64: `sha256:76cc42303c5f6ce321e01cd91d1b0c207d726e483e03cf43cd487af5c136dea4`.

Actual private mirror50972112865 completed SUCCESS. Both actual region-job JSON
receipts match that index, both architectures and pullVerified=true under
us-east1/us-west1 clawmax-private/clawmax-plugins. Final read-only OCI verification
confirms both combined platforms extend the exact corresponding public base
layers, packaged RC105 version matches, and public source label is86f0cb2c.
Stable1.9.12/latest, RC103 indexes/platforms and RC104 original architecture bytes
and absent parent index were reverified unchanged; all three Git tags remain pinned.

Dispatched normal private native-image-acceptance once on reviewed main source
d6740e50 with exact combined digest and public_ref=refs/tags/v2.0.0-test-rc105:
[51063011021](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/51063011021),
created12:56:22UTC December22. Expected10–15minutes. Both native populated-state
startup/persistence jobs must pass before publishing the GitHub draft.

Fresh December22 public npm audits repeat4production Dashboard Moderate entries,
11full including those4, zero High/Critical; Cognee zero. Raw Dashboard audits
exit1 for Moderate findings; Cognee exits0. Existing graph/image/service exclusions
and December27 review deadline remain. No inherited whole-image waiver is claimed.


## Final automated qualification complete

Native combined acceptance51063011021 completed SUCCESS on both platforms at
reviewed workflow source d6740e50. Original job receipt and logs are retained.
Both logs contain actual packaged explicit/extensions/managed-npm passes,
inactive default registration and six total two-authenticated-boot fixtures,
in addition to generic populated persistence/startup acceptance. All required
engineering gates now pass. Exact immutable sources/indexes/children/mirrors,
security limits and operational boundaries are in
[the release packet](RC105_PUBLICATION_2026-12-22.md).


Published RC105 at2026-12-22T13:08:12Z with prerelease=true and latest=false.
Verified isDraft=false and GitHub latest=v1.9.12. All image/source identities remain
pinned. Final result: [publication packet](RC105_PUBLICATION_2026-12-22.md).
