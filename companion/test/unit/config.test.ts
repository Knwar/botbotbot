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
    });
  });

  it('reads the environment', () => {
    const c = loadConfig({
      HOST: '127.0.0.1',
      PORT: '9000',
      DATA_DIR: '/data',
      HERMES_URL: 'http://h:1/',
      LOG_LEVEL: 'debug',
      TRUST_PROXY: '172.18.0.5, fd00::/8',
    });
    expect(c).toMatchObject({
      host: '127.0.0.1',
      port: 9000,
      dbPath: '/data/companion.db',
      hermesUrl: 'http://h:1',
      logLevel: 'debug',
      trustProxy: ['172.18.0.5', 'fd00::/8'],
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
    [{ TRUST_PROXY: 'sidecar' }, /TRUST_PROXY/],
    [{ TRUST_PROXY: '10.0.0.0/33' }, /TRUST_PROXY/],
    [{ BODY_LIMIT: '10' }, /BODY_LIMIT/],
  ])('rejects %o', (env, message) => {
    expect(() => loadConfig(env)).toThrow(ConfigError);
    expect(() => loadConfig(env)).toThrow(message);
  });
});
