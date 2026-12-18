import { createServer, type IncomingMessage, type Server, type ServerResponse } from 'node:http';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import Database from 'better-sqlite3';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { DOCTOR_TOPIC, doctorExitCode, formatChecks, runDoctor, type Check } from '../../src/cli/doctor.ts';
import { loadConfig } from '../../src/config.ts';
import type { TestedHermes } from '../../src/hermes/tested.ts';
import { createStubHermes, freePort, type StubHermes } from '../support/stub-hermes.ts';

/** A small HTTP stub (ntfy or the model server). */
async function stubServer(handle: (req: IncomingMessage, res: ServerResponse) => void): Promise<{ url: string; server: Server; seen: string[] }> {
  const seen: string[] = [];
  const server = createServer((req, res) => {
    seen.push(`${req.method ?? ''} ${req.url ?? ''} ${req.headers.authorization ?? ''} ${req.headers.cache === undefined ? '' : `cache=${String(req.headers.cache)}`}`.trim());
    handle(req, res);
  });
  await new Promise<void>((r) => server.listen(0, '127.0.0.1', r));
  const addr = server.address();
  return { url: `http://127.0.0.1:${String(typeof addr === 'object' && addr !== null ? addr.port : 0)}`, server, seen };
}

const tested: TestedHermes = { provisional: true, min: '1.0.0', max: '1.2.0', chatApprovals: 'run', runsHonourSessionId: false };
const byName = (checks: Check[]): Record<string, Check> => Object.fromEntries(checks.map((c) => [c.name, c]));

describe('companion doctor', () => {
  let dir: string;
  let stub: StubHermes;
  let ntfy: Awaited<ReturnType<typeof stubServer>>;
  let model: Awaited<ReturnType<typeof stubServer>>;

  beforeAll(async () => {
    dir = mkdtempSync(join(tmpdir(), 'doctor-'));
    mkdirSync(join(dir, 'hermes', 'profiles', 'research'), { recursive: true });
    mkdirSync(join(dir, 'hermes', 'profiles', 'stale'), { recursive: true });
    writeFileSync(join(dir, 'hermes', '.env'), 'API_SERVER_KEY=key-default\n');
    writeFileSync(join(dir, 'hermes', 'profiles', 'research', '.env'), 'API_SERVER_KEY=key-research\n');
    writeFileSync(join(dir, 'hermes', 'profiles', 'stale', '.env'), 'API_SERVER_KEY=key-rotated-away\n');
    writeFileSync(join(dir, 'hermes', 'config.yaml'), 'approvals:\n  timeout: 900\n');

    stub = await createStubHermes({ version: '1.1.0', keys: { '': 'key-default', '/p/research': 'key-research', '/p/stale': 'key-new' } });
    await stub.listen();
    ntfy = await stubServer((req, res) => {
      if (req.url === '/v1/health') {
        res.writeHead(200, { 'content-type': 'application/json' }).end('{"healthy":true}');
      } else if (req.method === 'POST' && req.url === `/${DOCTOR_TOPIC}`) {
        const ok = req.headers.authorization === `Basic ${Buffer.from('companion:ntfy-pw').toString('base64')}`;
        res.writeHead(ok ? 200 : 403).end();
      } else {
        res.writeHead(404).end();
      }
    });
    model = await stubServer((req, res) => res.writeHead(req.url === '/v1/models' ? 401 : 404).end());
  });
  afterAll(async () => {
    await stub.close();
    ntfy.server.close();
    model.server.close();
    rmSync(dir, { recursive: true, force: true });
  });

  const env = (over: Record<string, string> = {}): Record<string, string> => ({
    HERMES_URL: stub.url,
    HERMES_DATA_DIR: join(dir, 'hermes'),
    DB_PATH: join(dir, 'db', 'companion.db'),
    NTFY_URL: ntfy.url,
    NTFY_COMPANION_PASSWORD: 'ntfy-pw',
    MODEL_BASE_URL: `${model.url}/v1`,
    ...over,
  });

  it('checks Hermes, its keys, ntfy, the database and the model endpoint, one line each', async () => {
    const checks = await runDoctor({ config: loadConfig(env()), tested, timeoutMs: 2000 });
    const c = byName(checks);
    expect(c['hermes reachable']?.status).toBe('OK');
    expect(c['hermes version']).toMatchObject({ status: 'OK', detail: '1.1.0 (tested 1.0.0–1.2.0, provisional)' });
    expect(c['tested.json']).toMatchObject({ status: 'WARN', detail: expect.stringContaining('provisional') as unknown });
    expect(c['hermes key: default']?.status).toBe('OK');
    expect(c['hermes key: research']).toMatchObject({ status: 'OK', detail: 'loaded and accepted on /p/research' });
    expect(c['hermes key: stale']).toMatchObject({ status: 'FAIL', detail: expect.stringContaining('rejected by Hermes (HTTP 401)') as unknown });
    expect(c['approvals.timeout']).toMatchObject({ status: 'OK', detail: '900 s' });
    expect(c['ntfy reachable']?.status).toBe('OK');
    expect(c['ntfy publish (companion user)']).toMatchObject({ status: 'OK' });
    expect(ntfy.seen.some((l) => l.startsWith(`POST /${DOCTOR_TOPIC} Basic`) && l.endsWith('cache=no'))).toBe(true);
    expect(c['database writable']?.status).toBe('OK');
    expect(c['public URL serves HTTPS']).toMatchObject({ status: 'SKIP', detail: 'PUBLIC_URL is not set' });
    expect(c['model endpoint']).toMatchObject({ status: 'OK', detail: expect.stringContaining('HTTP 401') as unknown });

    expect(doctorExitCode(checks)).toBe(1); // the stale key
    const text = formatChecks(checks);
    expect(text.split('\n')).toHaveLength(checks.length);
    expect(text).toMatch(/^FAIL {2}hermes key: stale/m);
    expect(text).not.toMatch(/key-default|key-research|key-rotated|ntfy-pw/);
  });

  it('exits 0 when everything passes', async () => {
    writeFileSync(join(dir, 'hermes', 'profiles', 'stale', '.env'), 'API_SERVER_KEY=key-new\n');
    const checks = await runDoctor({ config: loadConfig(env()), tested, timeoutMs: 2000 });
    expect(checks.filter((c) => c.status === 'FAIL')).toEqual([]);
    expect(doctorExitCode(checks)).toBe(0);
  });

  it('fails each line when Hermes, ntfy and the model are down, and a bad ntfy password', async () => {
    const nowhere = `http://127.0.0.1:${String(await freePort())}`;
    const checks = await runDoctor({ config: loadConfig(env({ HERMES_URL: nowhere, NTFY_URL: nowhere, MODEL_BASE_URL: nowhere })), tested, timeoutMs: 1000 });
    const c = byName(checks);
    for (const name of ['hermes reachable', 'hermes version', 'hermes key: default', 'ntfy reachable', 'ntfy publish (companion user)', 'model endpoint']) {
      expect(c[name]?.status, name).toBe('FAIL');
    }
    const bad = byName(await runDoctor({ config: loadConfig(env({ NTFY_COMPANION_PASSWORD: 'wrong' })), tested, timeoutMs: 2000 }));
    expect(bad['ntfy publish (companion user)']).toMatchObject({ status: 'FAIL', detail: expect.stringContaining('HTTP 403') as unknown });
  });

  it('fails the ntfy publish line, and the exit code, when NTFY_COMPANION_PASSWORD is empty', async () => {
    const checks = await runDoctor({ config: loadConfig(env({ NTFY_COMPANION_PASSWORD: '' })), tested, timeoutMs: 2000 });
    const line = byName(checks)['ntfy publish (companion user)'];
    expect(line).toMatchObject({ status: 'FAIL', detail: expect.stringContaining('NTFY_COMPANION_PASSWORD') as unknown });
    expect(doctorExitCode(checks)).not.toBe(0);
  });

  it('warns on a newer Hermes, fails an unsupported older one, and only warns under COMPANION_ALLOW_UNTESTED_HERMES=1', async () => {
    stub.state.version = '2.0.0';
    try {
      expect(byName(await runDoctor({ config: loadConfig(env()), tested }))['hermes version']).toMatchObject({ status: 'WARN', detail: expect.stringContaining('newer than tested') as unknown });
      stub.state.version = '0.9.0';
      expect(byName(await runDoctor({ config: loadConfig(env()), tested }))['hermes version']).toMatchObject({ status: 'FAIL', detail: expect.stringContaining('older than this companion supports') as unknown });
      expect(byName(await runDoctor({ config: loadConfig(env({ COMPANION_ALLOW_UNTESTED_HERMES: '1' })), tested }))['hermes version']?.status).toBe('WARN');
    } finally {
      stub.state.version = '1.1.0';
    }
  });

  it('fails TLS when the public URL does not serve valid HTTPS', async () => {
    // A plain-HTTP server behind an https:// URL: the TLS handshake fails.
    const plain = await stubServer((_req, res) => res.writeHead(200).end());
    try {
      const c = byName(await runDoctor({ config: loadConfig(env({ PUBLIC_URL: plain.url.replace('http:', 'https:') })), tested, timeoutMs: 2000 }));
      expect(c['public URL serves HTTPS']?.status).toBe('FAIL');
    } finally {
      plain.server.close();
    }
  });

  it('fails the database line when the file cannot be written', async () => {
    const c = byName(
      await runDoctor({
        config: loadConfig(env()),
        tested,
        // The file exists (earlier tests created it); open it read-only, as on a read-only volume.
        openDb: (p) => new Database(p, { readonly: true }),
      }),
    );
    expect(c['database writable']).toMatchObject({ status: 'FAIL', detail: expect.stringContaining('readonly') as unknown });
  });
});
