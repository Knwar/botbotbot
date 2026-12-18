/** Small readers for Hermes's JSON, which the companion never trusts to have a shape. */
export type Obj = Record<string, unknown>;

export const obj = (x: unknown): Obj => (typeof x === 'object' && x !== null && !Array.isArray(x) ? (x as Obj) : {});
export const arr = (x: unknown): unknown[] => (Array.isArray(x) ? x : []);
export const str = (x: unknown): string | null => (typeof x === 'string' ? x : null);
export const num = (x: unknown): number | null => (typeof x === 'number' && Number.isFinite(x) ? x : null);
export const bool = (x: unknown): boolean => x === true;

/** Hermes times are ISO strings or epoch seconds; the contract's are ISO strings. */
export function isoOf(x: unknown): string | null {
  if (typeof x === 'number' && Number.isFinite(x)) return new Date(x * 1000).toISOString();
  if (typeof x === 'string' && x !== '') {
    const t = Date.parse(x);
    return Number.isNaN(t) ? null : new Date(t).toISOString();
  }
  return null;
}

export function msOf(x: unknown): number | null {
  const iso = isoOf(x);
  return iso === null ? null : Date.parse(iso);
}
