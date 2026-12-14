/**
 * The Games hub's shared pieces on the web: each game's colour identity (the same values as the app's GameLook and
 * the API's colorTokens), its original thumbnail (the very same SVG files the app uses), and the mood suggestions.
 */
import type { Schemas } from '../api/client';

export interface Look { from: string; to: string; ink: string }

// Theme tokens: the built-in fallback when the API sends none (kept in step with packages/games look.dart).
export const GAME_LOOKS: Record<string, Look> = {
  echoes_of_joy: { from: '#FFD8C2', to: '#F7B9C4', ink: '#3A2A2E' }, // warm peach → soft rose
  mindword: { from: '#B9D7CE', to: '#C8F0DF', ink: '#1F3C3A' }, // sage → mint
  candy_bloom: { from: '#F9C6DA', to: '#D9C8F3', ink: '#3B2747' }, // pink → lavender
  fresh_slash: { from: '#FFB8A1', to: '#FFE38A', ink: '#4A2A12' }, // coral → sunny yellow
  mood_canvas: { from: '#BFE0F7', to: '#D8CBF2', ink: '#1E2F4A' }, // sky blue → lilac
};
const DEFAULT_LOOK: Look = { from: '#DCEBE6', to: '#F4EFE6', ink: '#1D2329' };

const HEX = /^#[0-9a-fA-F]{6}$/;
export function lookOf(id: string, tokens?: Record<string, string> | null): Look {
  const base = GAME_LOOKS[id] ?? DEFAULT_LOOK;
  const pick = (k: keyof Look) => (tokens && HEX.test(tokens[k] ?? '') ? tokens[k] : base[k]);
  return { from: pick('from'), to: pick('to'), ink: pick('ink') };
}

export const gradient = (l: Look) => `linear-gradient(135deg, ${l.from}, ${l.to})`;

// The same original SVGs the app draws (packages/games/assets/thumbnails), bundled by Vite.
const svgs = import.meta.glob('../../../../packages/games/assets/thumbnails/*.svg', { eager: true, query: '?url', import: 'default' }) as Record<string, string>;
export const THUMBNAILS: Record<string, string> = Object.fromEntries(
  Object.entries(svgs).map(([path, url]) => [path.split('/').pop()!.replace(/\.svg$/, ''), url]),
);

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
