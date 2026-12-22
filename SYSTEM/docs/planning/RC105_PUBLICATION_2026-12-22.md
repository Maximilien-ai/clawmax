# RC105 immutable release packet

**Status:** [RC105 prerelease published](https://github.com/Maximilien-ai/clawmax/releases/tag/v2.0.0-test-rc105) at 2026-12-22T13:08:12Z after all required source, image, native and mirror gates passed. Stable GitHub latest remains v1.9.12; customer acceptance is separate.

Version/tag: `2.0.0-test-rc105` / `v2.0.0-test-rc105`. Cognee is disabled by default for this and future RCs unless explicitly changed by the owner; existing explicit opt-ins/outs remain intact.

## Exact sources

- Public image and acceptance script: `86f0cb2c8278ab0604cdfd287d9525a908817348`.
- Combined image and native validation workflow: `d6740e5034eaa1b4bd1f8bd38799997fe07b727e`.
- Public mirror workflow: `1c7e79bb61cace6132b8990b239ff5b271a3d032`; private mirror workflow: `d6740e5034eaa1b4bd1f8bd38799997fe07b727e`.

## Immutable image identities

| Image | Index | AMD64 child | ARM64 child |
| --- | --- | --- | --- |
| Public | `sha256:1410f4c1c71f7a1e21f315e8275bef02a704c59f2700f4f35cf3da0ce0ab2cc8` | `sha256:0db00f93e403f712daca4572f21483564e9bebc01ea75f4f73dcc4ab740a6b03` | `sha256:76082372485901c0d8d2ecc0a7aa999259f576e89e65daee685ee1be989720a9` |
| Combined | `sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e` | `sha256:f70f7f18167f0bdf3109631ad72ac9ce404cf7b74cd05e86be6f73504bba86d5` | `sha256:76cc42303c5f6ce321e01cd91d1b0c207d726e483e03cf43cd487af5c136dea4` |

Both combined platforms were independently verified to extend the exact corresponding public base layers, with matching packaged version and public source label.

## Gates and original evidence

| Gate | Evidence/result |
| --- | --- |
| Full local integration/validation | 589/589; wrapper exits 0; coverage statements/lines 82.36%, branches 81.05%, functions 85.63%; all unchanged 80% thresholds |
| Pinned Node 24.22.3 source CI | [50952371962](https://github.com/Maximilien-ai/clawmax/actions/runs/50952371962), SUCCESS, 448/448, coverage 81.57% statements/lines, 80.96% branches, 85.10% functions |
| Tag CI | [50958275432](https://github.com/Maximilien-ai/clawmax/actions/runs/50958275432), SUCCESS |
| Original public publisher | [50958297131](https://github.com/Maximilien-ai/clawmax/actions/runs/50958297131), SUCCESS; both native builds, registry smokes and populated lifecycle jobs |
| Original combined publisher | [50969829135](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50969829135), SUCCESS; validators, host runtime, build and native registry smokes |
| Final combined native acceptance | [51063011021](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/51063011021), SUCCESS on both AMD64 and ARM64; actual packaged three-layout functionality and two authenticated boots per layout verified in both job logs |
| Source archive | [50958275437](https://github.com/Maximilien-ai/clawmax/actions/runs/50958275437), SUCCESS; downloaded checksum, embedded source, SDK patch and corrected entrypoint verified |

Original `gcp-mirror-target` artifacts from each publisher were downloaded and strictly checked for exact version, digest, source, run and workflow. They remain the publication authorities; this packet summarizes their evidence.

Actual public mirror [50965947542](https://github.com/Maximilien-ai/clawmax/actions/runs/50965947542) and private mirror [50972112865](https://github.com/Maximilien-ai/clawmax-plugins/actions/runs/50972112865) passed. Each pair of actual region-job JSON receipts verifies the same index as above, AMD64+ARM64 and pullVerified=true:

- Public: `us-east1-docker.pkg.dev/clawmax-ai/clawmax-public/clawmax-dashboard` and `us-west1-docker.pkg.dev/clawmax-ai/clawmax-public/clawmax-dashboard`.
- Combined: `us-east1-docker.pkg.dev/clawmax-ai/clawmax-private/clawmax-plugins` and `us-west1-docker.pkg.dev/clawmax-ai/clawmax-private/clawmax-plugins`.

Archive: `clawmax-v2.0.0-test-rc105.tar.gz`, SHA-256 `390a51b5b9935b49f225cf178689b96c754aaec55961a58afcb9f73df14ac5ef`. Installer not executed.

## Functional scope and security limits

Regression fails against original RC103 with byte-identical config. Equivalent core-snapshot drift checks, separate bounded invalid-full refusal and real authored/environment/selection drift protection pass six real SDK scenarios plus 127 upstream config/recovery cases. Forty default-policy cases, three real SDK Cognee installation layouts, actual-plugin mock ingest/search/get/denial, fresh per-boot plugin health hooks and authenticated boots pass. Supplemental compiled-runtime upgrades preserve actual SDK journal keys, native credentials and encrypted Dashboard broker data with synthetic owner state.

Fresh December 22 public npm audits: four production Dashboard Moderate entries (archiver, readdir-glob, minimatch, semver), eleven full-graph Moderate entries including those four, zero High/Critical; Cognee zero. Dashboard audits exit 1 for Moderates; Cognee exits 0. Dashboard owns remediation review by December 27. No inherited waiver carries forward. These findings exclude assembled OS/SBOM, separate SDK/CLI/private-plugin dependency graphs, external services and arbitrary owner-installed globals; this is not a complete image security audit.

Earlier stale-dependency full-suite attempt failed and remains retained separately; the final clean lockfile run passed. Earlier RC104 publisher failure and native success remain historical evidence; neither qualifies RC105.

## Operational boundary

RC103 and RC104 source tags and original image bytes were reverified unchanged. Stable 1.9.12/latest remain unchanged. No RC104.1 tag/image was created.

Publication is separate from catalog approval and installed-profile acceptance. CLI qualifies MBP14 first, then MBA13. Paid follows only after its separate protection requirements; TE retains its separate window. No fleet dispatch, protection/restore or customer acceptance is implied. Actual MBP14 invalidity and live Cognee embedding/graph acceptance remain unconfirmed; Cognee uses the owner-authorized mock.


## Post-publication MBP14 hold

CLI/Web subsequently report that the actual MBP14 RC105 canary exited on full
plugin validation: two issues in PLUGIN_POLICY_OR_DISCOVERY. It is not accepted.
No manual repair/retry is reported; recovery to RC102 is reported in progress,
not independently verified healthy by Dashboard. Automated publication evidence
above remains historical; it does not override this customer-profile failure.
See [the bounded source finding](RC105_MBP14_PLUGIN_VALIDATION_FINDING_2026-12-22.md).
Further promotion and another release are held pending diagnosis of the two rules.
