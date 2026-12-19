#!/usr/bin/env node
// Image pin rule (spec §9): every third-party image is pinned as
// `repo:tag@sha256:<digest>`, never `latest`, never a bare tag.
//
//   node deploy/scripts/pin-images.mjs --check   # CI: every pin is well formed and the
//                                                 # registry has that digest under that repo
//   node deploy/scripts/pin-images.mjs --write   # resolve each tag's current digest and
//                                                 # write it in place (to pin or to bump)
//
// Both modes require each pin to be a multi-arch index serving linux/amd64 (CI
// runners) and linux/arm64 (the user's Raspberry Pi), and print what each pinned index
// serves. --check also reports (without failing) a tag that
// has since moved to another digest: bumping is a deliberate change, made with
// --write in its own commit.
//
// Only Node built-ins; talks to the registry's v2 API with anonymous pull tokens.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../../', import.meta.url));
export const PINNED_FILES = ['deploy/compose.yaml', 'deploy/compose.test.yaml', 'deploy/compose.existing.yaml', 'deploy/test/prefix-images.txt', 'companion/Dockerfile', 'relay/Dockerfile'];

// repo:tag@sha256:<64 hex>, or a placeholder (`sha256:SOMETHING`) still to be filled.
const PIN = /([a-z0-9][a-z0-9._/-]*):([\w][\w.-]*)@sha256:([0-9a-f]{64}|[A-Za-z_]+)/g;
// An image reference that is not followed by a digest at all.
const IMAGE_LINE = /^\s*(?:image:|ARG NODE_IMAGE=|FROM)\s*(.+)$/;

const ACCEPT = [
  'application/vnd.oci.image.index.v1+json',
  'application/vnd.docker.distribution.manifest.list.v2+json',
  'application/vnd.oci.image.manifest.v1+json',
  'application/vnd.docker.distribution.manifest.v2+json',
].join(', ');

/** Every pin in a file's text. */
export function findPins(text) {
  return [...text.matchAll(PIN)].map((m) => ({
    ref: m[0],
    repo: m[1],
    tag: m[2],
    digest: /^[0-9a-f]{64}$/.test(m[3]) ? `sha256:${m[3]}` : null,
  }));
}

/** Image references with no digest (a bare tag, or latest). */
export function findUnpinned(text) {
  const out = [];
  for (const line of text.split('\n')) {
    const m = IMAGE_LINE.exec(line);
    if (!m) continue;
    let ref = m[1].trim().replace(/^["']|["']$/g, '');
    if (ref.startsWith('*') || (ref.startsWith('$') && !ref.includes(':-'))) continue; // YAML alias, ${NODE_IMAGE}
    ref = ref.replace(/^\$\{[A-Z_]+:-(.*)\}$/, '$1');
    if (ref.startsWith('botbotbot/')) continue; // built here
    if (!/@sha256:/.test(ref) || /:latest@/.test(ref)) out.push(ref);
  }
  return out;
}

/** Docker Hub short names → registry host and repository path. */
export function locate(repo) {
  const parts = repo.split('/');
  if (parts.length > 1 && /[.:]/.test(parts[0])) return { host: parts[0], path: parts.slice(1).join('/') };
  return { host: 'registry-1.docker.io', path: parts.length === 1 ? `library/${repo}` : repo };
}

async function registryFetch(host, path, ref, method) {
  const url = `https://${host}/v2/${path}/manifests/${ref}`;
  let res = await fetch(url, { method, headers: { accept: ACCEPT } });
  if (res.status === 401) {
    const challenge = res.headers.get('www-authenticate') ?? '';
    const params = Object.fromEntries([...challenge.matchAll(/(\w+)="([^"]*)"/g)].map((m) => [m[1], m[2]]));
    if (!params.realm) throw new Error(`${host}: 401 without a bearer challenge`);
    const tokenUrl = new URL(params.realm);
    if (params.service) tokenUrl.searchParams.set('service', params.service);
    tokenUrl.searchParams.set('scope', params.scope ?? `repository:${path}:pull`);
    const tokRes = await fetch(tokenUrl);
    if (!tokRes.ok) throw new Error(`${host}: token request failed (${tokRes.status})`);
    const tok = await tokRes.json();
    res = await fetch(url, { method, headers: { accept: ACCEPT, authorization: `Bearer ${tok.token ?? tok.access_token}` } });
  }
  return res;
}

async function resolveTag(repo, tag) {
  const { host, path } = locate(repo);
  const res = await registryFetch(host, path, tag, 'HEAD');
  if (!res.ok) throw new Error(`${repo}:${tag}: registry answered ${res.status}`);
  const digest = res.headers.get('docker-content-digest');
  if (!digest) throw new Error(`${repo}:${tag}: no Docker-Content-Digest header`);
  return digest;
}

/**
 * The platforms a pinned digest serves: null when the registry does not have
 * it, [] when it is a single-platform manifest rather than a multi-arch index.
 */
async function platformsOf(repo, digest) {
  const { host, path } = locate(repo);
  const res = await registryFetch(host, path, digest, 'GET');
  if (!res.ok) return null;
  const body = await res.json();
  if (!Array.isArray(body.manifests)) return [];
  return body.manifests
    .map((m) => m.platform)
    .filter((p) => p && p.os !== 'unknown') // attestation manifests
    .map((p) => `${p.os}/${p.architecture}${p.variant ? `/${p.variant}` : ''}`);
}

/** Platforms every image must serve: CI runners (amd64) and the user's Raspberry Pi (arm64). */
export const REQUIRED_PLATFORMS = ['linux/amd64', 'linux/arm64'];

/** The required platforms missing from a list (an arm64 variant such as linux/arm64/v8 counts). */
export function missingPlatforms(platforms) {
  return REQUIRED_PLATFORMS.filter((req) => !platforms.some((p) => p === req || p.startsWith(`${req}/`)));
}

async function checkPlatforms(file, repo, digest) {
  const platforms = await platformsOf(repo, digest);
  if (platforms === null) return { platforms: [], problem: `FAIL ${file}: registry has no ${digest} for ${repo}` };
  if (platforms.length === 0) return { platforms, problem: `FAIL ${file}: ${repo}@${digest} is a single-platform manifest, not a multi-arch index` };
  const missing = missingPlatforms(platforms);
  if (missing.length > 0) return { platforms, problem: `FAIL ${file}: ${repo}@${digest} lacks ${missing.join(', ')} (has ${platforms.join(', ')})` };
  return { platforms, problem: null };
}

async function main(mode) {
  let failed = false;
  for (const file of PINNED_FILES) {
    const abs = root + file;
    let text = readFileSync(abs, 'utf8');
    for (const ref of findUnpinned(text)) {
      console.error(`FAIL ${file}: ${ref} is not pinned by digest (or uses latest)`);
      failed = true;
    }
    for (const pin of findPins(text)) {
      if (pin.tag === 'latest') {
        console.error(`FAIL ${file}: ${pin.ref} uses latest`);
        failed = true;
        continue;
      }
      if (mode === 'write') {
        const digest = await resolveTag(pin.repo, pin.tag);
        const { platforms, problem } = await checkPlatforms(file, pin.repo, digest);
        if (problem) {
          console.error(problem);
          failed = true;
          continue;
        }
        const next = `${pin.repo}:${pin.tag}@${digest}`;
        if (next !== pin.ref) {
          text = text.replaceAll(pin.ref, next);
          console.log(`pinned ${pin.repo}:${pin.tag} -> ${digest} [${platforms.join(', ')}]`);
        } else console.log(`ok     ${pin.ref} [${platforms.join(', ')}]`);
        continue;
      }
      if (pin.digest === null) {
        console.error(`FAIL ${file}: ${pin.ref} has a placeholder digest; run --write`);
        failed = true;
        continue;
      }
      const { platforms, problem } = await checkPlatforms(file, pin.repo, pin.digest);
      if (problem) {
        console.error(problem);
        failed = true;
        continue;
      }
      const current = await resolveTag(pin.repo, pin.tag);
      if (current === pin.digest) console.log(`ok     ${pin.ref} [${platforms.join(', ')}]`);
      else console.log(`moved  ${pin.repo}:${pin.tag} now points to ${current} (pin kept; bump with --write)`);
    }
    if (mode === 'write') writeFileSync(abs, text);
  }
  if (failed) process.exit(1);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const mode = process.argv.includes('--write') ? 'write' : process.argv.includes('--check') ? 'check' : null;
  if (!mode) {
    console.error('usage: pin-images.mjs --check | --write');
    process.exit(2);
  }
  await main(mode);
}
