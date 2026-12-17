export interface GatewayDiagnosticsSignal {
  title: string
  detail: string
  hint: string
  severity: 'warning' | 'critical'
}

export interface GatewayDiagnosticsStatus {
  code?: string
  error?: string
  hint?: string
  plugins?: string[]
}

function includesAny(haystack: string, needles: string[]): boolean {
  return needles.some((needle) => haystack.includes(needle))
}

function extractPluginIds(raw: string, statusPlugins?: string[]): string[] {
  const seen = new Set<string>()
  for (const id of statusPlugins || []) {
    if (typeof id === 'string' && /^[a-zA-Z0-9@/_.-]{1,80}$/.test(id)) {
      seen.add(id)
    }
  }
  const regex = /[Pp]lugin\s+"([a-zA-Z0-9@/_.-]{1,80})"/g
  let match: RegExpExecArray | null
  while ((match = regex.exec(raw)) !== null) {
    if (match[1]) seen.add(match[1])
  }
  return Array.from(seen).slice(0, 8)
}

export function detectGatewayDiagnostics(logs: string[], status?: GatewayDiagnosticsStatus | null): GatewayDiagnosticsSignal | null {
  const rawCombined = `${logs.join('\n')}\n${status?.error || ''}`
  const combined = rawCombined.toLowerCase()

  const hasPluginVerificationFailure =
    status?.code === 'gateway_plugin_verification_failed' ||
    combined.includes('openclaw plugin verification failed')

  if (hasPluginVerificationFailure) {
    const plugins = extractPluginIds(rawCombined, status?.plugins)
    const needsConsent = includesAny(combined, ['requires capability consent', 'requires explicit capability consent', '--accept-capabilities'])
    const hasCorruptPackage = includesAny(combined, ['failed to parse package.json', 'missing-package-json', 'missing-package-dir', 'jsonfilereaderror', 'corrupted or missing managed plugin package'])
    const pluginLabel = plugins.length === 1
      ? `plugin "${plugins[0]}"`
      : plugins.length > 1
        ? `plugins ${plugins.map((id) => `"${id}"`).join(', ')}`
        : 'one or more installed plugins'

    const detail = status?.error?.trim() && status.code === 'gateway_plugin_verification_failed'
      ? status.error.trim()
      : needsConsent && hasCorruptPackage
        ? `The OpenClaw gateway refused to start because ${pluginLabel} requires explicit capability consent and has corrupted or missing managed package files.`
        : needsConsent
          ? `The OpenClaw gateway refused to start because ${pluginLabel} requires explicit capability consent.`
          : hasCorruptPackage
            ? `The OpenClaw gateway refused to start because ${pluginLabel} has corrupted or missing managed package files.`
            : `The OpenClaw gateway refused to start because plugin verification failed for ${pluginLabel}.`

    const primaryPlugin = plugins[0]
    const defaultHint = needsConsent && primaryPlugin
      ? `Review the plugin's declared capabilities and run 'openclaw plugins ${hasCorruptPackage ? 'install' : 'enable'} ${primaryPlugin} --accept-capabilities' or 'openclaw update repair' (or disable/uninstall "${primaryPlugin}"), then restart the gateway.`
      : needsConsent
        ? `Review plugin capabilities and run 'openclaw plugins enable <plugin> --accept-capabilities' or 'openclaw update repair' (or disable/uninstall the plugin), then restart the gateway.`
        : `Inspect the gateway log and run 'openclaw update repair' or resolve the failing plugin configuration, then restart the gateway.`

    return {
      title: 'Gateway Blocked by Plugin Verification',
      detail,
      hint: status?.hint?.trim() || defaultHint,
      severity: 'critical',
    }
  }

  const hasTokenMismatch = includesAny(combined, ['token_mismatch', 'gateway token mismatch', 'reason=token_mismatch'])
  const hasConfigRestart = includesAny(combined, [
    'config change requires gateway restart',
    'received sigusr1; restarting',
    'config change detected; evaluating reload',
  ])
  const hasPortConflict = includesAny(combined, [
    'gateway already running',
    'port 18789 is already in use',
    'address already in use',
  ])
  const hasWebsocketDrop = includesAny(combined, [
    'websocket close 1006',
    'gateway connection closed',
    'connection closed before status completed',
  ])

  if ((hasConfigRestart && hasPortConflict) || (hasTokenMismatch && hasPortConflict)) {
    return {
      title: 'Gateway Restart Loop Detected',
      detail: 'The runtime is restarting the gateway while another process is still bound to the gateway port. Token mismatch is likely a follow-on symptom after the gateway bounce, not the primary fault.',
      hint: 'Treat this as runtime supervisor/process-management instability. Check sidecar restart logic, PID ownership, and port 18789 conflicts.',
      severity: 'critical',
    }
  }

  if (hasTokenMismatch && hasWebsocketDrop) {
    return {
      title: 'Gateway Session Drift Detected',
      detail: 'The dashboard is seeing token/session mismatch after the gateway connection drops. This usually means the runtime bounced or reloaded underneath an active session.',
      hint: 'Check runtime logs for gateway restart, config reload, or supervisor churn around the same timestamp.',
      severity: 'warning',
    }
  }

  if (hasConfigRestart) {
    return {
      title: 'Gateway Reload During Active Use',
      detail: 'The runtime is reloading gateway config while the dashboard is actively using the gateway.',
      hint: 'Check which process owns gateway field changes and whether the runtime is reloading too aggressively.',
      severity: 'warning',
    }
  }

  return null
}
