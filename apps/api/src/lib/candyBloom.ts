/**
 * Candy Bloom's gardens. The 60 built-in levels ship inside the game (so it plays offline) and are also the
 * game's starting config, `{ levels: [...] }`, which admins edit in the level editor. Every level here must read in
 * the game's engine (packages/games/lib/src/games/candy_bloom/engine.dart, Level.fromJson) and stay calm: a few
 * blocked tiles, every column open, goals that fit the board. Whether a level can be finished is checked by the
 * editor's "Check" (the game's own checker, run in the web embed) before an admin saves.
 */
import { z } from 'zod';
import { HttpError } from './errors';

export const CANDY_PIECES = ['rose', 'lemon', 'mint', 'berry', 'sky', 'peach'] as const;
export const CANDY_MODES = ['levels', 'zen'] as const;

const int = (min: number, max: number) => z.number().int().min(min).max(max);

export const candyGoal = z.discriminatedUnion('type', [
  z.object({ type: z.literal('collect'), piece: z.enum(CANDY_PIECES), count: int(1, 200) }).strict(),
  z.object({ type: z.literal('score'), count: int(1, 100_000) }).strict(),
  z.object({ type: z.literal('dew') }).strict(),
  z.object({ type: z.literal('pods'), count: int(1, 9) }).strict(),
]);

export const candyLevel = z
  .object({
    id: int(1, 9999),
    w: int(5, 9),
    h: int(5, 9),
    moves: int(5, 60),
    types: int(4, 6),
    seed: int(0, 2 ** 32 - 1),
    blocked: z.array(int(0, 80)).max(20).optional(),
    dew: z.array(int(0, 80)).max(81).optional(),
    pods: int(0, 9).optional(),
    goals: z.array(candyGoal).min(1).max(3),
    stars: z.array(int(1, 1_000_000)).length(3),
  })
  .strict()
  .superRefine((l, ctx) => {
    const cells = l.w * l.h;
    const blocked = new Set(l.blocked ?? []);
    const dew = new Set(l.dew ?? []);
    const issue = (message: string, path: (string | number)[]) => ctx.addIssue({ code: 'custom', message, path });
    if ([...blocked, ...dew].some((c) => c >= cells)) issue(`cells must be inside the ${l.w} × ${l.h} board`, ['blocked']);
    if (blocked.size !== (l.blocked ?? []).length || dew.size !== (l.dew ?? []).length) issue('a cell is listed twice', ['dew']);
    if (blocked.size > cells / 4) issue('at most a quarter of the board can be blocked', ['blocked']);
    for (let x = 0; x < l.w; x++) {
      let open = 0;
      for (let y = 0; y < l.h; y++) if (!blocked.has(y * l.w + x)) open++;
      if (open < 3) issue(`column ${x + 1} needs at least 3 open tiles`, ['blocked']);
    }
    if ([...dew].some((c) => blocked.has(c))) issue('dew cannot sit on a blocked tile', ['dew']);
    const kinds = l.goals.map((g) => g.type);
    if (new Set(kinds.filter((k) => k !== 'collect')).size !== kinds.filter((k) => k !== 'collect').length) issue('each goal type once (collect can repeat for different flowers)', ['goals']);
    const flowers = l.goals.flatMap((g) => (g.type === 'collect' ? [g.piece] : []));
    if (new Set(flowers).size !== flowers.length) issue('each flower once', ['goals']);
    if (flowers.some((p) => CANDY_PIECES.indexOf(p) >= l.types)) issue(`only the first ${l.types} flowers grow in this garden`, ['goals']);
    if (kinds.includes('dew') !== dew.size > 0) issue('a dew goal needs dew tiles, and dew tiles need a dew goal', ['goals']);
    const podGoal = l.goals.find((g) => g.type === 'pods');
    if (!!podGoal !== (l.pods ?? 0) > 0) issue('a seed-pod goal needs pods, and pods need a seed-pod goal', ['goals']);
    if (podGoal && podGoal.count !== l.pods) issue('the seed-pod goal must equal the number of pods', ['goals']);
    if ((l.pods ?? 0) > Math.min(3, l.w)) issue('at most 3 seed pods', ['pods']);
    if (!(l.stars[0] < l.stars[1] && l.stars[1] < l.stars[2])) issue('star scores must rise', ['stars']);
  });

export const candyConfig = z
  .object({ levels: z.array(candyLevel).min(1).max(100) })
  .strict()
  .superRefine((c, ctx) => {
    const ids = c.levels.map((l) => l.id);
    if (new Set(ids).size !== ids.length) ctx.addIssue({ code: 'custom', message: 'level ids must be unique', path: ['levels'] });
  });

export type CandyConfig = z.infer<typeof candyConfig>;

/** Checks an edited Candy Bloom config; the error names the level and what to fix. */
export function checkCandyBloomConfig(config: Record<string, unknown>): CandyConfig {
  const r = candyConfig.safeParse(config);
  if (r.success) return r.data;
  const first = r.error.issues[0];
  const [, index, ...rest] = first.path;
  const where = typeof index === 'number' ? `Level ${index + 1}${rest.length ? ` (${rest.join('.')})` : ''}: ` : '';
  throw new HttpError(400, `${where}${first.message}`, 'invalid_level');
}
