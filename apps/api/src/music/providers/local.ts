/**
 * MindPulse's own bundled calm tracks (CC0, composed for MindPulse, shipped with both apps). The only music
 * that may be stored by us and played offline. Also the fallback when both providers are down.
 */
import { BUNDLED, type CatalogueTrack } from '../../lib/music';
import { TrackUnavailableError, type CategoryId, type MusicProvider, type Page, type ProviderTrack, type SearchQuery } from '../types';

const CC0 = { label: 'CC0 1.0 (public domain)', url: 'https://creativecommons.org/publicdomain/zero/1.0/' };

/** Which bundled tracks suit which category. */
export const LOCAL_CATEGORIES: Record<CategoryId, string[]> = {
  calm: ['soft-morning', 'slow-breath', 'still-water', 'desk-lamp'],
  sleep: ['still-water', 'slow-breath', 'soft-morning'],
  focus: ['desk-lamp', 'soft-morning', 'open-window'],
  happy: ['sunny-steps', 'open-window', 'small-light'],
  meditation: ['slow-breath', 'still-water'],
  stress: ['slow-breath', 'soft-morning', 'still-water', 'desk-lamp'],
  // None of our own tracks is Bangla: with both sources down the row says so rather than pretending.
  bangla: [],
};

export function toTrack(b: CatalogueTrack): ProviderTrack {
  return {
    provider: 'local',
    id: b.externalId,
    ref: `local:${b.externalId}`,
    title: b.title,
    artist: b.artist,
    artworkUrl: null,
    artworkUrlLarge: null,
    durationSec: b.durationSec ?? 0,
    genre: 'Ambient',
    mood: null,
    providerName: 'MindPulse',
    providerUrl: CC0.url,
    licence: CC0,
    artistKey: 'local:mindpulse',
    popularity: 0,
    instrumental: true,
    explicit: false,
    heavy: false,
  };
}

const all = () => BUNDLED.map(toTrack);
const slice = (xs: ProviderTrack[], page: Page) => ({ items: xs.slice(page.offset, page.offset + page.limit), done: page.offset + page.limit >= xs.length });

export function localCategory(id: CategoryId): ProviderTrack[] {
  const byId = new Map(all().map((t) => [t.id, t]));
  return LOCAL_CATEGORIES[id].map((x) => byId.get(x)!).filter(Boolean);
}

export const local: MusicProvider = {
  id: 'local',
  enabled: () => true,
  async search(q: SearchQuery, page: Page) {
    const words = q.text.toLowerCase().split(/\s+/).filter(Boolean);
    const hits = BUNDLED.filter((b) => {
      const hay = `${b.title} ${b.artist} ${b.moodTags.join(' ')} calm relax sleep ambient`.toLowerCase();
      return words.length > 0 && words.some((w) => hay.includes(w));
    }).map(toTrack);
    return slice(hits, page);
  },
  async trending(page: Page) {
    return slice(all(), page);
  },
  async getTracks(ids: string[]) {
    const byId = new Map(all().map((t) => [t.id, t]));
    return new Map(ids.map((id) => [id, byId.get(id) ?? ('unavailable' as const)]));
  },
  async resolvePlayback(id: string) {
    if (!BUNDLED.some((b) => b.externalId === id)) throw new TrackUnavailableError();
    // Served by the web app; the phone plays its own copy (assets/music/<id>.mp3).
    return { url: `/music/${id}.mp3`, expiresAt: null };
  },
};
