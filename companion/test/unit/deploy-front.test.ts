/**
 * Exposure rules of the Compose stack (spec §2, ADR-5): only the companion and
 * ntfy are reachable through the Tailscale front, nothing publishes a host
 * port (except the opt-in Caddy profile), Hermes stays on `backend`.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { parse } from 'yaml';

const deploy = new URL('../../../deploy/', import.meta.url);
const read = (p: string) => readFileSync(new URL(p, deploy), 'utf8');

interface Service {
  ports?: unknown[];
  profiles?: string[];
  network_mode?: string;
  networks?: string[];
  expose?: string[];
  image?: string;
  environment?: Record<string, string>;
}
const compose = parse(read('compose.yaml'), { merge: true }) as { services: Record<string, Service> };
const testOverlay = parse(read('compose.test.yaml'), {
  merge: true,
  customTags: [
    { tag: '!override', collection: 'seq', resolve: (v: unknown) => v },
    { tag: '!reset', collection: 'seq', resolve: (v: unknown) => v },
  ],
}) as { services: Record<string, Service> };

interface ServeConfig {
  TCP: Record<string, { HTTPS?: boolean }>;
  Web: Record<string, { Handlers: Record<string, { Proxy?: string; Path?: string; Text?: string }> }>;
  AllowFunnel?: Record<string, boolean>;
}
const serve = JSON.parse(read('tailscale/serve.json')) as ServeConfig;

describe('compose exposure', () => {
  it('publishes no host port outside the caddy profile', () => {
    for (const [name, svc] of Object.entries(compose.services)) {
      if (svc.profiles?.includes('caddy')) continue;
      expect(svc.ports, `${name} publishes ports`).toBeUndefined();
      expect(svc.network_mode === 'host', `${name} uses host networking`).toBe(false);
    }
  });

  it('keeps every long-running service on the backend network only', () => {
    for (const [name, svc] of Object.entries(compose.services)) {
      if (svc.network_mode === 'none') {
        // One-shot init jobs (hermes-init, ntfy-init): no network at all.
        expect(svc.networks, name).toBeUndefined();
        continue;
      }
      expect(svc.networks, name).toEqual(['backend']);
    }
  });

  it('pins every image by tag and digest, never latest', () => {
    const images = [...Object.values(compose.services), ...Object.values(testOverlay.services)]
      .map((s) => s.image)
      .filter((i): i is string => i !== undefined && !i.startsWith('botbotbot/'));
    expect(images.length).toBeGreaterThan(0);
    for (const image of images) {
      const ref = image.replace(/^\$\{HERMES_IMAGE:-(.*)\}$/, '$1');
      expect(ref, image).toMatch(/^[\w./-]+:[\w.-]+@sha256:[0-9a-f]{64}$/);
      expect(ref, image).not.toMatch(/:latest@/);
    }
  });

  it('pins the companion base image by digest too', () => {
    const arg = /^ARG NODE_IMAGE=(.+)$/m.exec(read('../companion/Dockerfile'))?.[1];
    expect(arg).toMatch(/^node:[\w.-]+@sha256:[0-9a-f]{64}$/);
    // The fake model and spike runner use the same Node image as the companion.
    expect(testOverlay.services['fake-model']?.image).toBe(arg);
    expect(testOverlay.services['spike-runner']?.image).toBe(arg);
  });

  it('publishes no host port in the test overlay either', () => {
    for (const [name, svc] of Object.entries(testOverlay.services)) {
      expect(svc.ports ?? [], name).toHaveLength(0); // caddy resets its ports with !reset
      expect(svc.network_mode === 'host', `${name} uses host networking`).toBe(false);
    }
  });
});

describe('test overlay', () => {
  it('points Hermes at the fake model', () => {
    expect(testOverlay.services.hermes?.environment).toMatchObject({
      MODEL_BASE_URL: 'http://fake-model:8080/v1',
      MODEL_NAME: 'fake-model',
    });
  });

  it('leaves the Tailscale front out and keeps the spike runner opt-in', () => {
    expect(testOverlay.services.tailscale?.profiles).toEqual(['never-in-tests']);
    expect(testOverlay.services['spike-runner']?.profiles).toEqual(['spikes']);
  });

  it('keeps the test-only services on the backend network', () => {
    for (const name of ['fake-model', 'spike-runner']) {
      expect(testOverlay.services[name]?.networks, name).toEqual(['backend']);
    }
  });
});

describe('tailscale serve config', () => {
  it('listens on 443 and 8443 only, with HTTPS', () => {
    expect(Object.keys(serve.TCP).sort()).toEqual(['443', '8443']);
    for (const port of Object.values(serve.TCP)) expect(port.HTTPS).toBe(true);
  });

  it('proxies to the companion and ntfy, and nothing else', () => {
    const targets = Object.entries(serve.Web).flatMap(([host, web]) =>
      Object.entries(web.Handlers).map(([path, h]) => `${host}${path} -> ${h.Proxy ?? 'not a proxy'}`),
    );
    expect(targets.sort()).toEqual([
      '${TS_CERT_DOMAIN}:443/ -> http://companion:8080',
      '${TS_CERT_DOMAIN}:8443/ -> http://ntfy:80',
    ]);
  });

  it('never enables Funnel (tailnet only)', () => {
    for (const allowed of Object.values(serve.AllowFunnel ?? {})) expect(allowed).toBe(false);
  });

  it('matches the ports the services listen on', () => {
    // 8090 is the delivery port for Hermes on `backend`; the front never routes to it (above).
    expect(compose.services.companion?.expose).toEqual(['8080', '8090']);
    expect(compose.services.ntfy?.expose).toEqual(['80']);
  });

  it('is the config the tailscale service loads, in userspace mode', () => {
    const env = compose.services.tailscale?.environment ?? {};
    expect(env.TS_SERVE_CONFIG).toBe('/config/serve.json');
    expect(env.TS_USERSPACE).toBe('true');
  });
});
