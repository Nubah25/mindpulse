/**
 * MoodCanvas (phase 6): coloring designs and synced pictures.
 *
 * A design is an SVG whose fillable areas are closed <path>s with ids (inside <g id="regions">), plus a line-art
 * layer (<g id="lines">). The game reads them with its own small reader (packages/games: svg.dart); the checks
 * here match what that reader accepts, so an uploaded design always opens in the game.
 *
 * Pictures stay on the person's device. Only when they turn on "Keep my artwork in sync" does a private,
 * encrypted copy come here; nothing ever analyses them or reads mood from colours.
 */
import { z } from 'zod';
import type { PrismaClient } from '@prisma/client';
import builtIn from '../../prisma/mood-canvas-designs.json';
import { prisma } from './prisma';

export const MOOD_CANVAS_MODES = ['free', 'coloring'] as const;
export const MOOD_CANVAS_CATEGORIES = ['flowers', 'landscapes', 'animals', 'space', 'butterflies', 'cozy', 'ocean', 'happy', 'mandala', 'inspirational'] as const;
export const MOOD_CANVAS_DIFFICULTIES = ['simple', 'medium', 'detailed'] as const;
export const MOOD_CANVAS_PALETTES = ['default', 'calm', 'happy', 'peaceful', 'energetic', 'dreamy', 'pastel', 'earthy', 'sunset'] as const;

/** A synced picture's PNG may be at most this big. */
export const MAX_ARTWORK_BYTES = 5 * 1024 * 1024;
/** An uploaded design's SVG may be at most this big (it travels inside the game's config). */
export const MAX_DESIGN_SVG = 200 * 1024;

export interface BuiltInDesign {
  id: string;
  title: string;
  category: string;
  difficulty: string;
  regions: number;
  source: string;
  licence: string;
  svg: string;
}
export const BUILT_IN_DESIGNS = builtIn as BuiltInDesign[];

// ───────────── Checking an SVG ─────────────

export interface SvgCheck {
  ok: boolean;
  /** Fillable areas found. */
  regions: number;
  /** Ids of the areas, in drawing order. */
  regionIds: string[];
  title?: string;
  category?: string;
  difficulty?: string;
  /** Everything that must be fixed before the design can be saved (empty when ok). */
  problems: string[];
}

const TAG = /<(\/?)([a-zA-Z][\w:-]*)((?:\s+[\w:-]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(\/?)>/g;
const ATTR = /([\w:-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g;

function attrs(s: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const m of s.matchAll(ATTR)) out[m[1]] = m[2] ?? m[3] ?? '';
  return out;
}

const unescape = (s: string) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, '&');

/**
 * Is every part of this path data closed? Each subpath (from an M/m) must end with Z/z, and the data must only
 * use the commands the game understands.
 */
export function pathClosed(d: string): { closed: boolean; valid: boolean } {
  const s = d.trim();
  if (!s) return { closed: false, valid: false };
  if (/[^MmLlHhVvCcSsQqTtAaZz0-9eE.,+\-\s]/.test(s)) return { closed: false, valid: false };
  if (!/^[Mm]/.test(s)) return { closed: false, valid: false };
  const parts = s.split(/(?=[Mm])/).map((p) => p.trim()).filter(Boolean);
  // Each part must end with Z and draw something (more than its starting point).
  const numbers = (p: string) => p.match(/[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?/g)?.length ?? 0;
  const closed = parts.every((p) => /[Zz]\s*$/.test(p) && numbers(p) > 2);
  return { closed, valid: true };
}

/**
 * Checks an SVG for MoodCanvas: a viewBox (or width/height), at least one fillable area, every area a closed
 * <path> with a unique id, and nothing that runs code or loads anything (scripts, event handlers, external
 * links, embedded images or HTML).
 */
export function checkDesignSvg(svg: string): SvgCheck {
  const problems: string[] = [];
  if (svg.length > MAX_DESIGN_SVG) problems.push(`The file is too big (${Math.round(svg.length / 1024)} KB; at most ${MAX_DESIGN_SVG / 1024} KB).`);
  if (/<script\b|<foreignObject\b|<iframe\b|<image\b|<use\b|<!ENTITY|<!DOCTYPE/i.test(svg)) problems.push('Remove scripts, embedded images, <use> and HTML: only shapes, groups and text are allowed.');
  if (/\son[a-z]+\s*=/i.test(svg)) problems.push('Remove event attributes (onclick, onload…).');
  if (/(?:xlink:)?href\s*=\s*["'](?!#)/i.test(svg) || /url\(\s*['"]?(?!#)/i.test(svg)) problems.push('Remove links to other files or websites.');

  let viewBox = false;
  let sawSvg = false;
  const sawRegionsGroup = /<g\b[^>]*\bid\s*=\s*["']regions["']/.test(svg);
  const groups: string[] = [];
  const regionIds: string[] = [];
  const meta: Pick<SvgCheck, 'title' | 'category' | 'difficulty'> = {};
  for (const m of svg.matchAll(TAG)) {
    const closing = m[1] === '/', name = m[2].toLowerCase(), a = attrs(m[3] ?? ''), selfClosing = m[4] === '/';
    if (name === 'svg' && !closing) {
      sawSvg = true;
      const vb = (a.viewBox ?? a.viewbox)?.trim().split(/[\s,]+/).map(Number);
      const w = parseFloat((a.width ?? '').replace('px', '')), h = parseFloat((a.height ?? '').replace('px', ''));
      viewBox = (vb?.length === 4 && vb.every(Number.isFinite) && vb[2] > 0 && vb[3] > 0) || (w > 0 && h > 0);
      if (a['data-title']) meta.title = unescape(a['data-title']);
      if (a['data-category']) meta.category = a['data-category'];
      if (a['data-difficulty']) meta.difficulty = a['data-difficulty'];
      continue;
    }
    if (name === 'g') {
      if (closing) groups.pop();
      else if (!selfClosing) groups.push(a.id ?? '');
      continue;
    }
    if (name !== 'path' || closing) continue;
    const inLines = groups.includes('lines');
    const isRegion = !inLines && (groups.includes('regions') || (!sawRegionsGroup && a.id !== undefined));
    if (!isRegion) continue;
    const id = a.id ?? '';
    if (!id) {
      problems.push('Every fillable area needs an id (a <path> inside the "regions" group has none).');
      continue;
    }
    const { closed, valid } = pathClosed(a.d ?? '');
    if (!valid) problems.push(`Area "${id}" has missing or unreadable path data.`);
    else if (!closed) problems.push(`Area "${id}" is not closed (each part must end with Z).`);
    regionIds.push(id);
  }
  if (!sawSvg) problems.push('This is not an SVG file.');
  else if (!viewBox) problems.push('The SVG needs a viewBox (or a width and height).');
  if (sawSvg && regionIds.length === 0) problems.push('No fillable areas: put closed <path>s with ids inside <g id="regions">.');
  const seen = new Set<string>();
  const dups = new Set<string>();
  for (const id of regionIds) (seen.has(id) ? dups : seen).add(id);
  for (const id of dups) problems.push(`Two areas share the id "${id}".`);
  if (regionIds.length > 600) problems.push(`Too many areas (${regionIds.length}; at most 600).`);
  return { ok: problems.length === 0, regions: regionIds.length, regionIds, ...meta, problems: [...new Set(problems)] };
}

// ───────────── Designs ─────────────

let builtInsReady: Promise<void> | null = null;

/**
 * Copies the built-in designs into the table the first time they're needed (only those that are missing; an
 * admin's on/off choice is never changed). Cheap after the first call in a process.
 */
export function ensureBuiltInDesigns(db: PrismaClient = prisma): Promise<void> {
  builtInsReady ??= (async () => {
    const have = await db.moodCanvasDesign.count({ where: { builtIn: true } });
    if (have >= BUILT_IN_DESIGNS.length) return;
    await db.moodCanvasDesign.createMany({
      data: BUILT_IN_DESIGNS.map((d) => ({ id: d.id, title: d.title, category: d.category, difficulty: d.difficulty, regions: d.regions, svg: d.svg, builtIn: true, source: d.source, licence: d.licence })),
      skipDuplicates: true,
    });
  })().catch((e) => {
    builtInsReady = null;
    throw e;
  });
  return builtInsReady;
}

/** For tests: forget that the built-ins were copied (the test database is reset between files). */
export function resetBuiltInDesignsCache() {
  builtInsReady = null;
}

const categoryOrder = new Map<string, number>(MOOD_CANVAS_CATEGORIES.map((c, i) => [c, i]));
const difficultyOrder = new Map<string, number>(MOOD_CANVAS_DIFFICULTIES.map((c, i) => [c, i]));

export interface DesignIndexEntry {
  id: string;
  title: string;
  category: string;
  difficulty: string;
  regions: number;
  source: string;
  licence: string;
  /** Only for uploaded designs: the built-in ones ship inside the app. */
  svg?: string;
}

/** The switched-on designs, in display order: what the game's config lists. */
export async function designIndex(category?: string): Promise<DesignIndexEntry[]> {
  await ensureBuiltInDesigns();
  const rows = await prisma.moodCanvasDesign.findMany({
    where: { isActive: true, ...(category ? { category } : {}) },
    select: { id: true, title: true, category: true, difficulty: true, regions: true, source: true, licence: true, builtIn: true, svg: true },
  });
  rows.sort((a, b) =>
    (categoryOrder.get(a.category) ?? 99) - (categoryOrder.get(b.category) ?? 99) ||
    (difficultyOrder.get(a.difficulty) ?? 9) - (difficultyOrder.get(b.difficulty) ?? 9) ||
    a.title.localeCompare(b.title));
  return rows.map(({ builtIn, svg, ...d }) => (builtIn ? d : { ...d, svg }));
}

/** The game's config with its design list added (GET /games and GET /games/mood_canvas/config). */
export async function withDesigns(config: unknown): Promise<Record<string, unknown>> {
  return { ...((config ?? {}) as Record<string, unknown>), designs: await designIndex() };
}

// ───────────── Sessions ─────────────

/** What one MoodCanvas session may log. Never the picture; never a guess about mood from colours. */
export const moodCanvasMetrics = z
  .object({
    sessionLengthS: z.number().int().min(0).max(24 * 3600).optional(),
    mode: z.enum(MOOD_CANVAS_MODES),
    designId: z.string().max(80).optional(),
    category: z.enum(MOOD_CANVAS_CATEGORIES).optional(),
    difficulty: z.enum(MOOD_CANVAS_DIFFICULTIES).optional(),
    strokes: z.number().int().min(0).max(1_000_000),
    fills: z.number().int().min(0).max(1_000_000),
    undoCount: z.number().int().min(0).max(1_000_000),
    colorsUsedCount: z.number().int().min(0).max(100_000),
    paletteUsed: z.enum(MOOD_CANVAS_PALETTES),
    completed: z.boolean(),
    saved: z.boolean(),
    exported: z.boolean(),
  })
  .strict()
  .refine((m) => m.mode === 'coloring' || (m.designId === undefined && m.category === undefined && m.difficulty === undefined), {
    message: 'Free painting has no design',
    path: ['designId'],
  })
  .refine((m) => m.mode === 'free' || m.designId !== undefined, { message: 'Coloring needs the designId', path: ['designId'] });
