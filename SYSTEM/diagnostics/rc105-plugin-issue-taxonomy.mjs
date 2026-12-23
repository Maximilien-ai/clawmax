// Pure source-preparation library. No CLI, reads, logging, provider or runtime actions.
export const RC105_BINDING = Object.freeze({
  publicSource: '86f0cb2c8278ab0604cdfd287d9525a908817348',
  sdkSource: 'c074824a27c96d3983043f9eeb33823cd1772d8c',
  combinedIndex: 'sha256:2cbb9e9290c122da5f40d205bd52689c86e7597a36a4b8c45bb856ff5740cf2e',
})
export const SUBCODES = Object.freeze([
  'CONFIGURED_PATH_UNAVAILABLE', 'EXPLICIT_MEMORY_SELECTION_UNRESOLVED',
  'EXPLICIT_MEMORY_SELECTION_BLOCKED', 'PLUGIN_SCHEMA_ABSENT',
  'MANIFEST_LOOKUP_FAILED', 'MANIFEST_SAFETY_REJECTED', 'MANIFEST_PARSE_REJECTED',
  'MANIFEST_OBJECT_REQUIRED', 'MANIFEST_CONTRACT_REJECTED',
  'NORMALIZED_ID_COLLISION', 'UNCLASSIFIED', 'OUT_OF_SCOPE',
])
export const LIMITS = Object.freeze({ issues: 999, pathChars: 2048, messageChars: 8192, errorCodeChars: 128 })
const SCOPES = new Set(['LOAD_PATHS', 'ENTRY', 'ALLOW', 'DENY', 'MEMORY_SLOT', 'CONTEXT_ENGINE_SLOT', 'OTHER'])
const ID = /^[A-Za-z0-9][A-Za-z0-9._@/-]{0,127}$/
const controls = /[\u0000-\u001f\u007f]/
const accessor = Symbol('not-json-data')
const own = (object, key) => {
  const descriptor = Object.getOwnPropertyDescriptor(object, key)
  return !descriptor ? undefined : Object.hasOwn(descriptor, 'value') ? descriptor.value : accessor
}
const record = value => value !== null && typeof value === 'object'
  && (Object.getPrototypeOf(value) === Object.prototype || Object.getPrototypeOf(value) === null)
const text = (value, limit) => typeof value === 'string' && value.length <= limit && !controls.test(value)
const unknown = (scope = 'OTHER') => ({ subcode: 'UNCLASSIFIED', scope })
function scopeOf(path) {
  if (path === 'plugins.load.paths') return { scope: 'LOAD_PATHS' }
  if (path === 'plugins.allow') return { scope: 'ALLOW' }
  if (path === 'plugins.deny') return { scope: 'DENY' }
  if (path === 'plugins.slots.memory') return { scope: 'MEMORY_SLOT' }
  if (path === 'plugins.slots.contextEngine') return { scope: 'CONTEXT_ENGINE_SLOT' }
  if (path.startsWith('plugins.entries.')) {
    const id = path.slice('plugins.entries.'.length)
    if (ID.test(id)) return { scope: 'ENTRY', id }
  }
  return { scope: 'OTHER' }
}
function registryBody(message, scope, entryId) {
  // The pinned registry validator wraps diagnostics; it drops diagnostic.code.
  if (scope === 'LOAD_PATHS') {
    return message.startsWith('plugin: ') ? message.slice(8) : undefined
  }
  const boundary = message.indexOf(': ', 7)
  if (!message.startsWith('plugin ') || boundary < 0) return undefined
  const id = message.slice(7, boundary)
  if (!ID.test(id) || (scope === 'ENTRY' && id !== entryId)) return undefined
  return message.slice(boundary + 2)
}
function classifyIssue(issue) {
  if (!record(issue)) return unknown()
  const path = own(issue, 'path'), message = own(issue, 'message')
  const errorCode = own(issue, 'errorCode')
  if (!text(path, LIMITS.pathChars) || !text(message, LIMITS.messageChars)
      || (errorCode !== undefined && !text(errorCode, LIMITS.errorCodeChars))) return unknown()
  // Reproduce the immutable startup guard's family precedence, not a keyword guess.
  if ((errorCode || '').includes('SECRET') || errorCode === 'CONFIG_SOURCE_INVALID'
      || (path.startsWith('plugins.entries.') && (path.includes('.config.') || path.endsWith('.config')))
      || !path.startsWith('plugins.')) {
    return { subcode: 'OUT_OF_SCOPE', scope: 'OTHER' }
  }
  const { scope, id } = scopeOf(path)
  if (scope === 'OTHER') return unknown()
  if (scope === 'MEMORY_SLOT') {
    const missing = 'plugin not found: '
    if (message.startsWith(missing) && ID.test(message.slice(missing.length))) {
      return { subcode: 'EXPLICIT_MEMORY_SELECTION_UNRESOLVED', scope }
    }
    const blocked = 'plugin present but blocked: '
    const marker = ' (see preceding plugin warning'
    const end = '; fix the blocked plugin path instead of removing config)'
    const at = message.indexOf(marker, blocked.length)
    if (message.startsWith(blocked) && at > blocked.length && message.endsWith(end)
        && ID.test(message.slice(blocked.length, at))) {
      return { subcode: 'EXPLICIT_MEMORY_SELECTION_BLOCKED', scope }
    }
  }
  if (scope === 'ENTRY' && message === `plugin schema missing for ${id}`) {
    return { subcode: 'PLUGIN_SCHEMA_ABSENT', scope }
  }
  const body = registryBody(message, scope, id)
  if (body === undefined) return unknown(scope)
  if (scope === 'LOAD_PATHS') {
    const prefix = 'plugin path not found: '
    return body.startsWith(prefix) && body.length > prefix.length
      ? { subcode: 'CONFIGURED_PATH_UNAVAILABLE', scope } : unknown(scope)
  }
  // Exact pinned emitter prefixes; dynamic suffixes are never returned or interpreted.
  const prefixes = [
    ['plugin manifest not found: ', 'MANIFEST_LOOKUP_FAILED'],
    ['unsafe plugin manifest path: ', 'MANIFEST_SAFETY_REJECTED'],
    ['failed to parse plugin manifest: ', 'MANIFEST_PARSE_REJECTED'],
    ['plugin manifest invalid | ', 'MANIFEST_CONTRACT_REJECTED'],
  ]
  for (const [prefix, subcode] of prefixes) {
    if (body.startsWith(prefix) && body.length > prefix.length) return { subcode, scope }
  }
  if (body === 'plugin manifest must be an object') return { subcode: 'MANIFEST_OBJECT_REQUIRED', scope }
  if (body.startsWith('plugin ids ') && body.includes(' collide as normalized id ')
      && body.endsWith('; refusing all colliding plugins')) return { subcode: 'NORMALIZED_ID_COLLISION', scope }
  return unknown(scope)
}
const report = (status, total, counts = [], truncated = false) => ({
  taxonomy: 'rc105-plugin-issue-v1', status, total, truncated, counts,
})
/** Accepts only already-authorized, bounded, JSON-decoded CLI issue data. */
export function classifyRc105PluginIssues(input) {
  try {
    if (!record(input)) return report('INCOMPLETE', 0)
    const binding = own(input, 'binding'), validation = own(input, 'validation')
    if (!record(binding) || !record(validation)
        || !Object.entries(RC105_BINDING).every(([key, expected]) => own(binding, key) === expected)
        || own(validation, 'valid') !== false) return report('INCOMPLETE', 0)
    const issues = own(validation, 'issues')
    if (!Array.isArray(issues) || issues.length === 0) return report('INCOMPLETE', 0)
    if (issues.length > LIMITS.issues) return report('INCOMPLETE', LIMITS.issues, [], true)
    const groups = new Map()
    let matched = 0, outside = false
    for (let index = 0; index < issues.length; index++) {
      const row = classifyIssue(own(issues, String(index)))
      if (!SUBCODES.includes(row.subcode) || !SCOPES.has(row.scope)) return report('INCOMPLETE', 0)
      const key = row.subcode + ':' + row.scope
      const group = groups.get(key) || { subcode: row.subcode, scope: row.scope, count: 0 }
      group.count++; groups.set(key, group)
      if (row.subcode === 'OUT_OF_SCOPE') outside = true
      else if (row.subcode !== 'UNCLASSIFIED') matched++
    }
    const counts = [...groups.values()].sort((a, b) => (a.subcode + ':' + a.scope) < (b.subcode + ':' + b.scope) ? -1 : (a.subcode + ':' + a.scope) > (b.subcode + ':' + b.scope) ? 1 : 0)
    const status = outside ? 'INCOMPLETE' : matched === issues.length ? 'CLASSIFIED' : matched ? 'PARTIAL' : 'UNCLASSIFIED'
    return report(status, issues.length, counts)
  } catch {
    // Never stringify an input or propagate its exception/details to a caller log.
    return report('INCOMPLETE', 0)
  }
}
