/**
 * Modes that are no longer offered, and where an old link to one goes instead:
 * - MindWord's retired Daily Word: MindWord's intro sheet;
 * - Candy Bloom's retired Zen Garden: the Garden Levels map;
 * - Fresh Slash's retired Release and Zen Orchard: Frenzy.
 * Null: the link is fine as it is. The phone app follows the same table.
 */
export type ModeRedirect = { intro: string } | { play: string; mode: string };

export function retiredModeRedirect(gameId: string | null, mode: string | null): ModeRedirect | null {
  if (gameId === 'mindword' && mode === 'daily') return { intro: 'mindword' };
  if (gameId === 'candy_bloom' && mode === 'zen') return { play: 'candy_bloom', mode: 'levels' };
  if (gameId === 'fresh_slash' && (mode === 'release' || mode === 'zen')) return { play: 'fresh_slash', mode: 'frenzy' };
  return null;
}
