/**
 * MindWord's built-in words ship inside the game (packages/games/assets/mindword). Every one must be calm, well
 * formed and playable: this checks the whole list on each run, so a careless edit can't ship.
 */
import { readFileSync } from 'fs';
import { join } from 'path';
import { describe, expect, it } from 'vitest';
import { matchCrisisKeywords } from '../../src/lib/crisis';
import { BANNED_THEMES, MINDWORD_CATEGORIES, bannedThemeIn, mindwordEntry } from '../../src/lib/mindword';
import { CRISIS_KEYWORDS, CRISIS_KEYWORDS_V2 } from '../../prisma/seed-data';

const ASSETS = join(__dirname, '../../../../packages/games/assets/mindword');
type Row = [string, string, string, string, string, string, string, string];
const data = JSON.parse(readFileSync(join(ASSETS, 'words.json'), 'utf8')) as {
  columns: string[];
  categories: Record<string, Row[]>;
  daily: string[];
};
const guesses = new Set(readFileSync(join(ASSETS, 'guesses.txt'), 'utf8').split('\n').filter(Boolean));
const entries = Object.entries(data.categories).flatMap(([category, rows]) =>
  rows.map(([word, difficulty, pos, clue, definition, example, synonym, affirmation]) => ({
    word, category, difficulty, pos, clue, definition, example,
    ...(synonym ? { synonym } : {}),
    ...(affirmation ? { affirmation } : {}),
  })),
);
const keywords = [...CRISIS_KEYWORDS, ...CRISIS_KEYWORDS_V2];

describe('MindWord built-in words', () => {
  it('has the five categories, at least 60 words each and 20 of each difficulty', () => {
    expect(Object.keys(data.categories).sort()).toEqual([...MINDWORD_CATEGORIES].sort());
    for (const rows of Object.values(data.categories)) {
      expect(rows.length).toBeGreaterThanOrEqual(60);
      for (const d of ['easy', 'medium', 'challenging']) expect(rows.filter((r) => r[1] === d).length).toBeGreaterThanOrEqual(20);
    }
    expect(entries.length).toBeGreaterThanOrEqual(300);
  });

  it('every entry is well formed, unique, and its clue does not give the word away', () => {
    const seen = new Set<string>();
    for (const e of entries) {
      const r = mindwordEntry.safeParse(e);
      expect(r.success, `${e.word}: ${r.success ? '' : r.error.issues[0].message}`).toBe(true);
      expect(seen.has(e.word), `${e.word} is listed twice`).toBe(false);
      seen.add(e.word);
      expect(e.clue.toLowerCase().includes(e.word), `${e.word}: clue`).toBe(false);
    }
  });

  it('motivational and peaceful words (only) carry an affirmation', () => {
    for (const e of entries) {
      expect(Boolean(e.affirmation), e.word).toBe(e.category === 'motivational' || e.category === 'peaceful');
    }
  });

  it('no word, clue, definition, example or affirmation has a crisis keyword or a heavy theme', () => {
    for (const e of entries) {
      for (const s of Object.values(e)) {
        expect(matchCrisisKeywords(s, keywords).level, `${e.word}: "${s}"`).toBe('none');
        expect(BANNED_THEMES.exec(s)?.[0], `${e.word}: "${s}"`).toBeUndefined();
      }
    }
  });

  it('Daily Word answers are calm five-letter words that the game also accepts as guesses', () => {
    expect(data.daily.length).toBeGreaterThanOrEqual(365);
    expect(new Set(data.daily).size).toBe(data.daily.length);
    for (const w of data.daily) {
      expect(w).toMatch(/^[a-z]{5}$/);
      expect(guesses.has(w), w).toBe(true);
      expect(matchCrisisKeywords(w, keywords).level, w).toBe('none');
      expect(BANNED_THEMES.test(w), w).toBe(false);
    }
    expect(guesses.size).toBeGreaterThan(8000);
    for (const g of guesses) expect(g).toMatch(/^[a-z]{5}$/);
  });

  it('the theme filter catches heavy words but not innocent ones that contain them', () => {
    for (const bad of ['dying', 'death', 'lonely', 'failure', 'killed', 'illness', 'war', 'self-harm', 'grief']) {
      expect(bannedThemeIn({ words: [{ clue: `a ${bad} thing` }] })?.match.toLowerCase(), bad).toBeTruthy();
    }
    for (const ok of ['harmony', 'painting', 'skill', 'studied', 'gravy', 'warmth', 'cute', 'diet', 'gunwale', 'illuminate']) {
      expect(bannedThemeIn([ok]), ok).toBeNull();
    }
  });
});
