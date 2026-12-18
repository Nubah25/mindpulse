/**
 * The Games section: exactly these five games, in this order. Anything else in the games table is a retired game,
 * kept (inactive) only so past sessions stay readable in the person's history.
 */
import { keywordAssessment } from './crisisPipeline';
import { HttpError } from './errors';

export const SECTION_GAMES = ['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas'] as const;
export const isSectionGame = (id: string) => (SECTION_GAMES as readonly string[]).includes(id);

/**
 * The modes a NEW session may use, per game. Retired modes (MindWord's Daily Word, Candy Bloom's Zen Garden, Fresh
 * Slash's Release and Zen Orchard) are refused for new sessions; old rows keep them and stay readable.
 */
export const GAME_MODES: Record<string, readonly string[]> = {
  echoes_of_joy: ['classic'],
  mindword: ['clue', 'relax', 'review'],
  candy_bloom: ['levels', 'zen'],
  fresh_slash: ['release', 'zen', 'frenzy'],
  mood_canvas: ['coloring', 'free'],
};

export function modeAllowed(gameId: string, mode: string | null | undefined): boolean {
  if (mode == null) return true;
  const allowed = GAME_MODES[gameId];
  return !allowed || allowed.includes(mode);
}

/** Readable names for every mode a session may have, including retired ones, for history and "Download my data". */
const MODE_LABELS: Record<string, Record<string, string>> = {
  echoes_of_joy: { classic: 'Play' },
  mindword: { clue: 'Clue Mode', relax: 'Relax Mode', review: 'Review', daily: 'Daily Word (no longer offered)' },
  candy_bloom: { levels: 'Garden Levels', zen: 'Zen Garden (no longer offered)' },
  fresh_slash: { frenzy: 'Frenzy', release: 'Release (no longer offered)', zen: 'Zen Orchard (no longer offered)' },
  mood_canvas: { coloring: 'Mood Coloring', free: 'Free Painting' },
};

export const modeLabel = (gameId: string, mode: string | null | undefined): string | null =>
  mode == null ? null : (MODE_LABELS[gameId]?.[mode] ?? mode);

/** Every string anywhere inside a value (for checking admin-editable game content). */
export function stringsIn(v: unknown, out: string[] = []): string[] {
  if (typeof v === 'string') out.push(v);
  else if (Array.isArray(v)) v.forEach((x) => stringsIn(x, out));
  else if (v && typeof v === 'object') Object.values(v).forEach((x) => stringsIn(x, out));
  return out;
}

/**
 * Admin-editable game text (cards, prompts, words, clues, affirmations, titles) must not contain crisis keywords:
 * games are meant to be calm. Throws a 400 naming the first problem.
 */
export async function assertCalmText(v: unknown) {
  for (const s of stringsIn(v)) {
    const m = await keywordAssessment(s);
    if (m.level !== 'none') throw new HttpError(400, `"${s.slice(0, 60)}" can't be saved: it contains a crisis keyword`, 'crisis_keyword');
  }
}
