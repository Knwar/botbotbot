import { isMap, isScalar, isSeq, parseDocument, type Document, type Node as YamlNode } from 'yaml';
import { HttpProblem } from '../http/errors.ts';

/**
 * config.yaml as the app sees it: secrets written straight into the file are
 * replaced by a placeholder, and put back when the edited text is saved. The
 * app never sees a key ("Secrets are kept out of this file").
 */
export const SECRET_PLACEHOLDER = '<kept on the machine>';

const SECRET_KEY = /(^|_)(api_?key|key|token|secret|password|passwd|credentials?|auth|private_key|client_secret|access_token|refresh_token)$/i;
const SECRET_VALUE = /^(sk-|sk_|xox[abp]-|ghp_|gho_|github_pat_|AIza|hf_|glpat-|eyJ)[A-Za-z0-9._-]{8,}/;
/** `${VAR}` references are fine to show: the value lives in .env. */
const ENV_REF = /^\$\{[A-Za-z_][A-Za-z0-9_]*\}$/;

type Path = (string | number)[];

function isSecret(key: string | number | undefined, value: string): boolean {
  if (value === '' || value === SECRET_PLACEHOLDER || ENV_REF.test(value.trim())) return false;
  if (SECRET_VALUE.test(value.trim())) return true;
  if (typeof key !== 'string') return false;
  // `key_env: MODEL_API_KEY` names a variable; it is not one.
  if (/_env$/i.test(key)) return false;
  return SECRET_KEY.test(key);
}

/** Every string scalar with its path. */
function walk(node: unknown, path: Path, out: { path: Path; key: string | number | undefined; node: YamlNode }[]): void {
  if (isMap(node)) {
    for (const pair of node.items) {
      const k = isScalar(pair.key) ? pair.key.value : pair.key;
      const key = typeof k === 'string' || typeof k === 'number' ? k : String(k);
      walk(pair.value, [...path, key], out);
    }
  } else if (isSeq(node)) {
    node.items.forEach((item, i) => { walk(item, [...path, i], out); });
  } else if (isScalar(node) && typeof node.value === 'string') {
    out.push({ path, key: path.at(-1), node: node as YamlNode });
  }
}

function parse(text: string): Document {
  const doc = parseDocument(text, { keepSourceTokens: false });
  if (doc.errors.length > 0) {
    const e = doc.errors[0];
    throw new HttpProblem(400, 'invalid_yaml', `Not valid YAML: ${e?.message.split('\n', 1)[0] ?? 'parse error'}`);
  }
  return doc;
}

export interface Masked {
  yaml: string;
  /** How many values were masked. */
  masked: number;
}

/** The file with its secrets replaced by the placeholder. Unparseable text is shown as it is only when it holds nothing secret-looking. */
export function maskConfig(text: string): Masked {
  let doc: Document;
  try {
    doc = parse(text);
  } catch {
    // A broken file: mask line by line, so the user can still see and fix it.
    let masked = 0;
    const yaml = text
      .split('\n')
      .map((line) => {
        const m = /^(\s*-?\s*)([A-Za-z0-9_.-]+)(\s*:\s*)(.+)$/.exec(line);
        if (m !== null && isSecret(m[2], (m[4] ?? '').replace(/^["']|["']$/g, ''))) {
          masked++;
          return `${m[1] ?? ''}${m[2] ?? ''}${m[3] ?? ''}"${SECRET_PLACEHOLDER}"`;
        }
        return line;
      })
      .join('\n');
    return { yaml, masked };
  }
  const scalars: { path: Path; key: string | number | undefined; node: YamlNode }[] = [];
  walk(doc.contents, [], scalars);
  let masked = 0;
  for (const s of scalars) {
    const v = (s.node as unknown as { value: string }).value;
    if (isSecret(s.key, v)) {
      (s.node as unknown as { value: string }).value = SECRET_PLACEHOLDER;
      masked++;
    }
  }
  return { yaml: masked === 0 ? text : doc.toString({ lineWidth: 0 }), masked };
}

function samePath(a: Path, b: Path): boolean {
  return a.length === b.length && a.every((x, i) => String(x) === String(b[i]));
}

/**
 * The edited text with each placeholder replaced by the secret at the same
 * path in `current` (the file on the machine). A placeholder anywhere else is
 * refused: the secret it stood for is not known there.
 */
export function restoreSecrets(edited: string, current: string): string {
  if (!edited.includes(SECRET_PLACEHOLDER)) {
    parse(edited);
    return edited;
  }
  const doc = parse(edited);
  const now: { path: Path; key: string | number | undefined; node: YamlNode }[] = [];
  walk(doc.contents, [], now);
  const before: { path: Path; key: string | number | undefined; node: YamlNode }[] = [];
  try {
    walk(parse(current).contents, [], before);
  } catch {
    before.length = 0;
  }
  for (const s of now) {
    const node = s.node as unknown as { value: string };
    if (node.value !== SECRET_PLACEHOLDER) continue;
    const orig = before.find((b) => samePath(b.path, s.path));
    const value = orig === undefined ? undefined : (orig.node as unknown as { value: string }).value;
    if (value === undefined || !isSecret(orig?.key, value)) {
      throw new HttpProblem(400, 'secret_placeholder_moved', `${s.path.join('.')}: "${SECRET_PLACEHOLDER}" stands for a secret only where it was; set the value under API keys instead`);
    }
    node.value = value;
  }
  return doc.toString({ lineWidth: 0 });
}

/** Strips values from an /api/env answer: the app learns only whether each key is set. */
export function envStatus(env: unknown): Record<string, { isSet: boolean; description: string; provider: string | null; isPassword: boolean; url: string | null; advanced: boolean }> {
  const out: Record<string, { isSet: boolean; description: string; provider: string | null; isPassword: boolean; url: string | null; advanced: boolean }> = {};
  if (typeof env !== 'object' || env === null) return out;
  for (const [name, raw] of Object.entries(env as Record<string, unknown>)) {
    if (typeof raw !== 'object' || raw === null) continue;
    const r = raw as Record<string, unknown>;
    out[name] = {
      isSet: r.is_set === true,
      description: typeof r.description === 'string' ? r.description : '',
      provider: typeof r.provider === 'string' && r.provider !== '' ? r.provider : null,
      isPassword: r.is_password === true,
      url: typeof r.url === 'string' ? r.url : null,
      advanced: r.advanced === true,
    };
  }
  return out;
}
