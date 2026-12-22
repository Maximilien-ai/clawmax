import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import { publicationInputs, reconcileImage } from './reconcile-test-image.mjs'
const amd64 = `sha256:${'a'.repeat(64)}`, arm64 = `sha256:${'b'.repeat(64)}`
const base = { IMAGE_TAG: '2.0.0-test-rc104', SOURCE_SHA: 'c'.repeat(40), ARCH: 'arm64' }
const recovery = { ...base, EXPECTED_SOURCE_SHA: base.SOURCE_SHA, ORIGINAL_BUILD_RUN: '123', EXISTING_AMD64_DIGEST: amd64, EXISTING_ARM64_DIGEST: arm64 }
function fixture({ occupied = false, wrongDigest = false, unauthorized = false, failedBuild = false, wrongSource = false } = {}) {
  const calls = []
  return { calls, exec(command, args) {
    calls.push([command, ...args])
    if (command === 'gh') return JSON.stringify({ headSha: wrongSource ? 'd'.repeat(40) : base.SOURCE_SHA, conclusion: 'failure', workflowName: 'Test Container Image', jobs: ['amd64', 'arm64'].map(arch => ({name:`build (linux/${arch}, ${arch}, ubuntu-24.04)`,steps:[{ name:'Build and push image',conclusion:failedBuild?'failure':'success'}]})) })
    if (args.includes('imagetools') && args.includes('inspect')) {
      const ref = args[3]
      if (unauthorized) throw Object.assign(new Error('unauthorized'), {stderr:'unauthorized'})
      if (!ref.endsWith('-amd64') && !ref.endsWith('-arm64') && !occupied) throw Object.assign(new Error('absent'), {stderr:'manifest unknown'})
      return JSON.stringify({digest: wrongDigest ? `sha256:${'e'.repeat(64)}` : ref.endsWith('-arm64') ? arm64 : amd64})
    }
    if (args[0] === 'image') return JSON.stringify([{ Architecture:'arm64',Os:'linux',Config:{Labels:{'org.opencontainers.image.revision':base.SOURCE_SHA},Env:[`CLAWMAX_VERSION=${base.IMAGE_TAG}`]}}])
    return ''
  } }
}
test('partial reconciliation inputs and incorrect immutable source refuse',()=>{
  for (const key of ['EXPECTED_SOURCE_SHA','ORIGINAL_BUILD_RUN','EXISTING_AMD64_DIGEST','EXISTING_ARM64_DIGEST']) { const env={...recovery};delete env[key];assert.throws(()=>publicationInputs(env)) }
  assert.throws(()=>publicationInputs({...recovery,EXPECTED_SOURCE_SHA:'d'.repeat(40)}))
})
test('default build refuses occupied tags and ambiguous registry failures',()=>{
  for (const options of [{occupied:true},{unauthorized:true}]) { const f=fixture(options);assert.throws(()=>reconcileImage('architecture',base,f.exec));assert(!f.calls.some(c=>c.includes('create'))) }
})
test('reconciliation verifies original builds, source and existing bytes before pulling',()=>{
  for(const options of [{wrongDigest:true},{failedBuild:true},{wrongSource:true}]) {const f=fixture(options);assert.throws(()=>reconcileImage('architecture',recovery,f.exec));assert(!f.calls.some(c=>c.includes('pull')))}
  const f=fixture();reconcileImage('architecture',recovery,f.exec);assert(f.calls.some(c=>c.includes(`ghcr.io/maximilien-ai/clawmax-dashboard@${arm64}`)));assert(!f.calls.some(c=>c.includes('build')||c.includes('push')))
})
test('manifest uses exact existing digest children once and refuses occupied parent',()=>{
  const f=fixture();reconcileImage('manifest',recovery,f.exec);const create=f.calls.find(c=>c.includes('create'));assert.deepEqual(create.slice(-2),[amd64,arm64].map(d=>`ghcr.io/maximilien-ai/clawmax-dashboard@${d}`))
  const occupied=fixture({occupied:true});assert.throws(()=>reconcileImage('manifest',recovery,occupied.exec));assert(!occupied.calls.some(c=>c.includes('create')))
})
test('native publishing retains one mirror authority and explicit validation provenance',()=>{
  const workflow=fs.readFileSync(new URL('../.github/workflows/test-container-image.yml',import.meta.url),'utf8')
  assert(workflow.includes('runner: ubuntu-24.04-arm'))
  assert(workflow.includes("if: matrix.arch == 'amd64'"))
  assert(workflow.includes('validationSource:process.env.VALIDATION_SOURCE'))
  assert(workflow.includes("if: inputs.existing_amd64_digest == '' && inputs.existing_arm64_digest == ''"))
})
