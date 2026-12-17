/**
 * Music settings, read at call time (tests and admins can change them without a restart).
 * The API starts and Music works with every value empty: Audius needs no key, and without Jamendo the
 * search uses Audius alone.
 */
const num = (v: string | undefined, d: number) => {
  const n = Number(v);
  return v != null && v !== '' && Number.isFinite(n) && n >= 0 ? n : d;
};

export const musicConfig = {
  audiusEnabled: () => process.env.AUDIUS_ENABLED !== 'false',
  /** Optional: a free key from audius.co/settings raises Audius's rate limit. It is public by design. */
  audiusKey: () => process.env.AUDIUS_API_KEY ?? '',
  jamendoEnabled: () => !!process.env.JAMENDO_CLIENT_ID && process.env.JAMENDO_ENABLED !== 'false',
  /** Shared cache lifetimes, seconds; 0 turns the shared cache off (open question with Audius, §3.4). */
  searchCacheSeconds: () => num(process.env.MUSIC_SEARCH_CACHE_SECONDS, 300),
  browseCacheSeconds: () => num(process.env.MUSIC_BROWSE_CACHE_SECONDS, 900),
  /** Keep a title/artist label with saved songs (open question with Audius, §3.4). */
  storeLabels: () => process.env.MUSIC_STORE_TRACK_LABELS !== 'false',
  jamendoMonthlyLimit: () => num(process.env.JAMENDO_MONTHLY_LIMIT, 35_000),
  /** Not confirmed from Audius's own pages (their plan page needs a browser); see docs/music-licences.md. */
  audiusMonthlyLimit: () => num(process.env.AUDIUS_MONTHLY_LIMIT, 500_000),
};

export const PROVIDER_TIMEOUT_MS = 5_000;
export const MAX_PAGE = 50;
export const DEFAULT_PAGE = 20;
