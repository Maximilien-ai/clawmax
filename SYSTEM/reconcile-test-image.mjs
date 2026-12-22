#!/usr/bin/env node
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { pathToFileURL } from 'node:url'
const image = 'ghcr.io/maximilien-ai/clawmax-dashboard'
const repository = 'Maximilien-ai/clawmax'
const digestPattern = /^sha256:[a-f0-9]{64}$/
export function publicationInputs(env) {
  const { IMAGE_TAG: tag, SOURCE_SHA: source, EXPECTED_SOURCE_SHA: expected, ORIGINAL_BUILD_RUN: original, EXISTING_AMD64_DIGEST: amd64, EXISTING_ARM64_DIGEST: arm64 } = env
  assert(/^\d+\.\d+\.\d+-test-[a-z0-9][a-z0-9._-]*$/.test(tag || ''), 'Invalid image tag')
  assert(/^[a-f0-9]{40}$/.test(source || ''), 'Invalid image source')
  const reconcile = [expected, original, amd64, arm64].some(Boolean)
  if (reconcile) {
    assert(expected === source, 'Immutable tag does not match expected image source')
    assert(/^\d+$/.test(original || ''), 'Original build run is required')
    assert(digestPattern.test(amd64 || '') && digestPattern.test(arm64 || ''), 'Both exact existing child digests are required')
    assert(amd64 !== arm64, 'Architecture children must differ')
  }
  return { tag, source, original, reconcile, children: { amd64, arm64 } }
}
export function reconcileImage(mode, env, exec) {
  const inputs = publicationInputs(env)
  const read = ref => {
    try {
      const descriptor = JSON.parse(exec('docker', ['buildx', 'imagetools', 'inspect', ref, '--format', '{{json .Manifest}}']))
      assert(digestPattern.test(descriptor.digest || ''), 'Registry returned no valid manifest digest')
      return descriptor.digest
    } catch (error) {
      // Authentication, network and malformed responses cannot establish absence.
      if (/manifest unknown|no such manifest/i.test(String(error.stderr || ''))) return null
      // Buildx may report only 'not found'. Ask the manifest client for its
      // explicit absence classification rather than trusting that generic text.
      try { exec('docker', ['manifest', 'inspect', ref]) } catch (confirmation) {
        if (/manifest unknown|no such manifest/i.test(String(confirmation.stderr || ''))) return null
      }
      throw error
    }
  }
  const absent = ref => assert.equal(read(ref), null, `Occupied immutable image tag: ${ref}`)
  if (inputs.reconcile) {
    const run = JSON.parse(exec('gh', ['run', 'view', inputs.original, '--repo', repository, '--json', 'headSha,conclusion,workflowName,jobs']))
    assert.equal(run.headSha, inputs.source, 'Original publisher source mismatch')
    assert.equal(run.workflowName, 'Test Container Image')
    assert.equal(run.conclusion, 'failure', 'Reconciliation requires the retained failed publisher')
    for (const arch of ['amd64', 'arm64']) {
      const jobs = run.jobs.filter(job => job.name.startsWith('build (') && job.name.includes(`linux/${arch}`))
      assert.equal(jobs.length, 1, `Original build authority missing for ${arch}`)
      assert(jobs[0].steps.some(step => step.name === 'Build and push image' && step.conclusion === 'success'), `Original ${arch} image build did not succeed`)
      assert.equal(read(`${image}:${inputs.tag}-${arch}`), inputs.children[arch], `Existing ${arch} tag changed`)
    }
  }
  if (mode === 'architecture') {
    assert(['amd64', 'arm64'].includes(env.ARCH), 'Invalid native architecture')
    const ref = `${image}:${inputs.tag}-${env.ARCH}`
    if (!inputs.reconcile) { absent(ref); return }
    const pinned = `${image}@${inputs.children[env.ARCH]}`
    exec('docker', ['pull', '--platform', `linux/${env.ARCH}`, pinned])
    const [config] = JSON.parse(exec('docker', ['image', 'inspect', pinned]))
    assert.equal(config.Architecture, env.ARCH)
    assert.equal(config.Os, 'linux')
    assert.equal(config.Config.Labels['org.opencontainers.image.revision'], inputs.source)
    assert.equal(config.Config.Env.find(value => value.startsWith('CLAWMAX_VERSION=')), `CLAWMAX_VERSION=${inputs.tag}`)
  } else if (mode === 'manifest') {
    // Never overwrite a parent index, including a previous partial attempt.
    const target = `${image}:${inputs.tag}`
    absent(target)
    const children = ['amd64', 'arm64'].map(arch => {
      const digest = read(`${image}:${inputs.tag}-${arch}`)
      assert(digest, `Missing ${arch} child`)
      if (inputs.reconcile) assert.equal(digest, inputs.children[arch])
      return `${image}@${digest}`
    })
    exec('docker', ['buildx', 'imagetools', 'create', '-t', target, ...children])
  } else throw new Error('Use architecture or manifest mode')
  return inputs
}
if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  reconcileImage(process.argv[2], process.env, (command, args) => execFileSync(command, args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], timeout: 180000 }))
}
