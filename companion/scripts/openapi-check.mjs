#!/usr/bin/env node
// OpenAPI breaking-change check (spec §1 CI).
//
// Compares openapi/companion.v1.yaml against the same file on the base ref
// (OPENAPI_BASE_REF, default origin/main) with `oasdiff breaking`. A breaking
// change fails unless info.version's major was bumped. When the base ref has
// no contract yet, the check is skipped.
//
// Needs the oasdiff binary on PATH, or its path in OASDIFF.
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { parse } from 'yaml';

const CONTRACT = 'companion/openapi/companion.v1.yaml';
const here = dirname(fileURLToPath(import.meta.url));
const revPath = resolve(here, '..', 'openapi', 'companion.v1.yaml');
const baseRef = process.env.OPENAPI_BASE_REF ?? 'origin/main';
const oasdiff = process.env.OASDIFF ?? 'oasdiff';

class CheckError extends Error {}

function major(doc, label) {
  const version = doc?.info?.version;
  const m = typeof version === 'string' ? /^(\d+)\./.exec(version) : null;
  if (!m) {
    throw new CheckError(`${label}: info.version is missing or not semver: ${String(version)}`);
  }
  return Number(m[1]);
}

/** Runs the check; returns the exit code. Never calls process.exit, so finally blocks run. */
function check() {
  let baseText;
  try {
    baseText = execFileSync('git', ['show', `${baseRef}:${CONTRACT}`], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'ignore'],
    });
  } catch {
    console.log(`No ${CONTRACT} on ${baseRef}: nothing to compare, skipping.`);
    return 0;
  }

  const dir = mkdtempSync(join(tmpdir(), 'openapi-check-'));
  try {
    const basePath = join(dir, 'base.yaml');
    writeFileSync(basePath, baseText);

    const result = spawnSync(oasdiff, ['breaking', basePath, revPath, '--fail-on', 'ERR'], {
      stdio: 'inherit',
    });
    if (result.error) {
      throw new CheckError(`Could not run oasdiff (${oasdiff}): ${result.error.message}`);
    }
    if (result.status === 0) {
      console.log(`No breaking changes against ${baseRef}.`);
      return 0;
    }

    const baseMajor = major(parse(baseText), baseRef);
    const revMajor = major(parse(readFileSync(revPath, 'utf8')), 'this branch');
    if (revMajor > baseMajor) {
      console.log(`Breaking changes accepted: info.version major bumped ${baseMajor} -> ${revMajor}.`);
      return 0;
    }
    console.error(
      `Breaking changes against ${baseRef} without a major bump of info.version (still ${revMajor}).`,
    );
    return 1;
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

try {
  process.exitCode = check();
} catch (err) {
  if (!(err instanceof CheckError)) throw err;
  console.error(err.message);
  process.exitCode = 2;
}
