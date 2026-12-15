import { describe, expect, it } from 'vitest';
import { fivesIn, needsComfort } from '../../src/lib/freshSlash';

describe('Fresh Slash support rule (same as the game\'s card)', () => {
  it('a 5 after that is higher than before, or with no before', () => {
    expect(needsComfort(2, 5, 1)).toBe(true);
    expect(needsComfort(undefined, 5, 1)).toBe(true);
    expect(needsComfort(5, 5, 1)).toBe(false);
    expect(needsComfort(3, 4, 0)).toBe(false);
  });
  it('a second 5 in a day', () => {
    expect(needsComfort(5, 5, 2)).toBe(true);
    expect(needsComfort(5, 3, 2)).toBe(true);
    expect(needsComfort(undefined, undefined, 2)).toBe(true);
  });
  it('counts 5s in a session\'s answers', () => {
    expect(fivesIn({ frustrationBefore: 5, frustrationAfter: 5 })).toBe(2);
    expect(fivesIn({ frustrationBefore: 5 })).toBe(1);
    expect(fivesIn({ frustrationAfter: 4 })).toBe(0);
    expect(fivesIn(null)).toBe(0);
  });
});
