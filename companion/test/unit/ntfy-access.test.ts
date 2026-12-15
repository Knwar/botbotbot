import { readFileSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const deploy = (f: string): string => fileURLToPath(new URL(`../../../deploy/${f}`, import.meta.url));

describe('ntfy access (spec §7, F13)', () => {
  const add = readFileSync(deploy('ntfy-add-phone.sh'), 'utf8');

  it('gives each phone read-only access on up*, never write', () => {
    const grants = add.split('\n').filter((l) => l.includes('ntfy access'));
    expect(grants).toHaveLength(1);
    expect(grants[0]).toMatch(/'up\*' (ro|read-only)( >\/dev\/null)?$/);
    expect(add).not.toMatch(/'up\*' (rw|wo|write|read-write|write-only)/);
  });

  it('names the user phone-<name> and rejects odd names', () => {
    expect(add).toContain('user="phone-$name"');
    expect(add).toContain("*[!A-Za-z0-9_-]*");
  });

  it('both scripts are executable', () => {
    for (const f of ['ntfy-add-phone.sh', 'ntfy-remove-phone.sh']) expect(statSync(deploy(f)).mode & 0o111).not.toBe(0);
  });
});
