import { describe, expect, it } from 'vitest';
import { BUILT_IN_DESIGNS, checkDesignSvg, moodCanvasMetrics, pathClosed } from '../../src/lib/moodCanvas';

const svg = (regions: string, extra = '') => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">${extra}<g id="regions">${regions}</g><g id="lines"><path d="M0 50 L100 50"/></g></svg>`;

describe('MoodCanvas design check', () => {
  it('passes all 82 built-in designs, with the area counts the game reads', () => {
    expect(BUILT_IN_DESIGNS.length).toBeGreaterThanOrEqual(80);
    for (const d of BUILT_IN_DESIGNS) {
      const c = checkDesignSvg(d.svg);
      expect(c.problems, d.id).toEqual([]);
      expect(c.regions, d.id).toBe(d.regions);
      expect([c.title, c.category, c.difficulty], d.id).toEqual([d.title, d.category, d.difficulty]);
      expect(d.licence).toBe('CC0-1.0');
      expect(d.source).toBe('MindPulse team');
    }
    const perCategory = new Map<string, number>();
    for (const d of BUILT_IN_DESIGNS) perCategory.set(d.category, (perCategory.get(d.category) ?? 0) + 1);
    expect(perCategory.size).toBe(10);
    for (const [c, n] of perCategory) expect(n, c).toBeGreaterThanOrEqual(8);
  });

  it('closed paths: every part ends with Z and draws something', () => {
    expect(pathClosed('M0 0 L10 0 L10 10 Z')).toEqual({ closed: true, valid: true });
    expect(pathClosed('m0 0 h10 v10 z M20 20 a5 5 0 1 1 10 0 a5 5 0 1 1 -10 0Z')).toEqual({ closed: true, valid: true });
    expect(pathClosed('M0 0 L10 0 L10 10')).toEqual({ closed: false, valid: true });
    expect(pathClosed('M0 0 L10 0 Z M5 5 L6 6')).toEqual({ closed: false, valid: true });
    expect(pathClosed('M0 0 Z')).toEqual({ closed: false, valid: true });
    expect(pathClosed('')).toEqual({ closed: false, valid: false });
    expect(pathClosed('L0 0 Z')).toEqual({ closed: false, valid: false });
    expect(pathClosed('M0 0 X1 1 Z')).toEqual({ closed: false, valid: false });
  });

  it('names each problem: no id, open area, repeated id, no areas, no viewBox', () => {
    expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50Z"/><path id="b" d="M50 50H100V100Z"/>'))).toMatchObject({ ok: true, regions: 2, regionIds: ['a', 'b'] });
    expect(checkDesignSvg(svg('<path d="M0 0H50V50Z"/>')).problems.join(' ')).toMatch(/needs an id/);
    expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50"/>')).problems.join(' ')).toMatch(/"a" is not closed/);
    expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50Z"/><path id="a" d="M0 0H5V5Z"/>')).problems.join(' ')).toMatch(/share the id "a"/);
    expect(checkDesignSvg(svg('')).problems.join(' ')).toMatch(/No fillable areas/);
    expect(checkDesignSvg('<svg><g id="regions"><path id="a" d="M0 0H5V5Z"/></g></svg>').problems.join(' ')).toMatch(/viewBox/);
    expect(checkDesignSvg('<html></html>').problems.join(' ')).toMatch(/not an SVG/);
    // Without a "regions" group, any path with an id is an area (the game reads it the same way).
    expect(checkDesignSvg('<svg viewBox="0 0 10 10"><path id="x" d="M0 0H5V5Z"/><path d="M0 0L5 5"/></svg>')).toMatchObject({ ok: true, regions: 1 });
  });

  it('refuses anything that could run code or load something', () => {
    for (const bad of ['<script>alert(1)</script>', '<image href="http://x/y.png"/>', '<foreignObject><div/></foreignObject>', '<rect onclick="x()"/>', '<use href="#a"/>', '<rect fill="url(http://x)"/>', '<a href="https://example.com"><rect/></a>']) {
      expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50Z"/>', bad)).ok, bad).toBe(false);
    }
    expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50Z"/>', '<defs><linearGradient id="g"/></defs><rect fill="url(#g)"/>')).ok).toBe(true);
    expect(checkDesignSvg(svg('<path id="a" d="M0 0H50V50Z"/>', `<!-- ${'x'.repeat(210 * 1024)} -->`)).problems.join(' ')).toMatch(/too big/);
  });
});

describe('MoodCanvas session metrics', () => {
  const base = { mode: 'coloring', designId: 'flowers-daisy', category: 'flowers', difficulty: 'simple', strokes: 2, fills: 14, undoCount: 1, colorsUsedCount: 6, paletteUsed: 'calm', completed: true, saved: true, exported: false, sessionLengthS: 300 };
  it('accepts what the game logs, and nothing else', () => {
    expect(moodCanvasMetrics.safeParse(base).success).toBe(true);
    expect(moodCanvasMetrics.safeParse({ mode: 'free', strokes: 40, fills: 1, undoCount: 3, colorsUsedCount: 5, paletteUsed: 'default', completed: false, saved: true, exported: true }).success).toBe(true);
    expect(moodCanvasMetrics.safeParse({ ...base, dominantColor: '#ff0000' }).success).toBe(false);
    expect(moodCanvasMetrics.safeParse({ ...base, moodGuess: 'sad' }).success).toBe(false);
    expect(moodCanvasMetrics.safeParse({ ...base, mode: 'free' }).success).toBe(false);
    const { designId: _d, ...noDesign } = base;
    expect(moodCanvasMetrics.safeParse(noDesign).success).toBe(false);
    expect(moodCanvasMetrics.safeParse({ ...base, paletteUsed: 'neon' }).success).toBe(false);
  });
});
