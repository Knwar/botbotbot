import { describe, expect, it } from 'vitest';
import { ConfigError, loadConfig } from '../../src/config.ts';

describe('loadConfig', () => {
  it('defaults match deploy/compose.yaml', () => {
    expect(loadConfig({})).toEqual({
      host: '0.0.0.0',
      port: 8080,
      dataDir: '/var/lib/companion',
      dbPath: '/var/lib/companion/companion.db',
      hermesUrl: 'http://hermes:8642',
      hermesDataDir: '/hermes',
      logLevel: 'info',
      trustProxy: [],
      bodyLimit: 1048576,
      allowUntestedHermes: false,
      minAppVersion: '0.0.1',
      publicUrl: null,
      ntfyUrl: 'http://ntfy:80',
      ntfyPublicUrl: null,
      ntfyCompanionPassword: null,
      modelBaseUrl: null,
      hermesDeliveryToken: null,
      deliveryPort: 8090,
      hermesDashboardUrl: null,
      hermesDashboardToken: null,
      hermesEnv: {},
      machineName: 'hermes',
      hermesContainerHome: '/opt/data',
      webhookPublicUrl: null,
      hermesMode: 'bundled',
      hermesRemote: null,
    });
  });

  describe('HERMES_MODE=remote (an existing Hermes)', () => {
    const remote = { HERMES_MODE: 'remote', HERMES_URL: 'http://host.docker.internal:8642', HERMES_WEB_URL: 'http://host.docker.internal:9120/' };

    it('reads the web URL, the sign-in kind and the keys, and ignores the bundled model settings', () => {
      expect(loadConfig({ ...remote, MODEL_NAME: 'm', MODEL_API_KEY: 'k' })).toMatchObject({
        hermesMode: 'remote',
        hermesUrl: 'http://host.docker.internal:8642',
        hermesDashboardUrl: 'http://host.docker.internal:9120',
        hermesDashboardToken: null,
        hermesEnv: {},
        hermesRemote: { webUrl: 'http://host.docker.internal:9120', webPublicUrl: 'http://host.docker.internal:9120', auth: 'password', token: null, apiKey: null },
      });
      const token = 't'.repeat(40);
      expect(loadConfig({ ...remote, HERMES_WEB_TOKEN: token, HERMES_API_KEY: 'k'.repeat(32), HERMES_WEB_PUBLIC_URL: 'https://hermes.tail.ts.net' }).hermesRemote).toEqual({
        webUrl: 'http://host.docker.internal:9120',
        webPublicUrl: 'https://hermes.tail.ts.net',
        auth: 'token',
        token,
        apiKey: 'k'.repeat(32),
      });
      expect(loadConfig({ ...remote, HERMES_AUTH: 'browser' }).hermesRemote?.auth).toBe('browser');
    });

    it.each([
      [{ HERMES_URL: '' }, /needs HERMES_URL/],
      [{ HERMES_WEB_URL: '' }, /needs HERMES_WEB_URL/],
      [{ HERMES_WEB_URL: 'ftp://x' }, /HERMES_WEB_URL must be http/],
      [{ HERMES_AUTH: 'magic' }, /HERMES_AUTH must be one of token, password, browser/],
      [{ HERMES_AUTH: 'password', HERMES_WEB_TOKEN: 't'.repeat(40) }, /set HERMES_AUTH=token/],
      [{ HERMES_WEB_TOKEN: 'short' }, /HERMES_WEB_TOKEN must be at least 16/],
      [{ HERMES_DATA_DIR: '/hermes' }, /HERMES_DATA_DIR is only for HERMES_MODE=bundled/],
      [{ HERMES_DASHBOARD_TOKEN: 'x'.repeat(40) }, /use HERMES_WEB_TOKEN/],
      [{ HERMES_DELIVERY_TOKEN: 'x'.repeat(40) }, /collects routine results itself/],
    ])('refuses %o', (extra, message) => {
      expect(() => loadConfig({ ...remote, ...extra })).toThrow(message);
    });

    it('refuses remote settings in bundled mode, and an unknown mode', () => {
      expect(() => loadConfig({ HERMES_WEB_URL: 'http://x:9120' })).toThrow(/only for HERMES_MODE=remote/);
      expect(() => loadConfig({ HERMES_MODE: 'cloud' })).toThrow(/HERMES_MODE must be bundled or remote/);
    });
  });

  it('reads the delivery token and refuses a short one', () => {
    const token = 'a'.repeat(32);
    expect(loadConfig({ HERMES_DELIVERY_TOKEN: token, DELIVERY_PORT: '9000' })).toMatchObject({ hermesDeliveryToken: token, deliveryPort: 9000 });
    expect(() => loadConfig({ HERMES_DELIVERY_TOKEN: 'short' })).toThrow(/HERMES_DELIVERY_TOKEN/);
  });

  it('reads the Hermes gate, ntfy, public URL and model settings', () => {
    expect(
      loadConfig({
        COMPANION_ALLOW_UNTESTED_HERMES: '1',
        MIN_APP_VERSION: '1.2.3',
        PUBLIC_URL: 'https://bbb.tail.ts.net/',
        NTFY_URL: 'http://ntfy:8080',
        NTFY_PUBLIC_URL: 'https://bbb.tail.ts.net:8443',
        NTFY_COMPANION_PASSWORD: 'pw',
        MODEL_BASE_URL: 'http://mac:8000/v1',
      }),
    ).toMatchObject({
      allowUntestedHermes: true,
      minAppVersion: '1.2.3',
      publicUrl: 'https://bbb.tail.ts.net',
      ntfyUrl: 'http://ntfy:8080',
      ntfyPublicUrl: 'https://bbb.tail.ts.net:8443',
      ntfyCompanionPassword: 'pw',
      modelBaseUrl: 'http://mac:8000/v1',
    });
    expect(loadConfig({ COMPANION_ALLOW_UNTESTED_HERMES: 'yes' }).allowUntestedHermes).toBe(false);
  });

  it('reads the environment', () => {
    const c = loadConfig({
      HOST: '127.0.0.1',
      PORT: '9000',
      DATA_DIR: '/data',
      HERMES_URL: 'http://h:1/',
      LOG_LEVEL: 'debug',
      TRUST_PROXY: '172.18.0.5, fd00::/8, tailscale',
      PUBLIC_URL: 'https://bot.example.ts.net/',
    });
    expect(c).toMatchObject({
      host: '127.0.0.1',
      port: 9000,
      dbPath: '/data/companion.db',
      hermesUrl: 'http://h:1',
      logLevel: 'debug',
      trustProxy: ['172.18.0.5', 'fd00::/8', 'tailscale'],
      publicUrl: 'https://bot.example.ts.net',
    });
    expect(loadConfig({ DB_PATH: '/x/y.db' }).dbPath).toBe('/x/y.db');
  });

  it.each([
    [{ PORT: 'eighty' }, /PORT must be an integer/],
    [{ PORT: '70000' }, /PORT must be between/],
    [{ LOG_LEVEL: 'loud' }, /LOG_LEVEL/],
    [{ HERMES_URL: 'hermes:8642' }, /HERMES_URL must be http/],
    [{ HERMES_URL: 'not a url' }, /HERMES_URL is not a URL/],
    [{ HERMES_URL: 'http://u:p@hermes' }, /credentials/],
    [{ TRUST_PROXY: 'side car' }, /TRUST_PROXY/],
    [{ TRUST_PROXY: '10.0.0.300' }, /TRUST_PROXY/],
    [{ PUBLIC_URL: 'http://bot.example' }, /PUBLIC_URL must be https/],
    [{ PUBLIC_URL: 'https://bot.example/?x=1' }, /PUBLIC_URL/],
    [{ TRUST_PROXY: '10.0.0.0/33' }, /TRUST_PROXY/],
    [{ BODY_LIMIT: '10' }, /BODY_LIMIT/],
    [{ PUBLIC_URL: 'http://bbb.tail.ts.net' }, /PUBLIC_URL must be https/],
    [{ MIN_APP_VERSION: '1.2' }, /MIN_APP_VERSION/],
    [{ MODEL_BASE_URL: 'ftp://x' }, /MODEL_BASE_URL must be http/],
  ])('rejects %o', (env, message) => {
    expect(() => loadConfig(env)).toThrow(ConfigError);
    expect(() => loadConfig(env)).toThrow(message);
  });
});
