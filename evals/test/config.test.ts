// Model config from .env, the eval profile template, and the local-only default.
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { parse } from 'yaml';
import { defaultProviders, listModels, readModelConfig, renderProfile, writeProfile } from '../lib/config.ts';
import type { RunFile } from '../lib/report.ts';
import { isoDate } from '../lib/runner.ts';
import { main } from '../run.ts';
import { oracleReply, startStub, type Stub } from './stub-hermes.ts';

const TEMPLATE = join(import.meta.dirname, '..', '..', 'deploy', 'hermes', 'profiles', 'eval', 'config.yaml');
const LOCAL = { EVAL_LOCAL_BASE_URL: 'http://studio.example:8000/v1/', EVAL_LOCAL_MODEL: 'Qwen3-8B-4bit' };
const FALLBACK = { EVAL_FALLBACK_BASE_URL: 'https://api.example/v1', EVAL_FALLBACK_MODEL: 'big-model', EVAL_FALLBACK_API_KEY: 'fb-key' };

type Profile = {
  model: Record<string, string>;
  platform_toolsets: { api_server: string[] };
  platforms: { api_server: { extra: { model_routes: Record<string, Record<string, string>> } } };
  security: { allow_private_urls: boolean };
};

describe('model config', () => {
  it('needs both base URL and model; the fallback is off by default', () => {
    expect(readModelConfig({})).toEqual({ local: null, fallback: null });
    expect(readModelConfig({ ...LOCAL, EVAL_FALLBACK_BASE_URL: 'https://x/v1' })).toEqual({
      local: { baseUrl: 'http://studio.example:8000/v1', model: 'Qwen3-8B-4bit', apiKey: '' },
      fallback: null,
    });
    expect(defaultProviders(readModelConfig(LOCAL))).toEqual({ providers: [{ name: 'local', model: 'eval-local' }], notConfigured: ['fallback'] });
    expect(defaultProviders(readModelConfig({ ...LOCAL, ...FALLBACK })).providers.map((p) => p.name)).toEqual(['local', 'fallback']);
  });

  it('lists models from GET {base}/models', async () => {
    const seen: { url: string; auth: string | undefined }[] = [];
    const fakeFetch = ((url: string, init?: RequestInit) => {
      seen.push({ url, auth: (init?.headers as Record<string, string>).authorization });
      return Promise.resolve(new Response(JSON.stringify({ object: 'list', data: [{ id: 'Qwen3-8B' }, { id: 'Qwen3-30B-A3B' }] })));
    }) as typeof fetch;
    expect(await listModels({ baseUrl: 'http://m/v1', apiKey: '' }, fakeFetch)).toEqual(['Qwen3-30B-A3B', 'Qwen3-8B']);
    await listModels({ baseUrl: 'http://m/v1', apiKey: 'k' }, fakeFetch);
    expect(seen).toEqual([
      { url: 'http://m/v1/models', auth: undefined },
      { url: 'http://m/v1/models', auth: 'Bearer k' },
    ]);
    const notFound = (() => Promise.resolve(new Response('no', { status: 404 }))) as unknown as typeof fetch;
    await expect(listModels({ baseUrl: 'http://m/v1', apiKey: '' }, notFound)).rejects.toThrow(/HTTP 404/);
  });
});

describe('eval profile template', () => {
  it('renders local only: fallback route and empty keys dropped, read-only web tools', () => {
    const p = parse(renderProfile(readFileSync(TEMPLATE, 'utf8'), LOCAL)) as Profile;
    expect(p.platform_toolsets.api_server).toEqual(['web']);
    expect(p.security.allow_private_urls).toBe(true);
    expect(p.model).toMatchObject({ default: 'Qwen3-8B-4bit', base_url: 'http://studio.example:8000/v1' });
    expect(p.model).not.toHaveProperty('api_key');
    expect(p.platforms.api_server.extra.model_routes).toEqual({
      'eval-local': { model: 'Qwen3-8B-4bit', base_url: 'http://studio.example:8000/v1' },
    });
  });

  it('adds the fallback route when configured', () => {
    const p = parse(renderProfile(readFileSync(TEMPLATE, 'utf8'), { ...LOCAL, ...FALLBACK })) as Profile;
    expect(p.platforms.api_server.extra.model_routes['eval-fallback']).toEqual({
      model: 'big-model',
      base_url: 'https://api.example/v1',
      api_key: 'fb-key',
    });
  });

  it('refuses to render without the local model', () => {
    expect(() => renderProfile(readFileSync(TEMPLATE, 'utf8'), {})).toThrow(/EVAL_LOCAL_BASE_URL/);
  });

  it('writes config.yaml readable by its owner only', () => {
    const dir = mkdtempSync(join(tmpdir(), 'evals-profile-'));
    try {
      const path = writeProfile(TEMPLATE, join(dir, 'eval'), { ...LOCAL, ...FALLBACK });
      expect(statSync(path).mode & 0o777).toBe(0o600);
      expect(JSON.stringify(parse(readFileSync(path, 'utf8')))).not.toContain('${');
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });
});

describe('run.ts with only the local model configured', () => {
  let stub: Stub;
  let dir: string;
  beforeAll(async () => {
    stub = await startStub({ apiKey: 'secret', profile: 'eval', reply: oracleReply({ pagesUrl: 'http://127.0.0.1:18098' }) });
    dir = mkdtempSync(join(tmpdir(), 'evals-local-'));
  });
  afterAll(async () => {
    await stub.close();
    rmSync(dir, { recursive: true, force: true });
  });

  it('runs local only, records the model id and marks the fallback not configured', async () => {
    const logs: string[] = [];
    const code = await main(
      ['--hermes-url', stub.url, '--only', 'triage', '--repeats', '1', '--pages-port', '18098', '--poll-ms', '2', '--results', dir],
      { HERMES_API_KEY: 'secret', ...LOCAL },
      (s) => logs.push(s),
    );
    expect(code).toBe(0);
    const date = isoDate(new Date());
    const models = stub.requests.filter((q) => q.method === 'POST' && q.path === '/p/eval/v1/runs').map((q) => (q.body as { model: string }).model);
    expect(new Set(models)).toEqual(new Set(['eval-local']));
    const local = JSON.parse(readFileSync(join(dir, `${date}-local.json`), 'utf8')) as RunFile;
    expect(local.modelId).toBe('Qwen3-8B-4bit');
    expect(readFileSync(join(dir, `${date}-local.md`), 'utf8')).toContain('`eval-local` → `Qwen3-8B-4bit`');
    expect(existsSync(join(dir, `${date}-fallback.json`))).toBe(false);
    const summary = readFileSync(join(dir, `${date}-summary.md`), 'utf8');
    expect(summary).toContain('| local pass | local median | fallback |');
    expect(summary).toContain('not configured');
  }, 30_000);
});
