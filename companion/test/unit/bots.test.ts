import { describe, expect, it } from 'vitest';
import { BOT_COLORS, defaultColor, defaultDisplayName, listBots } from '../../src/bots.ts';
import { openDb } from '../../src/db/db.ts';
import type { Profile } from '../../src/hermes/profiles.ts';

const p = (botId: string): Profile => ({ botId, prefix: botId === 'default' ? '' : `/p/${botId}`, key: 'k' });

describe('bots', () => {
  it('derives default display metadata', () => {
    expect(defaultDisplayName('default')).toBe('Hermes');
    expect(defaultDisplayName('home-assistant_bot')).toBe('Home Assistant Bot');
    expect(defaultColor('default')).toBe(BOT_COLORS[0]);
    expect(defaultColor('research')).toBe(defaultColor('research'));
    expect(BOT_COLORS.slice(1)).toContain(defaultColor('research'));
  });

  it('lists default first, then by id, merging the bots table and leaving out hidden bots', () => {
    const db = openDb(':memory:');
    db.prepare("INSERT INTO bots (id, display_name, color, hidden) VALUES ('zeta', 'Z', 'not-a-colour', 0), ('secret', NULL, NULL, 1)").run();
    const bots = listBots([p('zeta'), p('default'), p('alpha'), p('secret')], db);
    expect(bots.map((b) => b.id)).toEqual(['default', 'alpha', 'zeta']);
    expect(bots[2]).toEqual({ id: 'zeta', displayName: 'Z', color: defaultColor('zeta'), avatar: null, profile: 'zeta', role: null, hidden: false, appearance: { avatar: { kind: 'generated', seed: 'zeta' }, background: { kind: 'none' }, chats: [] } });
    expect(listBots([p('default'), p('secret')], db, { includeHidden: true }).map((b) => [b.id, b.hidden])).toEqual([['default', false], ['secret', true]]);
    db.close();
  });
});
