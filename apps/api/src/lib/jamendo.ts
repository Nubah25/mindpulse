/**
 * Jamendo (https://developer.jamendo.com/v3.0) — free, full-length Creative Commons music.
 * Only metadata passes through the API; audio streams straight from Jamendo to the person's device.
 * Without JAMENDO_CLIENT_ID (or when Jamendo is slow or down) callers fall back to the bundled tracks.
 */
import type { MusicMood } from '@prisma/client';
import type { CatalogueTrack } from './music';
import { allowed, countRequest } from '../music/budget';
import { musicConfig } from '../music/config';

const BASE = 'https://api.jamendo.com/v3.0/tracks/';
const TIMEOUT_MS = 3_000;
/** Kept only as long as the browse cache (Jamendo's terms: cache only what the app needs). */
const ttlMs = () => musicConfig.browseCacheSeconds() * 1000;
const cache = new Map<string, { at: number; tracks: CatalogueTrack[] }>();

export const jamendoEnabled = () => musicConfig.jamendoEnabled();

interface JamendoTrack {
  id: string;
  name: string;
  artist_name: string;
  duration: number;
  image?: string;
  album_image?: string;
  audio: string;
  shareurl?: string;
  license_ccurl?: string;
  musicinfo?: { vocalinstrumental?: string };
}

/** "http://creativecommons.org/licenses/by-nc-sa/3.0/" → "CC BY-NC-SA 3.0". */
export function licenceName(url: string | undefined): string | null {
  const m = url?.match(/licenses\/([a-z-]+)\/([\d.]+)/i);
  return m ? `CC ${m[1].toUpperCase()} ${m[2]}` : null;
}

/** Jamendo sends some names HTML-encoded ("Bessonn&amp;sa"). */
export function decodeEntities(s: string): string {
  const named: Record<string, string> = { amp: '&', quot: '"', apos: "'", lt: '<', gt: '>', nbsp: ' ' };
  return s.replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (m, e: string) => {
    if (e[0] === '#') {
      const code = e[1].toLowerCase() === 'x' ? parseInt(e.slice(2), 16) : parseInt(e.slice(1), 10);
      return Number.isFinite(code) && code > 0 && code < 0x110000 ? String.fromCodePoint(code) : m;
    }
    return named[e.toLowerCase()] ?? m;
  });
}

/**
 * Titles about suicide or self-harm: never offered anywhere, searched for or not.
 */
const HARMFUL_TITLE = /\b(suicid\w*|self[- ]?harm\w*|kill(?:ing)? (?:my|your|him|her|them)sel(?:f|ves)|end(?:ing)? (?:my life|it all)|want(?:ing)? to die|overdos\w*|cut(?:ting)? (?:my|your)sel(?:f|ves))\b|আত্মহত্যা/iu;
/**
 * Heavy titles (sadness, death, pain…). A mental-health app shouldn't recommend them, whatever the mood (the iso
 * principle lifts low moods; it never deepens them), so they stay out of every list MindPulse picks: categories,
 * trending and mood mixes. Someone who searches for such a song by name still finds it.
 */
const HEAVY_TITLE = /\b(sad|sadness|sorrow|cry|crying|tears?|grief|grieving|mourn\w*|funeral|death|dead|die|dying|kill\w*|murder\w*|blood|bloody|pain|painful|hurt\w*|depress\w*|hopeless\w*|lonel\w*|despair|misery|miserable|hate|hell|broken|cutting|bad intentions)\b/i;
export const harmfulTitle = (title: string) => HARMFUL_TITLE.test(title);
export const heavyTitle = (title: string) => HEAVY_TITLE.test(title);
/** Not for a list MindPulse picks: harmful or heavy. */
export const darkTitle = (title: string) => harmfulTitle(title) || heavyTitle(title);

/** Only plain web links are kept (never javascript:, data: or other schemes). */
const httpUrl = (u: string | undefined | null) => (u && /^https?:\/\/[^\s]+$/i.test(u) ? u.slice(0, 1000) : null);

function toTrack(t: JamendoTrack, mood: MusicMood | null, energy: number): CatalogueTrack {
  return {
    source: 'jamendo',
    externalId: String(t.id),
    title: decodeEntities(t.name).slice(0, 200),
    artist: decodeEntities(t.artist_name).slice(0, 200),
    durationSec: Number.isFinite(t.duration) ? Math.round(t.duration) : null,
    artworkUrl: httpUrl(t.image) ?? httpUrl(t.album_image),
    streamUrl: httpUrl(t.audio),
    licence: licenceName(t.license_ccurl),
    pageUrl: httpUrl(t.shareurl),
    moodTags: mood ? [mood] : [],
    energy,
    instrumental: t.musicinfo?.vocalinstrumental === 'instrumental',
  };
}

async function query(params: Record<string, string>, mood: MusicMood | null, energy: number): Promise<CatalogueTrack[]> {
  const id = process.env.JAMENDO_CLIENT_ID;
  if (!id) throw new Error('JAMENDO_CLIENT_ID is not set');
  const key = JSON.stringify([params, mood, energy]);
  const hit = cache.get(key);
  if (hit && Date.now() - hit.at < ttlMs()) return hit.tracks;
  // Mood mixes count against Jamendo's monthly budget like browsing (past 95%, only saved songs play).
  if (!(await allowed('jamendo', 'browse'))) throw new Error('Jamendo monthly budget reached');
  countRequest('jamendo');
  const qs = new URLSearchParams({ client_id: id, format: 'json', audioformat: 'mp32', include: 'musicinfo', imagesize: '200', ...params });
  const res = await fetch(`${BASE}?${qs}`, { signal: AbortSignal.timeout(TIMEOUT_MS) });
  if (!res.ok) throw new Error(`Jamendo ${res.status}`);
  const body = (await res.json()) as { headers?: { status?: string; error_message?: string }; results?: JamendoTrack[] };
  if (body.headers?.status && body.headers.status !== 'success') throw new Error(`Jamendo: ${body.headers.error_message ?? body.headers.status}`);
  const tracks = (body.results ?? []).map((t) => toTrack(t, mood, energy)).filter((t) => t.streamUrl && !darkTitle(t.title));
  cache.set(key, { at: Date.now(), tracks });
  if (cache.size > 500) cache.delete(cache.keys().next().value!);
  return tracks;
}

/** Tracks for one stage of a mood's path (tags are OR-ed). */
export function moodTracks(mood: MusicMood, tags: string[], energy: number, instrumental: boolean, limit: number) {
  return query(
    { fuzzytags: tags.join('+'), limit: String(limit), order: 'popularity_month', ...(instrumental ? { vocalinstrumental: 'instrumental' } : {}) },
    mood,
    energy,
  );
}

export const _clearJamendoCache = () => cache.clear();
