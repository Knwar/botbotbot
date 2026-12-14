import { join } from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { startPagesServer, type PagesServer } from '../lib/pages.ts';

let pages: PagesServer;
let base: string;
beforeAll(async () => {
  pages = await startPagesServer(join(import.meta.dirname, '..', 'fixtures', 'pages'));
  base = `http://127.0.0.1:${String(pages.port)}`;
});
afterAll(() => pages.close());

describe('pages server', () => {
  it('serves the fixed pages, with / as index.html', async () => {
    const r = await fetch(`${base}/`);
    expect(r.status).toBe(200);
    expect(r.headers.get('content-type')).toContain('text/html');
    expect(await r.text()).toContain('Harbourview Makerspace');
    expect(await (await fetch(`${base}/hours.html`)).text()).toContain('16:00');
    expect(pages.hits).toContain('/hours.html');
  });

  it('refuses paths outside the pages folder and writes', async () => {
    expect((await fetch(`${base}/..%2Fmail%2F01-prod-disk-full.txt`)).status).toBe(404);
    expect((await fetch(`${base}/missing.html`)).status).toBe(404);
    expect((await fetch(`${base}/index.html`, { method: 'POST' })).status).toBe(405);
  });
});
