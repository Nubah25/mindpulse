/**
 * Fresh Slash (phase 5). The game's Release mode asks "How frustrated or tense do you feel?" (1–5, optional)
 * before and after a 90-second round. When the answer suggests the person is still carrying a lot, the game shows
 * "Still feeling a lot?" (chat · Safe Box · Get support now · Not now) and the API logs a comfort support event.
 * The rule is the same on both sides (packages/games: needsSupportCard).
 */
export const FRESH_MODES = ['release', 'zen', 'frenzy'] as const;

/**
 * A 5 after the round that is higher than before (or with no "before"), or a 5 for the second time today.
 * [fivesToday] counts every 5 answered in Fresh Slash today, this session's included.
 */
export function needsComfort(before: number | undefined, after: number | undefined, fivesToday: number): boolean {
  return (after === 5 && (before === undefined || before < 5)) || fivesToday >= 2;
}

/** How many 5s a session's answers hold (before and after each count). */
export function fivesIn(metrics: unknown): number {
  if (!metrics || typeof metrics !== 'object') return 0;
  const m = metrics as Record<string, unknown>;
  return (m.frustrationBefore === 5 ? 1 : 0) + (m.frustrationAfter === 5 ? 1 : 0);
}
