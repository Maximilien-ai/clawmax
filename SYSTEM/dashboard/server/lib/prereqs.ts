/**
 * Template prerequisites checker.
 * Validates that required skills, auth, and infrastructure are available
 * before deploying a template.
 */
import { execSync } from 'child_process'
import fs from 'fs'
import path from 'path'
import os from 'os'
import { getConfiguredGatewayPort, isGatewayConfigured, isGatewayRunning } from './gateway-rpc'
import { readGatewayPluginVerificationFailure } from './gateway-plugin-diagnostics'
import { getDashboardEnvRaw, getSystemProviderKeys, getUserDefaultProviderKeys, isManagedRuntime } from './dashboard-env'
import { getWorkspaceGitHubToken, readWorkspaceIntegrationConfig } from './workspace-integrations'
import { getSkillById, listAvailableSkills } from './skills'
import { detectRuntimeStatuses, resolveWorkspaceRuntime } from './agent-runtime'

export interface PrereqCheck {
  id: string
  label: string
  status: 'pass' | 'fail' | 'warn'
  message: string
  fixHint?: string
  category: 'infrastructure' | 'auth' | 'skill' | 'keys' | 'tooling'
}

export interface PrereqExpectation {
  id: string
  label: string
  status: 'ready' | 'limited'
  message: string
}

export interface PrereqResult {
  ready: boolean
  checks: PrereqCheck[]
  expectations: PrereqExpectation[]
  summary: { pass: number; fail: number; warn: number }
}

export type GitHubAuthMode = 'token' | 'gh' | 'none'

interface TemplatePrereqOptions {
  useGithub?: boolean
  githubRepo?: string
  useSenso?: boolean
  sensoContextLabel?: string
  useWorkspaceFs?: boolean
}

function commandExists(command: string): boolean {
  try {
    execSync(`command -v ${command}`, { stdio: 'pipe', shell: '/bin/bash' })
    return true
  } catch {
    return false
  }
}

export function getGhAuthStatusOutput(): { ok: boolean; output: string } {
  try {
    const output = execSync('gh auth status 2>&1', { encoding: 'utf-8', stdio: 'pipe', shell: '/bin/bash' }).toString()
    return { ok: true, output }
  } catch (err: any) {
    const output = `${err?.stdout?.toString?.() || ''}\n${err?.stderr?.toString?.() || ''}`.trim()
    return { ok: false, output }
  }
}

export function isGhAuthenticated(output: string): boolean {
  const normalized = output.toLowerCase()
  return (
    /\blogged in to\b/.test(normalized) ||
    normalized.includes('account ') ||
    normalized.includes('active account') ||
    normalized.includes('token scopes:')
  )
}

export function hasRepoScope(output: string): boolean {
  const normalized = output.toLowerCase()
  return normalized.includes("'repo'") || normalized.includes(' repo') || normalized.includes('scopes: repo')
}

export function buildGitHubAuthChecks(commandAvailable: boolean, output: string): PrereqCheck[] {
  if (!commandAvailable) {
    return [
      {
        id: 'github-auth',
        label: 'GitHub CLI',
        status: 'fail',
        message: 'gh CLI not installed',
        fixHint: 'Install GitHub CLI, then run: gh auth login',
        category: 'auth'
      },
      {
        id: 'gh-issues',
        label: 'GitHub Issues (repo scope)',
        status: 'fail',
        message: 'gh CLI not installed',
        fixHint: 'Install GitHub CLI, then run: gh auth login',
        category: 'auth'
      },
    ]
  }

  if (!isGhAuthenticated(output)) {
    return [
      {
        id: 'github-auth',
        label: 'GitHub CLI authenticated',
        status: 'fail',
        message: 'gh CLI is installed but not authenticated',
        fixHint: 'Run: gh auth login',
        category: 'auth'
      },
      {
        id: 'gh-issues',
        label: 'GitHub Issues (repo scope)',
        status: 'fail',
        message: 'Issue and PR coordination require GitHub auth first',
        fixHint: 'Run: gh auth login',
        category: 'auth'
      },
    ]
  }

  if (!hasRepoScope(output)) {
    return [
      {
        id: 'github-auth',
        label: 'GitHub CLI authenticated',
        status: 'pass',
        message: 'gh CLI installed and authenticated',
        category: 'auth'
      },
      {
        id: 'gh-issues',
        label: 'GitHub Issues (repo scope)',
        status: 'fail',
        message: 'gh CLI is authenticated, but repo scope could not be confirmed',
        fixHint: 'Run: gh auth refresh -s repo',
        category: 'auth'
      },
    ]
  }

  return [
    {
      id: 'github-auth',
      label: 'GitHub CLI authenticated',
      status: 'pass',
      message: 'gh CLI installed and authenticated',
      category: 'auth'
    },
    {
      id: 'gh-issues',
      label: 'GitHub Issues (repo scope)',
      status: 'pass',
      message: 'gh CLI has repo scope for issue management',
      category: 'auth'
    },
  ]
}

export function getGitHubTokenFromEnv(): string | undefined {
  const token = process.env.GITHUB_TOKEN?.trim() || process.env.GH_TOKEN?.trim() || getWorkspaceGitHubToken() || ''
  return token || undefined
}

export function getGitHubAuthMode(): GitHubAuthMode {
  if (getGitHubTokenFromEnv()) return 'token'
  if (isManagedRuntime(getDashboardEnvRaw())) return 'none'
  return commandExists('gh') ? 'gh' : 'none'
}

export function buildGitHubTokenChecks(repo?: string): PrereqCheck[] {
  const normalizedRepo = repo?.trim()
  return [
    {
      id: 'github-auth',
      label: 'GitHub runtime token',
      status: 'pass',
      message: 'Runtime GitHub token is configured for hosted/cloud execution',
      category: 'auth'
    },
    {
      id: 'gh-issues',
      label: 'GitHub Issues (repo access)',
      status: normalizedRepo ? 'pass' : 'warn',
      message: normalizedRepo
        ? `GitHub token mode ready for ${normalizedRepo}`
        : 'GitHub token is configured, but no default repository is set yet',
      fixHint: normalizedRepo ? undefined : 'Set owner/repo in Workspaces Integrations or the template context step',
      category: 'auth'
    },
  ]
}

export function buildManagedRuntimeGitHubChecks(): PrereqCheck[] {
  return [
    {
      id: 'github-auth',
      label: 'GitHub runtime token',
      status: 'fail',
      message: 'This hosted runtime needs GITHUB_TOKEN or GH_TOKEN for GitHub issue and PR workflows',
      fixHint: 'Set GITHUB_TOKEN or GH_TOKEN in the runtime env, then recheck status',
      category: 'auth'
    },
    {
      id: 'gh-issues',
      label: 'GitHub Issues (repo access)',
      status: 'fail',
      message: 'GitHub issue workflows are unavailable until a runtime token is configured',
      fixHint: 'Set GITHUB_TOKEN or GH_TOKEN and keep a default owner/repo configured',
      category: 'auth'
    },
  ]
}

export function checkGitHubCliPrereqs(): PrereqCheck[] {
  const commandAvailable = commandExists('gh')
  const authStatus = commandAvailable ? getGhAuthStatusOutput() : { ok: false, output: '' }
  return buildGitHubAuthChecks(commandAvailable, authStatus.output)
}

export function checkGitHubPrereqs(options: { repo?: string } = {}): PrereqCheck[] {
  const mode = getGitHubAuthMode()
  if (mode === 'token') {
    return buildGitHubTokenChecks(options.repo)
  }
  if (mode === 'none' && isManagedRuntime(getDashboardEnvRaw())) {
    return buildManagedRuntimeGitHubChecks()
  }
  return checkGitHubCliPrereqs()
}

// Skills that require specific auth or infrastructure
const SKILL_REQUIREMENTS: Record<string, { label: string; check: () => PrereqCheck }> = {
  'github': {
    label: 'GitHub CLI',
    check: () => checkGitHubPrereqs().find((check) => check.id === 'github-auth')!
  },
  'gh-issues': {
    label: 'GitHub Issues',
    check: () => checkGitHubPrereqs().find((check) => check.id === 'gh-issues')!
  },
}

export function checkTemplatePrereqs(template: {
  agents?: Array<{ id: string; skills?: string[] }>
  workflows?: Array<{ id: string }>
}, options: TemplatePrereqOptions = {}): PrereqResult {
  const checks: PrereqCheck[] = []
  const seen = new Set<string>()
  const expectations: PrereqExpectation[] = []
  const integrationConfig = readWorkspaceIntegrationConfig()
  const availableSkillNames = new Set<string>()
  const availableSkillIds = new Set<string>()
  for (const skill of listAvailableSkills()) {
    availableSkillNames.add(skill.name)
    if (skill.id) {
      availableSkillIds.add(skill.id)
    }
  }
  const preferredModel = integrationConfig.preferredModel?.trim()

  // ── Infrastructure checks ──
  // OpenClaw CLI
  try {
    execSync('command -v openclaw', { stdio: 'pipe', shell: '/bin/bash' })
    checks.push({ id: 'openclaw-cli', label: 'OpenClaw CLI', status: 'pass', message: 'Installed', category: 'infrastructure' })
  } catch {
    checks.push({ id: 'openclaw-cli', label: 'OpenClaw CLI', status: 'fail', message: 'Not installed — agents cannot be started', fixHint: 'Run: npm install -g openclaw', category: 'infrastructure' })
  }

  // Gateway
  if (isGatewayConfigured()) {
    const gatewayStatus = isGatewayRunning()
    if (gatewayStatus.running) {
      checks.push({ id: 'gateway', label: 'Gateway', status: 'pass', message: `Running on port ${gatewayStatus.port} (skills enabled)`, category: 'infrastructure' })
    } else {
      const pluginFailure = readGatewayPluginVerificationFailure()
      if (pluginFailure) {
        checks.push({
          id: 'gateway',
          label: 'Gateway',
          status: 'fail',
          message: pluginFailure.summary,
          fixHint: pluginFailure.hint,
          category: 'infrastructure',
        })
      } else {
        checks.push({ id: 'gateway', label: 'Gateway', status: 'warn', message: `Configured on port ${gatewayStatus.port ?? getConfiguredGatewayPort() ?? 'unknown'} but not running — skills will not work`, fixHint: 'Run: openclaw gateway restart', category: 'infrastructure' })
      }
    }
  } else {
    checks.push({ id: 'gateway', label: 'Gateway', status: 'warn', message: 'Not configured — agents will chat but cannot use skills', fixHint: 'Run: openclaw config set gateway.mode local && openclaw gateway restart', category: 'infrastructure' })
  }

  // Non-openclaw agent runtimes (claude / droid) — informational only. OpenClaw remains the
  // default runtime and the check above already gates readiness for it.
  for (const status of detectRuntimeStatuses(resolveWorkspaceRuntime())) {
    if (status.id === 'openclaw') continue
    checks.push({
      id: `${status.id}-cli`,
      label: status.label,
      status: status.installed ? 'pass' : 'warn',
      message: status.installed
        ? `Installed${status.version ? ` (${status.version})` : ''}`
        : 'Not installed — only needed if agents are pinned to this runtime',
      fixHint: status.installed ? undefined : status.installHint,
      category: 'infrastructure',
    })
  }

  // ── API Keys ──
  const systemKeys = getSystemProviderKeys()
  const userKeys = getUserDefaultProviderKeys()
  const hasSystemKeys = !!(systemKeys.openai || systemKeys.anthropic || systemKeys.gemini)
  const hasUserKeys = !!(userKeys.openai || userKeys.anthropic || userKeys.gemini)
  const hasOllamaPath = !!(integrationConfig.ollamaBaseUrl?.trim() && integrationConfig.ollamaDefaultModel?.trim())
  const hasPreferredModel = !!preferredModel
  const hasExecutionPath = hasSystemKeys || hasUserKeys || hasOllamaPath || hasPreferredModel

  if (hasOllamaPath) {
    checks.push({
      id: 'execution-path',
      label: 'Execution Model Path',
      status: 'pass',
      message: `Ollama default ready (${integrationConfig.ollamaDefaultModel})`,
      category: 'keys'
    })
  } else if (hasPreferredModel) {
    checks.push({
      id: 'execution-path',
      label: 'Execution Model Path',
      status: 'pass',
      message: `Workspace preferred model configured (${preferredModel})`,
      category: 'keys'
    })
  } else if (hasSystemKeys) {
    checks.push({ id: 'execution-path', label: 'Execution Model Path', status: 'pass', message: 'System keys configured', category: 'keys' })
  } else if (hasUserKeys) {
    checks.push({ id: 'execution-path', label: 'Execution Model Path', status: 'pass', message: 'User default keys configured', category: 'keys' })
  } else {
    checks.push({
      id: 'execution-path',
      label: 'Execution Model Path',
      status: 'warn',
      message: 'No shared execution model is configured yet — browser keys can still work for apply and manual runs',
      fixHint: 'Set a preferred model in Workspaces Integrations if you want shared background execution too',
      category: 'keys'
    })
  }

  // ── Per-skill checks ──
  const allSkills = new Set<string>()
  for (const agent of template.agents || []) {
    for (const skill of agent.skills || []) {
      allSkills.add(skill)
    }
  }

  if (options.useGithub) {
    const githubRepo = options.githubRepo?.trim() || integrationConfig.githubDefaultRepo?.trim()
    allSkills.add('github')
    allSkills.add('gh-issues')
    checks.push(...checkGitHubPrereqs({ repo: githubRepo }))
    if (!githubRepo) {
      checks.push({
        id: 'github-repo',
        label: 'GitHub repository',
        status: 'warn',
        message: 'GitHub coordination is enabled, but no repo is configured for this apply',
        fixHint: 'Set owner/repo in the Context step before applying',
        category: 'tooling'
      })
    } else {
      checks.push({
        id: 'github-repo',
        label: 'GitHub repository',
        status: 'pass',
        message: `GitHub repo ready: ${githubRepo}`,
        category: 'tooling'
      })
    }
  }

  if (options.useSenso) {
    const contextLabel = options.sensoContextLabel?.trim() || integrationConfig.sensoContextLabel?.trim()
    checks.push({
      id: 'senso-context',
      label: 'Senso shared context',
      status: contextLabel ? 'pass' : 'warn',
      message: contextLabel
        ? `Senso context ready: ${contextLabel}`
        : 'Senso enabled, but no preferred context label is set',
      fixHint: contextLabel ? undefined : 'Add a Senso folder/context in the Context step or Workspaces Integrations',
      category: 'tooling'
    })
    checks.push({
      id: 'senso-auth-preview',
      label: 'Senso auth',
      status: 'warn',
      message: 'Senso auth is browser-local in this preview flow — verify it in Workspaces Integrations before running workflows',
      fixHint: 'Open Workspaces Integrations and validate Senso before applying',
      category: 'auth'
    })
  }

  if (options.useWorkspaceFs) {
    checks.push({
      id: 'workspace-files',
      label: 'Workspace file coordination',
      status: commandExists('openclaw') ? 'pass' : 'fail',
      message: commandExists('openclaw')
        ? 'Workspace files will be available to agents through the shared workspace'
        : 'OpenClaw CLI is not installed, so shared workspace file coordination will not work',
      fixHint: commandExists('openclaw') ? undefined : 'Install openclaw before applying file-heavy templates',
      category: 'tooling'
    })
  }

  for (const skillId of allSkills) {
    if (!availableSkillNames.has(skillId) && !availableSkillIds.has(skillId) && !getSkillById(skillId)) {
      checks.push({
        id: `skill-available:${skillId}`,
        label: `Skill available: ${skillId}`,
        status: 'warn',
        message: `Skill "${skillId}" is not currently installed in this workspace catalog`,
        fixHint: 'Install or sync the skill before applying if the workflow depends on it',
        category: 'skill'
      })
    }
  }

  for (const skillId of allSkills) {
    if ((skillId === 'github' || skillId === 'gh-issues') && !options.useGithub) {
      continue
    }
    const req = SKILL_REQUIREMENTS[skillId]
    if (req) {
      const check = req.check()
      if (seen.has(check.id)) continue
      seen.add(check.id)
      checks.push(check)
    }
  }

  const usesSkills = allSkills.size > 0
  expectations.push({
    id: 'agent-execution',
    label: 'Agent execution',
    status: hasExecutionPath ? 'ready' : 'limited',
    message: hasExecutionPath
      ? 'Agents should be able to run with the current model/auth configuration'
      : 'Agents may apply successfully but block when they try to execute'
  })
  if (usesSkills) {
    const gatewayStatus = isGatewayRunning()
    expectations.push({
      id: 'tool-using-agents',
      label: 'Tool-using agents',
      status: gatewayStatus.running ? 'ready' : 'limited',
      message: gatewayStatus.running
        ? 'Skill-enabled agents should be able to use their tools'
        : 'Agents can still respond, but tool actions are likely to fail until the gateway is running'
    })
  }
  if (options.useGithub) {
    const githubRepo = options.githubRepo?.trim() || integrationConfig.githubDefaultRepo?.trim()
    const githubReady = checks.some((check) => check.id === 'github-auth' && check.status === 'pass')
    expectations.push({
      id: 'github-coordination',
      label: 'GitHub coordination',
      status: githubReady && !!githubRepo ? 'ready' : 'limited',
      message: githubReady && !!githubRepo
        ? `Issues/PR coordination should work in ${githubRepo}`
        : 'GitHub is enabled, but issue/PR coordination is likely to degrade until GitHub auth and repo setup are complete'
    })
  }
  if (options.useSenso) {
    const contextLabel = options.sensoContextLabel?.trim() || integrationConfig.sensoContextLabel?.trim()
    expectations.push({
      id: 'senso-memory',
      label: 'Senso memory & evidence',
      status: contextLabel ? 'ready' : 'limited',
      message: contextLabel
        ? `Senso context will be seeded under ${contextLabel}`
        : 'Senso is enabled, but users should expect context setup friction until a folder/context is chosen'
    })
  }
  if (options.useWorkspaceFs) {
    expectations.push({
      id: 'workspace-files-summary',
      label: 'Workspace file coordination',
      status: commandExists('openclaw') ? 'ready' : 'limited',
      message: commandExists('openclaw')
        ? 'Agents should be able to write drafts and intermediate artifacts into the shared workspace'
        : 'Shared workspace file tasks are likely to fail until the local runtime is installed'
    })
  }

  // ── Summary ──
  const pass = checks.filter(c => c.status === 'pass').length
  const fail = checks.filter(c => c.status === 'fail').length
  const warn = checks.filter(c => c.status === 'warn').length

  return {
    ready: fail === 0,
    checks,
    expectations,
    summary: { pass, fail, warn },
  }
}
