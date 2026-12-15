/**
 * The Games hub's shared pieces on the web: each game's colour identity (the same values as the app's GameLook, the
 * API's colorTokens and the Tailwind `game-<id>-start/end` tokens), its logo (the very same SVG files the app uses,
 * copied from assets/games/logos by `npm run sync:logos`), and the mood suggestions.
 */
import type { Schemas } from '../api/client';
import tokens from './tokens.json';

export interface Look { from: string; to: string; ink: string }

// The built-in fallback when the API sends no colorTokens.
export const GAME_LOOKS: Record<string, Look> = Object.fromEntries(
  Object.entries(tokens).map(([id, t]) => [id, { from: t.start, to: t.end, ink: t.ink }]),
);
const DEFAULT_LOOK: Look = { from: '#DCEBE6', to: '#F4EFE6', ink: '#1D2329' };

const HEX = /^#[0-9a-fA-F]{6}$/;
export function lookOf(id: string, tokens?: Record<string, string> | null): Look {
  const base = GAME_LOOKS[id] ?? DEFAULT_LOOK;
  const pick = (k: keyof Look) => (tokens && HEX.test(tokens[k] ?? '') ? tokens[k] : base[k]);
  return { from: pick('from'), to: pick('to'), ink: pick('ink') };
}

export const gradient = (l: Look) => `linear-gradient(135deg, ${l.from}, ${l.to})`;

/** A very light tint of the game's gradient (about 11%), laid over the card's own surface colour. */
export const tint = (l: Look, alpha = 0x1c) => {
  const a = alpha.toString(16).padStart(2, '0');
  return `linear-gradient(135deg, ${l.from}${a}, ${l.to}${a})`;
};

/** Game id → logo file in public/game-logos (the same files as the app's assets/logos). */
export const LOGO_FILES: Record<string, string> = {
  echoes_of_joy: 'echoes-of-joy',
  mindword: 'mindword',
  candy_bloom: 'candy-bloom',
  fresh_slash: 'fresh-slash',
  mood_canvas: 'moodcanvas',
};
const SMALL_VARIANTS = new Set(['mindword', 'fresh-slash']);

/** The logo's URL, or null for a game without one (a retired game). Below 32 px the simplified variant is used. */
export function logoUrl(id: string, size = 64): string | null {
  const f = LOGO_FILES[id];
  if (!f) return null;
  return `/game-logos/${f}${size < 32 && SMALL_VARIANTS.has(f) ? '-small' : ''}.svg`;
}

/** "How are you feeling?" → the games that suit that mood, best first (same as the app). */
export const MOOD_SUGGESTIONS: Record<string, string[]> = {
  stressed: ['mood_canvas', 'echoes_of_joy', 'candy_bloom'],
  angry: ['fresh_slash', 'candy_bloom', 'echoes_of_joy'],
  low: ['echoes_of_joy', 'mood_canvas', 'mindword'],
  bored: ['candy_bloom', 'mindword', 'fresh_slash', 'echoes_of_joy'],
  focus: ['mindword', 'candy_bloom', 'echoes_of_joy'],
  relaxing: ['mood_canvas', 'candy_bloom', 'echoes_of_joy'],
};

export function suggestedGame(mood: string | null, available: string[]): string | null {
  if (!mood) return null;
  return MOOD_SUGGESTIONS[mood]?.find((id) => available.includes(id)) ?? null;
}

/** The most recent game left part-way (its progress carries a `resume` label), for the Continue card. */
export function continueFrom(progress: Schemas['GameProgress'][], available: string[], bn: boolean): { gameId: string; label: string } | null {
  const open = progress
    .filter((p) => available.includes(p.gameId) && p.state && typeof (p.state as Record<string, unknown>).resume === 'object')
    .sort((a, b) => b.updatedAt.localeCompare(a.updatedAt));
  if (!open.length) return null;
  const r = (open[0].state as { resume?: { label?: string; labelBn?: string } }).resume ?? {};
  const label = (bn && r.labelBn) || r.label;
  return label ? { gameId: open[0].gameId, label } : null;
}

/** A game's very first launch in this browser shows its how-to-play card (read, then mark seen once it's sent). */
const SEEN = (id: string) => `mp.games.seen.${id}`;
export function isFirstLaunch(id: string): boolean {
  try {
    return localStorage.getItem(SEEN(id)) == null;
  } catch {
    return false;
  }
}
export function markSeen(id: string) {
  try {
    localStorage.setItem(SEEN(id), '1');
  } catch {
    /* storage blocked: the card simply shows again next time */
  }
}
