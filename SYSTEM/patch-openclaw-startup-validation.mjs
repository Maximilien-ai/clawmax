#!/usr/bin/env node
import fs from 'node:fs'
import path from 'node:path'
import { createHash } from 'node:crypto'
import { pathToFileURL } from 'node:url'

const marker = '// ClawMax: compare core admission with core admission; validate full results separately.'
const functionStart = 'export async function recheckGatewayRunBootstrap('
const upstreamFunctionHash = '1c78dc96d36e2c5bfbb8bb4161763c64c277595f93eff13b83dccb8e36242b86'
const originalType = 'Pick<GatewayRunOpts, "allowUnconfigured" | "dev"> & { snapshot: ConfigFileSnapshot }'
const patchedType = 'Pick<GatewayRunOpts, "allowUnconfigured" | "dev"> & { snapshot: ConfigFileSnapshot; selectionSignature: string }'
const originalCapture = '          snapshot: lastGuardedGatewayRunSnapshot,\n          allowUnconfigured:'
const patchedCapture = '          snapshot: lastGuardedGatewayRunSnapshot,\n          selectionSignature: resolveGatewayConfigSelectionSignature(process.env),\n          allowUnconfigured:'

export const patchedRecheck = `export async function recheckGatewayRunBootstrap(
  params: GatewayRunGuardParams & { snapshot?: ConfigFileSnapshot },
): Promise<boolean> {
  // This callback may own a preparation lease. Throw so its finally can release it.
  const deferredExitRuntime: RuntimeEnv = {
    ...params.runtime,
    exit: (code) => { throw new ExitError(code); },
  };
  const prepared = preparedGatewayRunBootstrap;
  const expected = prepared?.snapshot;
  if (!expected || !prepared) {
    params.runtime.error("Refusing to run gateway state preparation without a prepared config snapshot. Retry startup.");
    throw new ExitError(1);
  }
  const rejectDrift = (change: string): never => {
    params.runtime.error(
      \`Refusing to run gateway state preparation because the selected config changed during startup (\${change}). Retry startup so the new config can be validated.\`,
    );
    throw new ExitError(1);
  };
  const assertSelection = () => {
    if (resolveGatewayConfigSelectionSignature(process.env) !== prepared.selectionSignature) {
      rejectDrift("config/state selection changed");
    }
  };
  assertSelection();
  ${marker}
  const currentCore = await readGuardedGatewayRunConfig({ ...params, runtime: deferredExitRuntime });
  if (!currentCore) return false;
  assertSelection();
  const coreChange = describeGatewayRunConfigChange(expected, currentCore);
  if (coreChange) rejectDrift(coreChange);

  const current = params.snapshot
    ? enforceGatewayRunFutureConfigGuard({ opts: params.opts, runtime: deferredExitRuntime, snapshot: params.snapshot })
      ? params.snapshot
      : null
    : currentCore;
  if (!current) return false;
  // The full snapshot can have another validity result, never another authored
  // revision or env resolution. Preserve admitted recovery's path allowance.
  const fullInputChange = describeConfigSnapshotInputChange(currentCore, current, {
    allowPathChange: params.snapshot !== undefined,
  });
  if (fullInputChange) rejectDrift(fullInputChange);
  assertSelection();
  const invalid = !currentCore.valid ? currentCore : !current.valid ? current : undefined;
  if (invalid) {
    const scope = invalid === currentCore ? "CORE" : "FULL";
    const issues = Array.isArray(invalid.issues) ? invalid.issues : [];
    const issueCount = Math.min(999, issues.length);
    const classes = new Set<string>();
    for (const issue of issues.slice(0, 999)) {
      const field = typeof issue.path === "string" ? issue.path : "";
      const code = typeof issue.errorCode === "string" ? issue.errorCode : "";
      classes.add(code.includes("SECRET") ? "SECRET_REFERENCE"
        : code === "CONFIG_SOURCE_INVALID" ? "CONFIG_SOURCE"
        : field.startsWith("plugins.entries.") && (field.includes(".config.") || field.endsWith(".config")) ? "PLUGIN_CONFIG_SCHEMA"
        : field.startsWith("plugins.") ? "PLUGIN_POLICY_OR_DISCOVERY"
        : "CONFIG_SCHEMA_OR_OTHER");
    }
    const classification = [...classes].sort().slice(0, 8).join(",") || "UNCLASSIFIED";
    // Issue messages/paths may contain private config values. Emit only a fixed
    // classification and bounded count; remain stopped and attempt no repair.
    params.runtime.error(
      \`OPENCLAW_STARTUP_\${scope}_VALIDATION_REJECTED: refusing gateway state preparation after \${scope.toLowerCase()} config validation failed (issues=\${issueCount}; classes=\${classification}). Gateway remains stopped. Inspect validation locally on a preserved copy; do not auto-repair or blindly retry.\`,
    );
    throw new ExitError(1);
  }
  return true;
}`

function replaceOnce(source, before, after) {
  if (source.split(before).length !== 2) throw new Error('Unsupported OpenClaw startup validation boundary')
  return source.replace(before, after)
}

export function patchStartupValidation(source) {
  const start = source.indexOf(functionStart)
  if (start < 0 || source.indexOf(functionStart, start + functionStart.length) >= 0) {
    throw new Error('Unsupported OpenClaw startup validation function')
  }
  const current = source.slice(start).trimEnd()
  if (source.includes(marker)) {
    if (current !== patchedRecheck || !source.includes(patchedType) || !source.includes(patchedCapture)) {
      throw new Error('Incomplete OpenClaw startup validation patch')
    }
    return source
  }
  if (createHash('sha256').update(current).digest('hex') !== upstreamFunctionHash) {
    throw new Error('Unsupported OpenClaw startup validation source; review upstream drift')
  }
  source = replaceOnce(source, originalType, patchedType)
  source = replaceOnce(source, originalCapture, patchedCapture)
  return source.slice(0, source.indexOf(functionStart)) + patchedRecheck + '\n'
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const root = process.argv[2]
  if (!root) throw new Error('Usage: patch-openclaw-startup-validation.mjs <OpenClaw source root>')
  const metadata = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'))
  if (metadata.version !== '2026.9.7') throw new Error('Review startup validation compatibility for this OpenClaw version')
  const target = path.join(root, 'src/cli/gateway-cli/pre-bootstrap.ts')
  const before = fs.readFileSync(target, 'utf8')
  const after = patchStartupValidation(before)
  if (after !== before) fs.writeFileSync(target, after)
  console.log('Verified OpenClaw startup validation scope guard; no runtime state was inspected or repaired')
}
