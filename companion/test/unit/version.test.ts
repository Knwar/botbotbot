import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { API_MAJOR, apiBasePath } from '../../src/version.js';

describe('apiBasePath', () => {
  it('builds the versioned base path', () => {
    expect(apiBasePath()).toBe('/v1');
    expect(apiBasePath(2)).toBe('/v2');
  });

  it('rejects invalid majors', () => {
    expect(() => apiBasePath(0)).toThrow(RangeError);
    expect(() => apiBasePath(1.5)).toThrow(RangeError);
  });

  it('matches the major in the OpenAPI contract', () => {
    const spec = readFileSync(new URL('../../openapi/companion.v1.yaml', import.meta.url), 'utf8');
    const match = /^\s+version:\s*['"]?(\d+)\./m.exec(spec);
    expect(match?.[1]).toBe(String(API_MAJOR));
  });
});
