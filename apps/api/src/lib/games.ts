/**
 * The Games section: exactly these five games, in this order. Anything else in the games table is a retired game,
 * kept (inactive) only so past sessions stay readable in the person's history.
 */
import { keywordAssessment } from './crisisPipeline';
import { HttpError } from './errors';

export const SECTION_GAMES = ['echoes_of_joy', 'mindword', 'candy_bloom', 'fresh_slash', 'mood_canvas'] as const;
export const isSectionGame = (id: string) => (SECTION_GAMES as readonly string[]).includes(id);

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
