/**
 * Jamendo (https://developer.jamendo.com/v3.0): the second catalogue. Free for NON-COMMERCIAL use only, about
 * 35,000 requests a month for every user together (see budget.ts). Credit the artist and Jamendo and link every
 * song to its Jamendo page. No offline access. See docs/music-licences.md.
 */
import { decodeEntities, harmfulTitle, heavyTitle, licenceName } from '../../lib/jamendo';
import { musicConfig } from '../config';
import { providerGet } from '../http';
import { ProviderDownError, TrackUnavailableError, type MusicProvider, type Page, type ProviderPage, type ProviderTrack, type SearchQuery } from '../types';

const BASE = 'https://api.jamendo.com/v3.0/tracks/';

interface JamendoTrack {
  id: string;
  name: string;
  artist_id?: string;
  artist_name: string;
  duration: number;
  image?: string;
  album_image?: string;
  audio?: string;
  shareurl?: string;
  license_ccurl?: string;
  musicinfo?: { vocalinstrumental?: string; tags?: { genres?: string[] } };
}

const httpUrl = (u: string | undefined | null) => (u && /^https?:\/\/[^\s]+$/i.test(u) ? u.slice(0, 1000) : null);
/** Jamendo artwork URLs carry a size parameter. */
const sized = (u: string | null, size: number) => (u ? u.replace(/([?&](?:width|size)=)\d+/, `$1${size}`) : null);

export function toTrack(t: JamendoTrack): ProviderTrack {
  const art = httpUrl(t.image) ?? httpUrl(t.album_image);
  const licence = licenceName(t.license_ccurl);
  return {
    provider: 'jamendo',
    id: String(t.id),
    ref: `jamendo:${t.id}`,
    title: decodeEntities(t.name).slice(0, 200),
    artist: decodeEntities(t.artist_name).slice(0, 200),
    artworkUrl: sized(art, 200),
    artworkUrlLarge: sized(art, 600),
    durationSec: Number.isFinite(t.duration) ? Math.round(t.duration) : 0,
    genre: t.musicinfo?.tags?.genres?.[0] ?? null,
    mood: null,
    providerName: 'Jamendo',
    providerUrl: httpUrl(t.shareurl) ?? `https://www.jamendo.com/track/${t.id}`,
    licence: licence ? { label: licence, url: httpUrl(t.license_ccurl) } : null,
    artistKey: `jamendo:${t.artist_id ?? t.artist_name}`,
    popularity: 0,
    instrumental: t.musicinfo?.vocalinstrumental ? t.musicinfo.vocalinstrumental === 'instrumental' : null,
    explicit: false,
    heavy: heavyTitle(t.name),
    audioUrl: httpUrl(t.audio),
  };
}

const ok = (t: JamendoTrack) => !!t?.id && !!t.name && !!httpUrl(t.audio) && !harmfulTitle(t.name);

async function query(params: Record<string, string>): Promise<JamendoTrack[]> {
  const id = process.env.JAMENDO_CLIENT_ID;
  if (!id) throw new ProviderDownError('jamendo', 'no client id');
  const qs = new URLSearchParams({ client_id: id, format: 'json', audioformat: 'mp32', include: 'musicinfo', imagesize: '200', ...params });
  const { status, body } = await providerGet('jamendo', `${BASE}?${qs}`);
  const b = body as { headers?: { status?: string }; results?: JamendoTrack[] } | null;
  if (status !== 200 || (b?.headers?.status && b.headers.status !== 'success')) throw new ProviderDownError('jamendo', `status ${status}`);
  return b?.results ?? [];
}

async function list(params: Record<string, string>, page: Page): Promise<ProviderPage> {
  const rows = await query({ ...params, limit: String(page.limit), offset: String(page.offset) });
  return { items: rows.filter(ok).map(toTrack), done: rows.length < page.limit };
}

export const jamendo: MusicProvider = {
  id: 'jamendo',
  enabled: musicConfig.jamendoEnabled,

  search(q: SearchQuery, page: Page) {
    const params: Record<string, string> = { order: q.sort === 'popular' ? 'popularity_total' : q.sort === 'recent' ? 'releasedate_desc' : 'relevance' };
    if (q.text.trim()) params.search = q.text.trim();
    if (q.tags?.length) params.fuzzytags = q.tags.join(' ');
    if (q.instrumental) params.vocalinstrumental = 'instrumental';
    if (!params.search && !params.fuzzytags) params.order = 'popularity_month';
    return list(params, page);
  },

  trending(page: Page) {
    return list({ order: 'popularity_week' }, page);
  },

  async getTracks(ids: string[]) {
    const out = new Map<string, ProviderTrack | 'unavailable'>();
    for (let i = 0; i < ids.length; i += 50) {
      const chunk = ids.slice(i, i + 50);
      const rows = await query({ id: chunk.join(' '), limit: String(chunk.length) });
      const found = new Map(rows.map((r) => [String(r.id), r]));
      for (const id of chunk) {
        const t = found.get(id);
        out.set(id, t && ok(t) ? toTrack(t) : 'unavailable');
      }
    }
    return out;
  },

  async resolvePlayback(id: string) {
    const rows = await query({ id, limit: '1' });
    const url = rows[0] && ok(rows[0]) ? httpUrl(rows[0].audio) : null;
    if (!url) throw new TrackUnavailableError();
    const cid = process.env.JAMENDO_CLIENT_ID ?? '';
    if (cid && url.includes(cid)) throw new ProviderDownError('jamendo', 'unsafe link');
    return { url, expiresAt: null };
  },
};
