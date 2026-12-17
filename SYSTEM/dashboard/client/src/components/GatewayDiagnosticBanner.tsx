import React from 'react'

export interface GatewayDiagnosticBannerConfig {
  code: 'gateway_plugin_verification_failed'
  plugins: string[]
  requiresCapabilityConsent?: boolean
  hasCorruptedPackage?: boolean
  summary: string
  hint: string
}

export function GatewayDiagnosticBanner({
  diagnostic,
  onOpenDoctor,
  onDismiss,
}: {
  diagnostic: GatewayDiagnosticBannerConfig
  onOpenDoctor?: () => void
  onDismiss?: () => void
}) {
  return (
    <div
      role="alert"
      className="border-y border-red-300 bg-red-100 px-4 py-3 text-sm text-red-950 shadow-sm dark:border-red-900/70 dark:bg-red-950/70 dark:text-red-50"
    >
      <div className="mx-auto flex max-w-6xl flex-wrap items-start gap-3">
        <span className="mt-0.5 shrink-0 rounded bg-red-700 px-2 py-0.5 text-[10px] font-semibold uppercase tracking-wide text-white dark:bg-red-500 dark:text-red-950">
          blocked
        </span>
        <div className="min-w-0 flex-1">
          <div className="font-semibold">Gateway Blocked by Plugin Verification</div>
          <div className="mt-1 whitespace-pre-wrap break-words font-medium">{diagnostic.summary}</div>
          <div className="mt-1 break-words text-xs opacity-90">{diagnostic.hint}</div>
        </div>
        <div className="flex shrink-0 items-center gap-2">
          {onOpenDoctor && (
            <button
              type="button"
              onClick={onOpenDoctor}
              className="rounded-md bg-red-700 px-3 py-1.5 text-xs font-medium text-white transition-colors hover:bg-red-800 dark:bg-red-500 dark:text-red-950 dark:hover:bg-red-400"
            >
              Open Doctor
            </button>
          )}
          {onDismiss && (
            <button
              type="button"
              onClick={onDismiss}
              aria-label="Dismiss gateway diagnostic banner"
              className="rounded px-1.5 py-1 text-base leading-none opacity-75 transition-opacity hover:opacity-100"
            >
              ×
            </button>
          )}
        </div>
      </div>
    </div>
  )
}
