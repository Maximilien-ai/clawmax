import test from 'node:test'
import assert from 'node:assert/strict'
import { classifyRc105PluginIssues as classify, RC105_BINDING, SUBCODES, LIMITS } from './rc105-plugin-issue-taxonomy.mjs'
const issue = (path, message, extra = {}) => ({ path, message, ...extra })
const run = issues => classify({ binding: RC105_BINDING, validation: { valid: false, issues } })
const single = row => run([row]).counts[0]?.subcode
const id = 'synthetic-private-marker-4829'
const root = '/synthetic/owner-private-marker-4829'
const wrapped = body => issue(`plugins.entries.${id}`, `plugin ${id}: ${body}`)

test('pinned emitter rules map only to approved constants', () => {
  const cases = [
    [issue('plugins.load.paths', `plugin: plugin path not found: ${root}`), 'CONFIGURED_PATH_UNAVAILABLE'],
    [issue('plugins.slots.memory', `plugin not found: ${id}`), 'EXPLICIT_MEMORY_SELECTION_UNRESOLVED'],
    [issue('plugins.slots.memory', `plugin present but blocked: ${id} (see preceding plugin warning; source: ${root}; fix the blocked plugin path instead of removing config)`), 'EXPLICIT_MEMORY_SELECTION_BLOCKED'],
    [issue(`plugins.entries.${id}`, `plugin schema missing for ${id}`), 'PLUGIN_SCHEMA_ABSENT'],
    [wrapped(`plugin manifest not found: ${root}`), 'MANIFEST_LOOKUP_FAILED'],
    [wrapped(`unsafe plugin manifest path: ${root} (synthetic)`), 'MANIFEST_SAFETY_REJECTED'],
    [wrapped(`failed to parse plugin manifest: ${root}`), 'MANIFEST_PARSE_REJECTED'],
    [wrapped('plugin manifest must be an object'), 'MANIFEST_OBJECT_REQUIRED'],
    [wrapped('plugin manifest invalid | synthetic contract'), 'MANIFEST_CONTRACT_REJECTED'],
    [wrapped(`plugin ids "${id}", "${id.toUpperCase()}" collide as normalized id "${id}"; refusing all colliding plugins`), 'NORMALIZED_ID_COLLISION'],
  ]
  for (const [row, expected] of cases) {
    const result = run([row]);assert.equal(result.status, 'CLASSIFIED');assert.equal(single(row), expected)
    assert(!JSON.stringify(result).includes(id));assert(!JSON.stringify(result).includes(root))
  }
})
test('two rules may refer to one plugin, without emitting identity or distinct-plugin counts', () => {
  const result = run([wrapped('plugin manifest not found: '+root), issue('plugins.slots.memory','plugin not found: '+id)])
  assert.equal(result.total,2);assert.equal(result.counts.length,2);assert.equal(result.status,'CLASSIFIED')
  assert.deepEqual(Object.keys(result).sort(),['counts','status','taxonomy','total','truncated'])
  assert(!JSON.stringify(result).includes(id));assert(!('plugins' in result))
})
test('unrecognized and ambiguous messages remain unclassified, not keyword guessed', () => {
  for (const row of [wrapped('synthetic bad SDK phrase'),wrapped('prefix plugin manifest not found: '+root),issue(`plugins.entries.${id}`,'plugin not found: '+id),issue('plugins.load.paths','plugin: plugin manifest must be an object'),issue(`plugins.entries.${id}`,'plugin other-id: plugin manifest not found: '+root),issue('plugins.slots.memory','plugin not found: opaque id with spaces')]) {
    assert.equal(single(row),'UNCLASSIFIED')
  }
  assert.equal(run([wrapped('unknown'),wrapped('plugin manifest must be an object')]).status,'PARTIAL')
})
test('guard family precedence and bare plugins paths are not silently reclassified', () => {
  for (const row of [issue(`plugins.entries.${id}.config.key`,'invalid config: synthetic'),issue('plugins','plugin: synthetic'),issue('gateway.auth','synthetic'),issue('plugins.allow','synthetic',{errorCode:'SECRET_UNAVAILABLE'}),issue('plugins.allow','synthetic',{errorCode:'CONFIG_SOURCE_INVALID'})]) {
    assert.equal(single(row),'OUT_OF_SCOPE');assert.equal(run([row]).status,'INCOMPLETE')
  }
})
test('warnings, green payloads, missing/different bindings and malformed roots do not classify', () => {
  const row = wrapped('plugin manifest must be an object')
  for (const input of [null,[],{}, {binding:RC105_BINDING,validation:{valid:true,warnings:[row]}},{binding:{...RC105_BINDING,sdkSource:'wrong'},validation:{valid:false,issues:[row]}},{binding:RC105_BINDING,validation:{valid:false,issues:[]}}]) assert.equal(classify(input).status,'INCOMPLETE')
})
test('bounds cap processing and oversized/controlled strings never leak', () => {
  assert.deepEqual(run(Array(LIMITS.issues+1).fill(null)),{taxonomy:'rc105-plugin-issue-v1',status:'INCOMPLETE',total:LIMITS.issues,truncated:true,counts:[]})
  for (const row of [wrapped('x'.repeat(LIMITS.messageChars+1)),issue('x'.repeat(LIMITS.pathChars+1),'bad'),wrapped('bad\n'+id),issue('plugins.allow','bad',{errorCode:'x'.repeat(129)})]) assert.equal(single(row),'UNCLASSIFIED')
})
test('aggregation is deterministic, bounded, and input objects are unchanged', () => {
  const rows=[wrapped('plugin manifest must be an object'),wrapped('unknown'),wrapped('plugin manifest must be an object')]
  const before=JSON.stringify(rows);assert.deepEqual(run(rows),run([...rows].reverse()));assert.equal(JSON.stringify(rows),before)
  const result=run(rows);assert.equal(result.counts.find(r=>r.subcode==='MANIFEST_OBJECT_REQUIRED').count,2)
  for(const row of result.counts){assert(SUBCODES.includes(row.subcode));assert.deepEqual(Object.keys(row).sort(),['count','scope','subcode'])}
})
test('accessors and serialization hooks are never invoked or reported', () => {
  let called=0
  const row=wrapped('plugin manifest must be an object');Object.defineProperty(row,'message',{get(){called++;throw Error(id)}})
  assert.equal(single(row),'UNCLASSIFIED')
  const second=wrapped('plugin manifest must be an object');Object.defineProperty(second,'errorCode',{get(){called++;return 'SECRET'}})
  assert.equal(single(second),'UNCLASSIFIED')
  const input={binding:RC105_BINDING,validation:{valid:false,issues:[row]},toJSON(){called++;throw Error(root)}}
  JSON.stringify(classify(input));assert.equal(called,0)
})
test('arbitrary diagnostic text cannot become an output field, subcode or exception', () => {
  for(const marker of ['token=synthetic-private','../synthetic/path','\u001b[31mprivate','plugin schema missing for fake','__proto__']){
    const result=run([wrapped(marker)])
    assert.equal(result.status,'UNCLASSIFIED');assert(!JSON.stringify(result).includes(marker))
  }
})
test('recognizable warnings are ignored rather than promoted into failed issue counts', () => {
  const result=classify({binding:RC105_BINDING,validation:{valid:false,issues:[wrapped('unknown')],warnings:[issue('plugins.slots.memory','plugin not found: '+id)]}})
  assert.equal(result.status,'UNCLASSIFIED');assert.equal(result.total,1);assert.equal(result.counts[0].subcode,'UNCLASSIFIED')
})
test('aggregate family/count receipts cannot be expanded into invented issue rows', () => {
  const result=classify({binding:RC105_BINDING,validation:{valid:false,issueCount:2,classes:['PLUGIN_POLICY_OR_DISCOVERY']}})
  assert.deepEqual(result,{taxonomy:'rc105-plugin-issue-v1',status:'INCOMPLETE',total:0,truncated:false,counts:[]})
})
