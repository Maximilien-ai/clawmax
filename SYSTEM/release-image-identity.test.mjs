import test from 'node:test'
import assert from 'node:assert/strict'
import { preflight, verify, COGNEE4, PROTECTED, prepareDefaultPromotion, verifyDefaultPromotion } from './release-image-identity.mjs'
const digest = 'sha256:' + '1'.repeat(64)
function options() {
  const refs = new Map([['1.9.9', { digest }], ['1.9.10-test-cognee4', { digest: COGNEE4 }]])
  return { refs, input: { version: '1.9.11', packageVersion: '1.9.11', lockVersion: '1.9.11', lockRootVersion: '1.9.11', source: 'a'.repeat(40), publishLatest: 'false', inspect: async ref => refs.get(ref) || null } }
}
test('preflight records existing tags and absence without exposing credentials', async () => {
  const { input } = options(); const result = await preflight(input)
  assert.deepEqual(Object.keys(result.protectedTags), PROTECTED)
  assert.equal(result.protectedTags['1.9.10'], null)
  assert.equal(result.protectedTags['1.9.10-test-cognee4'], COGNEE4)
})
test('reject every existing target and refuse latest/default promotion', async () => {
  for (const ref of ['1.9.11', '1.9.11-amd64', '1.9.11-arm64', 'sha-'+ 'a'.repeat(12)]) {
    const { input, refs } = options(); refs.set(ref, { digest }); await assert.rejects(preflight(input), /Refusing to replace/)
  }
  await assert.rejects(preflight({ ...options().input, publishLatest: 'true' }), /not authorized/)
})
test('reject mismatched versions, missing rollback and changed Cognee bytes', async () => {
  for (const field of ['version', 'packageVersion', 'lockVersion', 'lockRootVersion']) await assert.rejects(preflight({ ...options().input, [field]: '1.9.10' }), /versions/)
  const { input, refs } = options(); refs.delete('1.9.9'); await assert.rejects(preflight(input), /rollback identity/)
  refs.set('1.9.10-test-cognee4', { digest }); await assert.rejects(preflight(input), /Cognee4/)
})
test('registry failure is not treated as an absent tag', async () => {
  await assert.rejects(preflight({ ...options().input, inspect: async () => { throw new Error('HTTP 403') } }), /HTTP 403/)
})
test('verify requires both platforms, matching aliases and unchanged old tags', async () => {
  const { input, refs } = options(); const before = await preflight(input)
  const arm = 'sha256:'+'2'.repeat(64)
  refs.set('1.9.11', { digest, manifest: { manifests: [ { digest, platform: { os: 'linux', architecture: 'amd64' } }, { digest: arm, platform: { os: 'linux', architecture: 'arm64' } } ] } })
  refs.set('1.9.11-amd64', { digest }); refs.set('1.9.11-arm64', { digest: arm })
  assert.equal((await verify(before, input.inspect)).protectedTagsUnchanged, true)
  refs.set('1.9.11-arm64', { digest }); await assert.rejects(verify(before, input.inspect), /mismatch/)
  refs.set('latest', { digest }); await assert.rejects(verify(before, input.inspect), /Protected tag changed/)
})

test('1.9.12 preserves all published 1.9.11 rollback aliases', async () => {
  const { input, refs } = options()
  for (const ref of ['1.9.11', '1.9.11-amd64', '1.9.11-arm64']) refs.set(ref, { digest })
  const next = { ...input, version: '1.9.12', packageVersion: '1.9.12', lockVersion: '1.9.12', lockRootVersion: '1.9.12' }
  const result = await preflight(next)
  assert.equal(result.protectedTags['1.9.11'], digest)
  assert.equal(result.protectedTags['1.9.11-arm64'], digest)
  refs.set('1.9.12', { digest })
  await assert.rejects(preflight(next), /Refusing to replace/)
})

function releasedOptions() {
  const { input, refs } = options()
  const arm = 'sha256:' + '2'.repeat(64)
  refs.set('1.9.11', { digest: 'sha256:' + '3'.repeat(64) })
  refs.set('latest', { digest: 'sha256:' + '4'.repeat(64) })
  refs.set('1.9.12', { digest, manifest: { manifests: [
    { digest, platform: { os: 'linux', architecture: 'amd64' } },
    { digest: arm, platform: { os: 'linux', architecture: 'arm64' } },
  ] } })
  refs.set('1.9.12-amd64', { digest }); refs.set('1.9.12-arm64', { digest: arm })
  return { refs, input: { version: '1.9.12', source: input.source, expectedDigest: digest, inspect: input.inspect } }
}
test('default promotion verifies the exact existing two-platform release and preserves rollback', async () => {
  const { input, refs } = releasedOptions()
  const baseline = await prepareDefaultPromotion(input)
  await assert.rejects(verifyDefaultPromotion(baseline, input.inspect), /Default must equal/)
  refs.set('latest', { digest })
  const result = await verifyDefaultPromotion(baseline, input.inspect)
  assert.equal(result.defaultPromoted, true)
  assert.equal(result.previousLatestDigest, 'sha256:' + '4'.repeat(64))
  refs.set('1.9.11', { digest })
  await assert.rejects(verifyDefaultPromotion(baseline, input.inspect), /Protected tag changed/)
})
test('default promotion rejects a wrong digest, missing architecture and unapproved release', async () => {
  const { input, refs } = releasedOptions()
  await assert.rejects(prepareDefaultPromotion({ ...input, expectedDigest: 'sha256:' + 'f'.repeat(64) }), /differs/)
  await assert.rejects(prepareDefaultPromotion({ ...input, version: '1.9.11' }), /1.9.12 source/)
  refs.delete('1.9.12-arm64')
  await assert.rejects(prepareDefaultPromotion(input), /mismatch/)
})

test('each release job uploads any artifact name at most once', async () => {
  const fs = await import('node:fs')
  const workflow = fs.readFileSync(new URL('../.github/workflows/container-image.yml', import.meta.url), 'utf8')
  let job, step = [], inJobs = false
  const names = new Map()
  function finishStep() {
    if (step.some(line => /uses: actions\/upload-artifact@/.test(line))) {
      const line = step.find(line => /^          name: /.test(line))
      if (line) {
        const name = line.trim().slice(6)
        const key = job + ':' + name
        assert(!names.has(key), 'Duplicate artifact upload: ' + key)
        names.set(key, true)
      }
    }
    step = []
  }
  for (const line of workflow.split('\n')) {
    if (line === 'jobs:') inJobs = true
    if (!inJobs) continue
    const match = /^  ([a-z][a-z0-9-]*):$/.exec(line)
    if (match) { finishStep(); job = match[1] }
    if (/^      - /.test(line)) finishStep()
    step.push(line)
  }
  finishStep()
  assert(names.has('registry-smoke:gcp-mirror-target'))
  assert(names.has('publish-verified-default:gcp-mirror-target'))
})
test('default promotion records image source separately from validation source', async () => {
  const { input, refs } = releasedOptions()
  const baseline = { ...await prepareDefaultPromotion(input), validationSource: 'b'.repeat(40) }
  refs.set('latest', { digest })
  const result = await verifyDefaultPromotion(baseline, input.inspect)
  assert.equal(result.source, input.source)
  assert.equal(result.validationSource, 'b'.repeat(40))
})
