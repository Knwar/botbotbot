/**
 * Risk patterns (spec §6): an approval is `high` when Hermes flags it or its
 * command or tool input matches one of these (case-insensitive). The list can
 * only grow: test/unit/inbox.test.ts pins every entry.
 */
export const RISK_PATTERNS: readonly RegExp[] = [
  /\brm\s+-\w*[rf]/i,
  /\bsudo\b/i,
  /\bdd\b/i,
  /\bmkfs/i,
  /chmod\s+(-R\s+)?777/i,
  /(curl|wget)[^|]*\|\s*(ba)?sh/i,
  /git\s+push/i,
  /\bDROP\s+(TABLE|DATABASE)\b/i,
  /\bDELETE\s+FROM\b/i,
  /\b(pay|payment|invoice|transfer|purchase|checkout)\b/i,
];

/** A tool name containing one of these is high risk. */
export const RISK_TOOL_WORDS: readonly string[] = ['send', 'email', 'post', 'publish'];

export interface RiskInput {
  /** Hermes flagged it (`risk: "high"` or `dangerous: true`). */
  flagged?: boolean;
  command?: string | null;
  description?: string | null;
  tool?: string | null;
}

export function riskOf(input: RiskInput): 'low' | 'high' {
  if (input.flagged === true) return 'high';
  const tool = input.tool?.toLowerCase() ?? '';
  if (RISK_TOOL_WORDS.some((w) => tool.includes(w))) return 'high';
  const text = [input.command, input.description].filter((s): s is string => typeof s === 'string').join('\n');
  return RISK_PATTERNS.some((re) => re.test(text)) ? 'high' : 'low';
}
