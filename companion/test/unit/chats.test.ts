import { describe, expect, it } from 'vitest';
import { effortsFor } from '../../src/control/chats.ts';

describe('effortsFor', () => {
  const options = {
    providers: [
      { slug: 'anthropic', capabilities: { sonnet: { reasoning: true, can_disable_reasoning: true } } },
      { slug: 'openrouter', capabilities: { sonnet: { reasoning: false }, deep: { reasoning: true, reasoning_efforts: ['minimal', 'high', 'none'] } } },
    ],
  };

  it('offers off and the usual levels when the model declares none', () => {
    expect(effortsFor(options, 'anthropic', 'sonnet')).toEqual({ reasoning: true, efforts: ['none', 'low', 'medium', 'high', 'xhigh'] });
  });

  it('reads the row of the model\'s own provider first', () => {
    expect(effortsFor(options, 'openrouter', 'sonnet')).toEqual({ reasoning: false, efforts: [] });
  });

  it('keeps a model\'s declared levels, without a second off', () => {
    expect(effortsFor(options, 'openrouter', 'deep')).toEqual({ reasoning: true, efforts: ['none', 'minimal', 'high'] });
  });

  it('treats a model Hermes does not know as reasoning (its default)', () => {
    expect(effortsFor({}, 'x', 'y')).toEqual({ reasoning: true, efforts: ['none', 'low', 'medium', 'high', 'xhigh'] });
  });
});
