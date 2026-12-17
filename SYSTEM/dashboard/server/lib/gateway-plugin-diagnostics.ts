import fs from 'fs'

export interface GatewayPluginVerificationDiagnostic {
  code: 'gateway_plugin_verification_failed'
  plugins: string[]
  requiresCapabilityConsent: boolean
  hasCorruptedPackage: boolean
  summary: string
  hint: string
}

const MAX_TAIL_BYTES = 16 * 1024
const MAX_PLUGINS = 8
const PLUGIN_VERIFICATION_MARKER = 'OpenClaw plugin verification failed'
const GATEWAY_READY_PATTERNS = [
  /listening on ws:\/\//i,
  /gateway listening/i,
  /gateway authenticated readiness verified/i,
]

export function getGatewayLogPath(): string {
  return process.env.CLAWMAX_GATEWAY_LOG?.trim() || '/tmp/openclaw-gateway.log'
}

function readTail(filePath: string, maxBytes = MAX_TAIL_BYTES): string | null {
  let fd: number | null = null
  try {
    const stat = fs.statSync(filePath)
    if (!stat.isFile() || stat.size === 0) return null
    const length = Math.min(stat.size, maxBytes)
    const offset = Math.max(0, stat.size - length)
    const buffer = Buffer.alloc(length)
    fd = fs.openSync(filePath, 'r')
    const bytesRead = fs.readSync(fd, buffer, 0, length, offset)
    return buffer.subarray(0, bytesRead).toString('utf-8')
  } catch {
    return null
  } finally {
    if (fd !== null) {
      try { fs.closeSync(fd) } catch {}
    }
  }
}

export function extractFailingPluginIds(text: string): string[] {
  const seen = new Set<string>()
  const regex = /Plugin\s+"([a-zA-Z0-9@/_.-]{1,80})"/g
  let match: RegExpExecArray | null
  while ((match = regex.exec(text)) !== null) {
    const id = match[1]
    if (id && !seen.has(id)) {
      seen.add(id)
      if (seen.size >= MAX_PLUGINS) break
    }
  }
  return Array.from(seen)
}

export function formatPluginVerificationSummary(
  plugins: string[],
  requiresCapabilityConsent: boolean,
  hasCorruptedPackage: boolean,
): { summary: string; hint: string } {
  const pluginPhrase = plugins.length === 1
    ? ` for plugin "${plugins[0]}"`
    : plugins.length > 1
      ? ` for plugins ${plugins.map((id) => `"${id}"`).join(', ')}`
      : ''

  const reasons: string[] = []
  if (requiresCapabilityConsent) reasons.push('requires explicit capability consent')
  if (hasCorruptedPackage) reasons.push('corrupted or missing managed plugin package files')

  const reasonSuffix = reasons.length > 0 ? ` (${reasons.join(' and ')})` : ''
  const summary = `OpenClaw plugin verification failed${pluginPhrase}${reasonSuffix}.`

  const primaryPlugin = plugins[0]
  if (requiresCapabilityConsent && primaryPlugin) {
    const repairStep = hasCorruptedPackage
      ? `run 'openclaw plugins install ${primaryPlugin} --accept-capabilities' or 'openclaw update repair'`
      : `run 'openclaw plugins enable ${primaryPlugin} --accept-capabilities' or 'openclaw plugins install ${primaryPlugin} --accept-capabilities'`
    return {
      summary,
      hint: `Review the plugin's declared capabilities and ${repairStep} (or disable/uninstall "${primaryPlugin}"), then restart the gateway.`,
    }
  }

  if (requiresCapabilityConsent) {
    return {
      summary,
      hint: `Review plugin capabilities and run 'openclaw plugins enable <plugin> --accept-capabilities' or 'openclaw update repair' (or disable/uninstall the plugin), then restart the gateway.`,
    }
  }

  if (hasCorruptedPackage) {
    return {
      summary,
      hint: `Run 'openclaw update repair' or reinstall/disable the affected plugin${primaryPlugin ? ` ("${primaryPlugin}")` : ''}, then restart the gateway.`,
    }
  }

  return {
    summary,
    hint: `Inspect the gateway log and run 'openclaw update repair' or resolve the failing plugin configuration, then restart the gateway.`,
  }
}

/**
 * Inspects a bounded gateway log tail for a recent OpenClaw plugin verification
 * failure. Returns only sanitized, structured metadata — never raw log output.
 */
export function parseGatewayPluginVerificationLog(content: string): GatewayPluginVerificationDiagnostic | null {
  if (!content) return null
  const lastIndex = content.lastIndexOf(PLUGIN_VERIFICATION_MARKER)
  if (lastIndex === -1) return null

  const afterFailure = content.slice(lastIndex)
  if (GATEWAY_READY_PATTERNS.some((pattern) => pattern.test(afterFailure))) {
    return null
  }

  // Include the Doctor warnings block immediately preceding the latest
  // "OpenClaw plugin verification failed" summary, without bleeding into an
  // earlier attempt's errors.
  const lookbackStart = Math.max(0, lastIndex - 2048)
  const preceding = content.slice(lookbackStart, lastIndex)
  const prevBoundary = Math.max(
    preceding.lastIndexOf('Resolve the plugin verification errors above'),
    preceding.lastIndexOf(PLUGIN_VERIFICATION_MARKER),
  )
  const windowStart = prevBoundary !== -1 ? lookbackStart + prevBoundary : lookbackStart
  const relevantSlice = content.slice(windowStart)

  const plugins = extractFailingPluginIds(relevantSlice)
  const requiresCapabilityConsent = /requires capability consent|--accept-capabilities/i.test(relevantSlice)
  const hasCorruptedPackage = /failed to parse package\.json|missing-package-json|missing-package-dir|JsonFileReadError|package\.json is missing/i.test(relevantSlice)
  const { summary, hint } = formatPluginVerificationSummary(plugins, requiresCapabilityConsent, hasCorruptedPackage)

  return {
    code: 'gateway_plugin_verification_failed',
    plugins,
    requiresCapabilityConsent,
    hasCorruptedPackage,
    summary,
    hint,
  }
}

export function readGatewayPluginVerificationFailure(logPath = getGatewayLogPath()): GatewayPluginVerificationDiagnostic | null {
  const tail = readTail(logPath)
  if (!tail) return null
  return parseGatewayPluginVerificationLog(tail)
}
