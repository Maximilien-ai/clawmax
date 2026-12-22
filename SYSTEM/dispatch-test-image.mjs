#!/usr/bin/env node
import { execFileSync } from 'node:child_process'
import { pathToFileURL } from 'node:url'

const repository = 'Maximilien-ai/clawmax'

/** Read-only preflight must complete before the single workflow mutation. */
export function dispatchTestImage(tag, expectedSha, gh, { dryRun = false, workflowRef, expectedWorkflowSha, existingAmd64Digest, existingArm64Digest, originalBuildRun } = {}) {
  if (!/^v\d+\.\d+\.\d+-test-[a-z0-9][a-z0-9._-]*$/.test(tag || '')) {
    throw new Error('Use a full candidate tag such as v2.0.0-test-rc99, never a branch or raw SHA.')
  }
  if (!/^[a-f0-9]{40}$/.test(expectedSha || '')) throw new Error('Supply the full expected 40-character source SHA.')
  const ref = `refs/tags/${tag}`
  const read = endpoint => JSON.parse(gh(['api', `repos/${repository}/${endpoint}`]))
  let object = read(`git/ref/tags/${tag}`).object
  // Annotated tags are supported, but only a bounded, verified commit target is accepted.
  for (let i = 0; object?.type === 'tag' && i < 5; i++) object = read(`git/tags/${object.sha}`).object
  if (object?.type !== 'commit' || object.sha !== expectedSha) throw new Error('Candidate tag does not resolve to the expected source commit; no dispatch performed.')
  const reconciliation = [workflowRef, expectedWorkflowSha, existingAmd64Digest, existingArm64Digest, originalBuildRun].some(Boolean)
  if (reconciliation) {
    if (!/^refs\/heads\/[a-zA-Z0-9._/-]+$/.test(workflowRef || '') || !/^[a-f0-9]{40}$/.test(expectedWorkflowSha || '')) throw new Error('A full validation branch ref and exact workflow SHA are required.')
    if (![existingAmd64Digest, existingArm64Digest].every(value => /^sha256:[a-f0-9]{64}$/.test(value || '')) || !/^[0-9]+$/.test(originalBuildRun || '')) throw new Error('Both existing digests and the original build run are required.')
    const workflowObject = read(`git/ref/${workflowRef.slice(5)}`).object
    if (workflowObject?.type !== 'commit' || workflowObject.sha !== expectedWorkflowSha) throw new Error('Validation workflow ref changed; no dispatch performed.')
  }
  const suffix = tag.split('-test-')[1]
  const payload = { ref: workflowRef || ref, inputs: { source_ref: ref, test_tag: suffix } }
  if (reconciliation) Object.assign(payload.inputs, { expected_source_sha: expectedSha, existing_amd64_digest: existingAmd64Digest, existing_arm64_digest: existingArm64Digest, original_build_run: originalBuildRun })
  if (!dryRun) gh(['api', `repos/${repository}/actions/workflows/test-container-image.yml/dispatches`, '--input', '-'], JSON.stringify(payload))
  return { repository, sourceSha: expectedSha, payload, dispatched: !dryRun }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const args = process.argv.slice(2)
    const options = {}
    const flags = { '--workflow-ref': 'workflowRef', '--expected-workflow-sha': 'expectedWorkflowSha', '--existing-amd64-digest': 'existingAmd64Digest', '--existing-arm64-digest': 'existingArm64Digest', '--original-build-run': 'originalBuildRun' }
    if (args.length < 2) throw new Error('Supply candidate tag and expected source SHA.')
    for (let i = 2; i < args.length; i++) {
      if (args[i] === '--dry-run') { options.dryRun = true; continue }
      const key = flags[args[i]]
      if (!key || !args[i+1] || options[key]) throw new Error('Unknown, incomplete or duplicate dispatch option.')
      options[key] = args[++i]
    }
    const gh = (args, input) => execFileSync('gh', args, { input, encoding: 'utf8', stdio: ['pipe', 'pipe', 'pipe'], timeout: 30000 })
    console.log(JSON.stringify(dispatchTestImage(args[0], args[1], gh, options), null, 2))
  } catch (error) {
    console.error(error.message)
    process.exitCode = 1
  }
}
