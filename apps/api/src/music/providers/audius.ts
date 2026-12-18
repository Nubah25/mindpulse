/**
 * Audius (https://api.audius.co/v1): the main catalogue. Open Music License; see docs/music-licences.md.
 * Read-only calls need no credentials; AUDIUS_API_KEY (public by design) raises the rate limit. Play counting
 * stays on, so artists get credit for plays.
 */
import { harmfulTitle, heavyTitle } from '../../lib/jamendo';
import { musicConfig } from '../config';
import { providerGet } from '../http';
import { ProviderDownError, TrackUnavailableError, type MusicProvider, type Page, type ProviderPage, type ProviderTrack, type SearchQuery } from '../types';

const BASE = 'https://api.audius.co/v1';
const APP = 'MindPulse';
export const OML = { label: 'Audius Open Music License', url: 'https://openaudiofoundation.org/open-music-license.pdf' };
/** Not music: never shown in music results. */
const NOT_MUSIC = new Set(['podcasts', 'audiobooks', 'comedy', 'spoken word']);

interface AudiusTrack {
  id: string;
  title: string;
  duration?: number;
  genre?: string | null;
  mood?: string | null;
  tags?: string | null;
  permalink?: string;
  play_count?: number;
  is_streamable?: boolean;
  is_stream_gated?: boolean;
  is_delete?: boolean;
  is_available?: boolean;
  is_unlisted?: boolean;
  parental_warning_type?: string | null;
  access?: { stream?: boolean };
  artwork?: Record<string, string | string[]> | null;
  user?: { id?: string; name?: string; handle?: string; is_deactivated?: boolean; is_available?: boolean };
}

const httpUrl = (u: unknown) => (typeof u === 'string' && /^https:\/\/[^\s]+$/i.test(u) ? u.slice(0, 1000) : null);
const INSTRUMENTAL_GENRES = new Set(['ambient', 'classical', 'lo-fi', 'soundtrack']);

/** Can this be offered to listeners at all? (gated, deleted, hidden, not music or a harmful title → no). */
export function playable(t: AudiusTrack): boolean {
  return (
    !!t?.id && !!t.title && t.is_streamable !== false && t.is_stream_gated !== true && t.access?.stream !== false &&
    t.is_delete !== true && t.is_available !== false && t.is_unlisted !== true &&
    t.user?.is_deactivated !== true && t.user?.is_available !== false &&
    !NOT_MUSIC.has((t.genre ?? '').toLowerCase()) && !harmfulTitle(t.title)
  );
}

export function toTrack(t: AudiusTrack): ProviderTrack {
  const art = t.artwork ?? {};
  const tags = `${t.tags ?? ''} ${t.title}`.toLowerCase();
  return {
    provider: 'audius',
    id: String(t.id),
    ref: `audius:${t.id}`,
    title: t.title.slice(0, 200),
    artist: (t.user?.name || t.user?.handle || 'Unknown artist').slice(0, 200),
    artworkUrl: httpUrl(art['150x150']) ?? httpUrl(art['480x480']),
    artworkUrlLarge: httpUrl(art['1000x1000']) ?? httpUrl(art['480x480']),
    durationSec: Number.isFinite(t.duration) ? Math.round(t.duration!) : 0,
    genre: t.genre || null,
    mood: t.mood || null,
    providerName: 'Audius',
    providerUrl: t.permalink ? `https://audius.co${t.permalink}` : `https://audius.co/tracks/${t.id}`,
    licence: OML,
    artistKey: `audius:${t.user?.id ?? t.user?.handle ?? t.id}`,
    popularity: t.play_count ?? 0,
    instrumental: /\binstrumental\b/.test(tags) ? true : INSTRUMENTAL_GENRES.has((t.genre ?? '').toLowerCase()) ? true : null,
    explicit: !!t.parental_warning_type,
    heavy: heavyTitle(t.title),
  };
}

function headers(): Record<string, string> {
  const k = musicConfig.audiusKey();
  return k ? { 'x-api-key': k } : {};
}

async function list(path: string, params: URLSearchParams, want: number): Promise<ProviderPage> {
  params.set('app_name', APP);
  const { status, body } = await providerGet('audius', `${BASE}${path}?${params}`, headers());
  if (status !== 200) throw new ProviderDownError('audius', `status ${status}`);
  const data = (body as { data?: AudiusTrack[] })?.data ?? [];
  return { items: data.filter(playable).map(toTrack), done: data.length < want };
}

export const audius: MusicProvider = {
  id: 'audius',
  enabled: musicConfig.audiusEnabled,

  search(q: SearchQuery, page: Page) {
    const p = new URLSearchParams({ limit: String(page.limit), offset: String(page.offset), sort_method: q.sort ?? 'relevant' });
    if (q.text.trim()) p.set('query', q.text.trim());
    for (const g of q.genres ?? []) p.append('genre', g);
    for (const m of q.moods ?? []) p.append('mood', m);
    return list('/tracks/search', p, page.limit);
  },

  trending(page: Page, genre?: string) {
    const p = new URLSearchParams({ limit: String(page.limit), offset: String(page.offset), time: 'week' });
    if (genre) p.set('genre', genre);
    return list('/tracks/trending', p, page.limit);
  },

  async getTracks(ids: string[]) {
    const out = new Map<string, ProviderTrack | 'unavailable'>();
    for (let i = 0; i < ids.length; i += 50) {
      const chunk = ids.slice(i, i + 50);
      const p = new URLSearchParams({ app_name: APP });
      for (const id of chunk) p.append('id', id);
      const { status, body } = await providerGet('audius', `${BASE}/tracks?${p}`, headers());
      if (status !== 200) throw new ProviderDownError('audius', `status ${status}`);
      const found = new Map(((body as { data?: AudiusTrack[] })?.data ?? []).map((t) => [String(t.id), t]));
      // The provider answered: a song it didn't return, or can no longer stream, is gone.
      for (const id of chunk) {
        const t = found.get(id);
        out.set(id, t && playable(t) ? toTrack(t) : 'unavailable');
      }
    }
    return out;
  },

  async resolvePlayback(id: string) {
    const p = new URLSearchParams({ app_name: APP, no_redirect: 'true' });
    const { status, body } = await providerGet('audius', `${BASE}/tracks/${encodeURIComponent(id)}/stream?${p}`, headers());
    const url = httpUrl((body as { data?: unknown })?.data);
    if (status === 404 || status === 400 || status === 403) throw new TrackUnavailableError();
    if (status !== 200 || !url) throw new ProviderDownError('audius', `status ${status}`);
    const key = musicConfig.audiusKey();
    if (key && url.includes(key)) throw new ProviderDownError('audius', 'unsafe link'); // never hand a key to a client
    return { url, expiresAt: null };
  },
};
