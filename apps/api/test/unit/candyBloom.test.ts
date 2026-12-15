import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';
import { candyConfig, checkCandyBloomConfig } from '../../src/lib/candyBloom';

const builtIn = JSON.parse(readFileSync(join(__dirname, '../../prisma/candy-bloom-levels.json'), 'utf8')) as { levels: Record<string, unknown>[] };
const level = (over: Record<string, unknown> = {}) => ({ id: 1, w: 8, h: 8, moves: 20, types: 5, seed: 7, goals: [{ type: 'score', count: 500 }], stars: [100, 200, 300], ...over });
const fails = (l: Record<string, unknown>) => {
  try {
    checkCandyBloomConfig({ levels: [l] });
    return '';
  } catch (e) {
    return (e as Error).message;
  }
};

describe('Candy Bloom levels', () => {
  it('the 60 built-in gardens pass and fit within the admin config size limit', () => {
    expect(builtIn.levels).toHaveLength(60);
    expect(candyConfig.safeParse({ levels: builtIn.levels }).success).toBe(true);
    expect(JSON.stringify({ levels: builtIn.levels }).length).toBeLessThan(50_000);
  });

  it('a simple level passes', () => expect(fails(level())).toBe(''));

  it('names the level and what to fix', () => {
    expect(fails(level({ stars: [300, 200, 100] }))).toBe('Level 1 (stars): star scores must rise');
  });

  it('keeps the board calm and playable', () => {
    expect(fails(level({ w: 12 }))).toMatch(/w/);
    expect(fails(level({ blocked: [0, 8, 16, 24, 32, 40] }))).toMatch(/column 1 needs at least 3 open tiles/);
    expect(fails(level({ blocked: [64] }))).toMatch(/inside the 8 × 8 board/);
    expect(fails(level({ moves: 200 }))).toMatch(/moves/);
  });

  it('goals must fit the garden', () => {
    expect(fails(level({ goals: [{ type: 'dew' }] }))).toMatch(/dew goal needs dew tiles/);
    expect(fails(level({ dew: [10], goals: [{ type: 'dew' }] }))).toBe('');
    expect(fails(level({ dew: [10], blocked: [10], goals: [{ type: 'dew' }] }))).toMatch(/blocked tile/);
    expect(fails(level({ pods: 2, goals: [{ type: 'pods', count: 2 }] }))).toBe('');
    expect(fails(level({ pods: 2, goals: [{ type: 'pods', count: 3 }] }))).toMatch(/equal the number of pods/);
    expect(fails(level({ goals: [{ type: 'collect', piece: 'peach', count: 10 }] }))).toMatch(/first 5 flowers/);
    expect(fails(level({ goals: [{ type: 'collect', piece: 'tulip', count: 10 }] }))).not.toBe('');
    expect(fails(level({ goals: [{ type: 'collect', piece: 'rose', count: 5 }, { type: 'collect', piece: 'rose', count: 6 }] }))).toMatch(/each flower once/);
    expect(fails(level({ goals: [] }))).not.toBe('');
  });

  it('level ids are unique', () => {
    expect(() => checkCandyBloomConfig({ levels: [level(), level()] })).toThrow(/unique/);
  });
});
