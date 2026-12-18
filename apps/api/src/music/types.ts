/**
 * The one shape every song has when it reaches a client, whatever its source, and the provider contract.
 * See docs/music.md and docs/music-licences.md.
 */

export type ProviderId = 'audius' | 'jamendo' | 'local';
export const CATEGORY_IDS = ['calm', 'sleep', 'focus', 'happy', 'meditation', 'stress', 'bangla'] as const;
export type CategoryId = (typeof CATEGORY_IDS)[number];

/** A song as clients see it. `ref` ("audius:D7KyD") is its id in URLs, the API and saved data. */
export interface Track {
  ref: string;
  title: string;
  artist: string;
  artworkUrl: string | null;
  artworkUrlLarge: string | null;
  durationSec: number;
  genre: string | null;
  mood: string | null;
  providerName: string;
  providerUrl: string;
  licence: { label: string; url: string | null } | null;
  inLibrary: boolean;
}

/** A song as the server sees it: the client shape plus what ranking and filtering need. Never sent as is. */
export interface ProviderTrack extends Omit<Track, 'inLibrary'> {
  provider: ProviderId;
  /** The provider's id (the part of `ref` after the colon). */
  id: string;
  /** Same artist → same key (artist limit per page). */
  artistKey: string;
  /** Plays / popularity, comparable only within one provider. */
  popularity: number;
  /** null = the provider doesn't say. */
  instrumental: boolean | null;
  explicit: boolean;
  /** A heavy title (sadness, death, pain…): kept out of the lists MindPulse picks, found by search. */
  heavy: boolean;
  /**
   * Jamendo's direct audio link, kept in memory only for the old app contract (never stored, never cached
   * beyond the short page cache). Audius audio always goes through resolvePlayback.
   */
  audioUrl?: string | null;
}

export interface SearchQuery {
  /** Free text (may be empty when filters alone describe the request). */
  text: string;
  genres?: string[];
  moods?: string[];
  sort?: 'relevant' | 'popular' | 'recent';
  /** Jamendo tags (OR-ed). */
  tags?: string[];
  instrumental?: boolean;
}

export interface ProviderPage {
  items: ProviderTrack[];
  /** The provider returned fewer than asked: nothing more at this query. */
  done: boolean;
}

export interface Page {
  offset: number;
  limit: number;
}

export interface MusicProvider {
  id: ProviderId;
  enabled(): boolean;
  search(q: SearchQuery, page: Page): Promise<ProviderPage>;
  trending(page: Page, genre?: string): Promise<ProviderPage>;
  /**
   * Bulk lookup. `'unavailable'` means the provider answered and the song is gone (deleted, gated, no longer
   * streamable). A timeout or 5xx throws, so an outage never marks anyone's songs unavailable.
   */
  getTracks(ids: string[]): Promise<Map<string, ProviderTrack | 'unavailable'>>;
  /** A playable link, without any secret in it. */
  resolvePlayback(id: string): Promise<{ url: string; expiresAt: string | null }>;
}

/** Provider is down, slow or paused (circuit open). */
export class ProviderDownError extends Error {
  constructor(public provider: ProviderId, reason: string) {
    super(`${provider} unavailable: ${reason}`);
  }
}
/** Provider answered 429, or our own budget for it is spent. */
export class ProviderLimitedError extends ProviderDownError {}
/** The provider answered that this song is gone. */
export class TrackUnavailableError extends Error {
  constructor() {
    super('track unavailable');
  }
}

export const parseRef = (ref: string): { provider: ProviderId; id: string } | null => {
  const m = /^(audius|jamendo|local):([A-Za-z0-9_.-]{1,64})$/.exec(ref);
  return m ? { provider: m[1] as ProviderId, id: m[2] } : null;
};

/** Strip the server-only fields. */
export function toClient(t: ProviderTrack, inLibrary: boolean): Track {
  return {
    ref: t.ref, title: t.title, artist: t.artist, artworkUrl: t.artworkUrl, artworkUrlLarge: t.artworkUrlLarge, durationSec: t.durationSec,
    genre: t.genre, mood: t.mood, providerName: t.providerName, providerUrl: t.providerUrl, licence: t.licence, inLibrary,
  };
}
