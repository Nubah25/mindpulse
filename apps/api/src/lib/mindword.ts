/**
 * MindWord content rules. The built-in words ship inside the game; admins can add words or hide built-in ones
 * through the game's config: `{ words: [...entries], hide: [...words] }`. Every word must be calm: no crisis
 * keywords and none of the themes below, so the game never surprises someone with a heavy word.
 */
import { z } from 'zod';
import { assertCalmText, stringsIn } from './games';
import { HttpError } from './errors';

export const MINDWORD_CATEGORIES = ['educational', 'relaxing', 'motivational', 'peaceful', 'vocabulary'] as const;
export const MINDWORD_DIFFICULTIES = ['easy', 'medium', 'challenging'] as const;

/**
 * Themes MindWord leaves out: death, self-harm, illness, violence, failure and loneliness. Whole words only, so
 * "harmony", "painting", "skill" and "studied" are fine.
 */
export const BANNED_THEMES =
  /\b(?:die[sd]?|dying|dead|death|deadly|kill\w*|murder\w*|suicid\w*|self[- ]?harm\w*|harm(?:ed|ing|ful|s)?|hurt\w*|cut(?:s|ting)?|blood\w*|bleed\w*|wound\w*|injur\w*|pain(?:s|ful)?|ill|illness\w*|sick\w*|disease\w*|cancer|hospital\w*|grave|graves|funeral\w*|grie(?:f|ve|ving|ved)|mourn\w*|war|wars|weapon\w*|guns?|gunfire|knife|knives|bomb\w*|shoot\w*|fight\w*|attack\w*|violen\w*|abuse\w*|fail\w*|failure\w*|defeat(?:ed|s)?|lose|loser\w*|lost|loss|lonel\w*|alone|isolat\w*|abandon\w*|hopeless\w*|worthless\w*)\b/i;

const text = (max: number) => z.string().trim().min(1).max(max);

export const mindwordEntry = z
  .object({
    word: z.string().trim().toLowerCase().regex(/^[a-z]{3,12}$/, 'a word of 3 to 12 letters, a to z only'),
    category: z.enum(MINDWORD_CATEGORIES),
    difficulty: z.enum(MINDWORD_DIFFICULTIES),
    pos: text(20),
    clue: text(120),
    definition: text(200),
    example: text(200),
    synonym: z.string().trim().max(30).optional(),
    affirmation: z.string().trim().max(120).optional(),
  })
  .strict();

export const mindwordConfig = z
  .object({
    words: z.array(mindwordEntry).max(300).default([]),
    hide: z.array(z.string().trim().toLowerCase().regex(/^[a-z]{3,12}$/)).max(300).default([]),
  })
  .strict();

export type MindwordConfig = z.infer<typeof mindwordConfig>;

/** The first banned-theme match in any string of a value, or null. */
export function bannedThemeIn(v: unknown): { text: string; match: string } | null {
  for (const s of stringsIn(v)) {
    const m = BANNED_THEMES.exec(s);
    if (m) return { text: s, match: m[0] };
  }
  return null;
}

/** Checks an admin's MindWord config; returns the cleaned config or throws a 400 that names the problem. */
export async function checkMindwordConfig(raw: unknown): Promise<MindwordConfig> {
  const r = mindwordConfig.safeParse(raw);
  if (!r.success) {
    const i = r.error.issues[0];
    throw new HttpError(400, `MindWord config: ${i.path.join('.') || '(root)'} ${i.message}`, 'invalid_config');
  }
  const seen = new Set<string>();
  for (const e of r.data.words) {
    if (seen.has(e.word)) throw new HttpError(400, `"${e.word}" is listed twice`, 'invalid_config');
    seen.add(e.word);
    if (e.clue.toLowerCase().includes(e.word)) throw new HttpError(400, `The clue for "${e.word}" gives the word away`, 'invalid_config');
  }
  const banned = bannedThemeIn(r.data);
  if (banned) throw new HttpError(400, `"${banned.text.slice(0, 60)}" can't be saved: MindWord keeps away from words like "${banned.match}"`, 'banned_theme');
  await assertCalmText(r.data);
  return r.data;
}
