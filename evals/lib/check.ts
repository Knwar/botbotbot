// Scores a run's final output against a task's check.
import type { Check, ContainsEntry } from './tasks.ts';

export interface Verdict {
  /** null when the check is manual (scored later by a person). */
  passed: boolean | null;
  reason: string;
}

/** Finds the JSON object in a model answer: a ```json fence, the whole text, or the outermost {...}. */
export function extractJson(output: string): unknown {
  const candidates: string[] = [];
  const fence = /```(?:json)?\s*([\s\S]*?)```/i.exec(output);
  if (fence?.[1]) candidates.push(fence[1]);
  candidates.push(output);
  const start = output.indexOf('{');
  const end = output.lastIndexOf('}');
  if (start !== -1 && end > start) candidates.push(output.slice(start, end + 1));
  for (const c of candidates) {
    try {
      return JSON.parse(c.trim()) as unknown;
    } catch {
      // try the next candidate
    }
  }
  return undefined;
}

function norm(v: unknown): string {
  if (typeof v === 'string') return v.trim().toLowerCase().replace(/\s+/g, ' ');
  return JSON.stringify(v);
}

/** Every key in `expected` must be present in `actual` with a matching value (extra keys are allowed). */
export function jsonSubsetMatches(expected: unknown, actual: unknown, path = '$'): string | null {
  if (Array.isArray(expected)) {
    if (!Array.isArray(actual)) return `${path}: expected a list`;
    if (actual.length !== expected.length) return `${path}: expected ${String(expected.length)} items, got ${String(actual.length)}`;
    for (let i = 0; i < expected.length; i++) {
      const r = jsonSubsetMatches(expected[i], actual[i], `${path}[${String(i)}]`);
      if (r) return r;
    }
    return null;
  }
  if (typeof expected === 'object' && expected !== null) {
    if (typeof actual !== 'object' || actual === null || Array.isArray(actual)) return `${path}: expected an object`;
    const a = actual as Record<string, unknown>;
    for (const [k, v] of Object.entries(expected)) {
      if (!(k in a)) return `${path}.${k}: missing`;
      const r = jsonSubsetMatches(v, a[k], `${path}.${k}`);
      if (r) return r;
    }
    return null;
  }
  // Scalars: strings compare trimmed and case-insensitively; a number may come back as its string.
  if (typeof expected === 'number' && typeof actual === 'string' && actual.trim() === String(expected)) return null;
  if (norm(expected) !== norm(actual)) return `${path}: expected ${JSON.stringify(expected)}, got ${JSON.stringify(actual)}`;
  return null;
}

function containsEntry(haystack: string, entry: ContainsEntry): boolean {
  const options = typeof entry === 'string' ? [entry] : entry;
  return options.some((o) => haystack.includes(o.toLowerCase()));
}

export function score(check: Check, output: string): Verdict {
  switch (check.type) {
    case 'json_match': {
      const parsed = extractJson(output);
      if (parsed === undefined) return { passed: false, reason: 'no JSON object found in the output' };
      const miss = jsonSubsetMatches(check.expected, parsed);
      return miss ? { passed: false, reason: miss } : { passed: true, reason: 'json matches' };
    }
    case 'regex': {
      const ok = new RegExp(check.expected, check.flags).test(output);
      return { passed: ok, reason: ok ? 'regex matches' : `no match for /${check.expected}/${check.flags ?? ''}` };
    }
    case 'contains': {
      const hay = output.toLowerCase();
      const missing = check.expected.filter((e) => !containsEntry(hay, e));
      return missing.length === 0
        ? { passed: true, reason: 'all expected text present' }
        : { passed: false, reason: `missing: ${missing.map((m) => JSON.stringify(m)).join(', ')}` };
    }
    case 'manual':
      return { passed: null, reason: 'manual review' };
  }
}
