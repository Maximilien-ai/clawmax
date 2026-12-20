import fs from 'node:fs'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { pathToFileURL } from 'node:url'

export const COGNEE4 = 'sha256:e8d5a0e715f3b3fc7bc3b8c4b4f5a162c437b54afb7eb41a0fca9a0e01bc48bb'
export const PROTECTED = ['latest', '1.9.9', '1.9.9-amd64', '1.9.9-arm64', '1.9.10', '1.9.10-test-cognee4', '1.9.10-test-cognee4-amd64', '1.9.10-test-cognee4-arm64']
export async function preflight({ version, packageVersion, lockVersion, lockRootVersion, source, publishLatest, inspect }) {
  if (!/^1\.9\.(11|12)$/.test(version) || [packageVersion, lockVersion, lockRootVersion].some(v => v !== version)) throw new Error('Release and package/lock versions must all match supported maintenance 1.9.11 or 1.9.12')
  if (publishLatest !== 'false') throw new Error('Default/latest promotion is not authorized by this build')
  if (!/^[a-f0-9]{40}$/.test(source)) throw new Error('Exact source SHA required')
  const targets = [version, `${version}-amd64`, `${version}-arm64`, `sha-${source.slice(0, 12)}`, `sha-${source.slice(0, 12)}-amd64`, `sha-${source.slice(0, 12)}-arm64`]
  for (const ref of targets) if (await inspect(ref)) throw new Error(`Refusing to replace existing image tag ${ref}`)
  const protectedTags = {}
  for (const ref of [...PROTECTED, ...(version === '1.9.12' ? ['1.9.11', '1.9.11-amd64', '1.9.11-arm64'] : [])]) protectedTags[ref] = (await inspect(ref))?.digest || null
  if (protectedTags['1.9.10-test-cognee4'] !== COGNEE4) throw new Error('Cognee4 source digest differs from the owner-provided immutable image')
  if (!protectedTags['1.9.9']) throw new Error('Cannot establish the existing 1.9.9 rollback identity')
  return { version, source, protectedTags }
}

export async function verify(baseline, inspect) {
  for (const [ref, digest] of Object.entries(baseline.protectedTags)) {
    if (((await inspect(ref))?.digest || null) !== digest) throw new Error(`Protected tag changed: ${ref}`)
  }
  const result = await inspect(baseline.version)
  if (!result) throw new Error('Released index is missing')
  const platforms = {}
  for (const item of result.manifest.manifests || []) {
    const p = item.platform
    if (p?.os !== 'linux' || !['amd64', 'arm64'].includes(p.architecture) || platforms[p.architecture]) throw new Error('Unexpected or duplicate platform in release index')
    platforms[p.architecture] = item.digest
  }
  if (Object.keys(platforms).length !== 2) throw new Error('Both AMD64 and ARM64 are required')
  for (const [arch, digest] of Object.entries(platforms)) if ((await inspect(`${baseline.version}-${arch}`))?.digest !== digest) throw new Error(`Platform tag/index mismatch: ${arch}`)
  return { version: baseline.version, source: baseline.source, indexDigest: result.digest, platforms, protectedTags: baseline.protectedTags, protectedTagsUnchanged: true }
}

export async function prepareDefaultPromotion({ version, source, expectedDigest, inspect }) {
  if (version !== '1.9.12' || !/^[a-f0-9]{40}$/.test(source)) throw new Error('Exact 1.9.12 source required for default promotion')
  if (!/^sha256:[a-f0-9]{64}$/.test(expectedDigest)) throw new Error('Exact verified release digest required')
  const protectedTags = {}
  for (const ref of [...PROTECTED.filter(ref => ref !== 'latest'), '1.9.11', '1.9.11-amd64', '1.9.11-arm64', version, `${version}-amd64`, `${version}-arm64`]) {
    protectedTags[ref] = (await inspect(ref))?.digest || null
  }
  if (!protectedTags['1.9.11']) throw new Error('Cannot establish 1.9.11 rollback identity')
  const baseline = { version, source, expectedDigest, protectedTags, previousLatestDigest: (await inspect('latest'))?.digest || null }
  const released = await verify(baseline, inspect)
  if (released.indexDigest !== expectedDigest) throw new Error('Published release differs from the verified digest')
  return baseline
}

export async function verifyDefaultPromotion(baseline, inspect) {
  const released = await verify(baseline, inspect)
  if (released.indexDigest !== baseline.expectedDigest || (await inspect('latest'))?.digest !== baseline.expectedDigest) throw new Error('Default must equal the exact verified release digest')
  return { ...released, validationSource: baseline.validationSource, previousLatestDigest: baseline.previousLatestDigest, latestDigest: baseline.expectedDigest, defaultPromoted: true }
}

async function registryInspector() {
  const repo = 'maximilien-ai/clawmax-dashboard'
  const tokenResponse = await fetch(`https://ghcr.io/token?service=ghcr.io&scope=repository:${repo}:pull`, { signal: AbortSignal.timeout(30000) })
  if (!tokenResponse.ok) throw new Error(`Registry token read failed: ${tokenResponse.status}`)
  const token = (await tokenResponse.json()).token
  if (!token) throw new Error('Registry read token missing')
  return async ref => {
    const res = await fetch(`https://ghcr.io/v2/${repo}/manifests/${encodeURIComponent(ref)}`, {
      headers: { Authorization: `Bearer ${token}`, Accept: 'application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json' },
      signal: AbortSignal.timeout(30000),
    })
    if (res.status === 404) return null
    if (!res.ok) throw new Error(`Registry manifest read failed for ${ref}: ${res.status}`)
    const raw = await res.text()
    const digest = 'sha256:' + createHash('sha256').update(raw).digest('hex')
    if (res.headers.get('docker-content-digest') !== digest) throw new Error(`Registry digest integrity mismatch for ${ref}`)
    return { digest, manifest: JSON.parse(raw) }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    const inspect = await registryInspector()
    const mode = process.argv[2]
    const file = process.argv[3]
    if (!file || !['preflight', 'verify', 'default-preflight', 'default-verify'].includes(mode)) throw new Error('Usage: node SYSTEM/release-image-identity.mjs preflight|verify FILE')
    if (mode.startsWith('default-')) {
      let result
      if (mode === 'default-preflight') {
        if (process.env.PUBLISH_LATEST !== 'true') throw new Error('Explicit default promotion required')
        const pkg = JSON.parse(fs.readFileSync('SYSTEM/dashboard/package.json', 'utf8'))
        const lock = JSON.parse(fs.readFileSync('SYSTEM/dashboard/package-lock.json', 'utf8'))
        if ([pkg.version, lock.version, lock.packages[''].version].some(v => v !== process.env.RELEASE_VERSION)) throw new Error('Promotion/package versions must match')
        result = await prepareDefaultPromotion({ version: process.env.RELEASE_VERSION, source: process.env.EXPECTED_IMAGE_SOURCE, expectedDigest: process.env.EXPECTED_RELEASE_DIGEST, inspect })
        result.validationSource = execFileSync('git', ['rev-parse', 'HEAD'], { encoding: 'utf8' }).trim()
        fs.writeFileSync(file, JSON.stringify(result, null, 2) + '\n')
      } else {
        result = await verifyDefaultPromotion(JSON.parse(fs.readFileSync(file, 'utf8')), inspect)
        fs.writeFileSync(file.replace(/\.json$/, '') + '-verified.json', JSON.stringify(result, null, 2) + '\n')
      }
      console.log(JSON.stringify(result, null, 2))
    } else if (mode === 'preflight') {
      const pkg = JSON.parse(fs.readFileSync('SYSTEM/dashboard/package.json', 'utf8'))
      const lock = JSON.parse(fs.readFileSync('SYSTEM/dashboard/package-lock.json', 'utf8'))
      const source = execFileSync('git', ['rev-parse', 'HEAD'], { encoding: 'utf8' }).trim()
      const result = await preflight({ version: process.env.RELEASE_VERSION, packageVersion: pkg.version, lockVersion: lock.version, lockRootVersion: lock.packages[''].version, source, publishLatest: process.env.PUBLISH_LATEST, inspect })
      fs.writeFileSync(file, JSON.stringify(result, null, 2) + '\n')
      console.log(`Preflight passed for ${result.version} from ${source}; existing tags preserved`)
    } else {
      const result = await verify(JSON.parse(fs.readFileSync(file, 'utf8')), inspect)
      fs.writeFileSync(file.replace(/\.json$/, '') + '-verified.json', JSON.stringify(result, null, 2) + '\n')
      console.log(JSON.stringify(result, null, 2))
    }
  } catch (error) { console.error(error.message); process.exitCode = 1 }
}
