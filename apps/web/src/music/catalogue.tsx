/**
 * The large catalogue on the Music page (phase 2 of the Music update): category rows, the endless
 * category page, search, and the song row every list uses (cover · name · artist · Play · ♡ · ⋯).
 * Songs come in the new shape (by `ref`); playing one asks the API for playable rows from that song on.
 */
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, ApiError, type Schemas } from '../api/client';
import { Button, Spinner, cx } from '../components/ui';
import { fmt, usePlayer } from './player';

export type Item = Schemas['MusicCatalogueTrack'];
export type Category = Schemas['MusicCategoryId'];
export type RowId = Category | 'trending';
export const CATEGORIES: Category[] = ['calm', 'sleep', 'focus', 'happy', 'meditation', 'stress', 'bangla'];
export const ROWS: RowId[] = [...CATEGORIES, 'trending'];
/** Rows loaded straight away; the rest load as they come near the screen. */
const EAGER = 3;
const ROW_SIZE = 10;
const PAGE = 20;

type Page = Schemas['MusicTrackPage'] & { support?: boolean };

const fetchRow = (id: RowId, cursor: string | undefined, limit: number, signal?: AbortSignal): Promise<Page> =>
  id === 'trending'
    ? call(api.GET('/music/trending', { params: { query: { cursor, limit } }, signal }))
    : call(api.GET('/music/categories/{id}/tracks', { params: { path: { id }, query: { cursor, limit } }, signal }));

/** 429: wait a moment and try again on its own; other errors get a Retry button. */
const retry = (n: number, e: unknown) => e instanceof ApiError && e.status === 429 && n < 3;
const retryDelay = (n: number) => 1500 * (n + 1);

/** A calm, short message for any list error (never raw error text). */
export function useListError() {
  const { t } = useTranslation();
  return (e: unknown) => {
    if (typeof navigator !== 'undefined' && !navigator.onLine) return t('music.home.offline');
    if (e instanceof ApiError && e.status === 429) return t('music.home.busy');
    if (e instanceof ApiError && e.status === 503) return t('music.home.allDown');
    return t('music.home.rowError');
  };
}

/** Bundled songs only, because every provider is down. */
const onlyBundled = (items: Item[]) => items.length > 0 && items.every((x) => x.ref.startsWith('local:'));

// ───────────── Playing and saving ─────────────

/** Play [items] from [start] on (the queue is that song and the ones after it, at most 50). */
export function usePlayItems() {
  const p = usePlayer();
  const { t } = useTranslation();
  const [busy, setBusy] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const play = async (items: Item[], start: Item) => {
    const from = Math.max(0, items.findIndex((x) => x.ref === start.ref));
    const refs = items.slice(from, from + 50).map((x) => x.ref);
    setBusy(start.ref);
    setError(null);
    try {
      const { tracks } = await call(api.POST('/music/tracks/resolve', { body: { refs } }));
      // The rest of the list joins the queue as it nears its end, 50 at a time.
      let next = from + refs.length;
      const more = async () => {
        const chunk = items.slice(next, next + 50).map((x) => x.ref);
        next += chunk.length;
        return chunk.length ? (await call(api.POST('/music/tracks/resolve', { body: { refs: chunk } }))).tracks : [];
      };
      if (!tracks.length) setError(t('music.home.unavailable'));
      else p.play(tracks, { more });
    } catch (e) {
      setError(e instanceof ApiError && e.status === 429 ? t('music.home.busy') : t('music.home.unavailable'));
    } finally {
      setBusy(null);
    }
  };
  return { play, busy, error, clearError: () => setError(null) };
}

/** ♡ / ♥ on a song in the new shape, shown at once and rolled back if saving fails. */
function useLibrary(item: Item) {
  const qc = useQueryClient();
  const [inLib, setInLib] = useState(item.inLibrary);
  useEffect(() => setInLib(item.inLibrary), [item.inLibrary]);
  const m = useMutation({
    mutationFn: (add: boolean) => (add
      ? call(api.PUT('/music/library/{ref}', { params: { path: { ref: item.ref } } }))
      : call(api.DELETE('/music/library/{ref}', { params: { path: { ref: item.ref } } }))),
    onMutate: (add) => setInLib(add),
    onError: (_e, add) => setInLib(!add),
    onSettled: () => Promise.all([
      qc.invalidateQueries({ queryKey: ['music', 'favourites'] }),
      qc.invalidateQueries({ queryKey: ['music', 'library'] }),
    ]),
  });
  return { inLib, toggle: () => m.mutate(!inLib), error: m.error };
}

// ───────────── Pieces ─────────────

/** The cover, or a soft gradient in the app's colours when there is none or it fails to load. */
export function Cover({ item, className }: { item: Pick<Item, 'artworkUrl' | 'ref'>; className?: string }) {
  const [broken, setBroken] = useState(false);
  if (item.artworkUrl && !broken) {
    return <img src={item.artworkUrl} alt="" loading="lazy" onError={() => setBroken(true)} className={cx('shrink-0 rounded-2xl bg-sand-100 object-cover dark:bg-ink-800', className)} />;
  }
  const hue = [...item.ref].reduce((n, c) => n + c.charCodeAt(0), 0) % 3;
  const tone = ['from-sage-200 to-sky-100 dark:from-sage-800 dark:to-ink-800', 'from-sand-200 to-rose-100 dark:from-ink-800 dark:to-rose-700/40', 'from-sky-100 to-sage-100 dark:from-ink-800 dark:to-sage-900'][hue];
  return <span aria-hidden className={cx('grid shrink-0 place-items-center rounded-2xl bg-gradient-to-br text-xl', tone, className)}>🎵</span>;
}

const iconBtn = 'grid h-12 w-12 shrink-0 place-items-center rounded-full text-lg transition-colors duration-200 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 disabled:opacity-50 dark:hover:bg-ink-950';

/** A search or category result: cover · name · artist · Play · ♡ · ⋯ More options. */
export function ItemRow({ item, onPlay, busy, addToPlaylist }: { item: Item; onPlay(): void; busy?: boolean; addToPlaylist?(item: Item): void }) {
  const { t } = useTranslation();
  const lib = useLibrary(item);
  const [more, setMore] = useState(false);
  const [copied, setCopied] = useState(false);
  const copy = async () => {
    try {
      await navigator.clipboard.writeText(item.providerUrl);
      setCopied(true);
    } catch { /* no clipboard: the link is still shown below */ }
  };
  return (
    <li className="rounded-2xl bg-white ring-1 ring-sand-200 [content-visibility:auto] [contain-intrinsic-size:auto_4.5rem] dark:bg-ink-900 dark:ring-ink-700">
      <div className="flex items-center gap-1 p-1.5 sm:gap-2 sm:p-2">
        <Cover item={item} className="h-14 w-14" />
        <div className="min-w-0 flex-1 px-2">
          <p className="line-clamp-2 break-words font-medium leading-snug">{item.title}</p>
          <p className="truncate text-sm text-ink-500 dark:text-sand-200">{item.artist}{item.durationSec ? ` · ${fmt(item.durationSec)}` : ''}</p>
        </div>
        <button onClick={onPlay} disabled={busy} aria-label={t('music.track.play', { title: item.title })} className={cx(iconBtn, 'bg-sage-600 text-white hover:bg-sage-700 dark:hover:bg-sage-700')}>
          {busy ? <span aria-hidden className="h-5 w-5 animate-spin rounded-full border-2 border-white/40 border-t-white motion-reduce:animate-none" /> : <span aria-hidden>▶</span>}
        </button>
        <button onClick={lib.toggle} aria-pressed={lib.inLib}
          aria-label={lib.inLib ? t('music.home.inLibrary', { title: item.title }) : t('music.home.addLibrary', { title: item.title })}
          className={cx(iconBtn, lib.inLib ? 'text-rose-600' : 'text-ink-500')}>{lib.inLib ? '♥' : '♡'}</button>
        <button onClick={() => setMore((m) => !m)} aria-expanded={more} aria-label={t('music.track.more', { title: item.title })} className={iconBtn}>⋯</button>
      </div>
      {more && (
        <div className="space-y-2 border-t border-sand-200 p-3 text-sm dark:border-ink-700">
          <div className="flex flex-wrap gap-2">
            {addToPlaylist && <button onClick={() => addToPlaylist(item)} className="min-h-11 rounded-full px-4 ring-1 ring-sand-300 dark:ring-ink-700">＋ {t('music.addToPlaylist')}</button>}
            <a href={item.providerUrl} target="_blank" rel="noreferrer" className="inline-flex min-h-11 items-center rounded-full px-4 ring-1 ring-sand-300 dark:ring-ink-700">{t('music.home.viewOn', { provider: item.providerName })}</a>
            <button onClick={copy} className="min-h-11 rounded-full px-4 ring-1 ring-sand-300 dark:ring-ink-700">{copied ? t('music.home.copied') : t('music.home.share')}</button>
          </div>
          <p className="text-ink-500 dark:text-sand-200">
            {t('music.home.credits', { artist: item.artist, provider: item.providerName })}
            {item.licence && <> · {item.licence.url ? <a href={item.licence.url} target="_blank" rel="noreferrer" className="underline">{item.licence.label}</a> : item.licence.label}</>}
          </p>
        </div>
      )}
      {lib.error != null && <p role="alert" className="px-3 pb-2 text-sm text-rose-700 dark:text-rose-100">{t('music.home.unavailable')}</p>}
    </li>
  );
}

/** A card in a home row: large rounded cover, name and artist; tapping it plays. */
function ItemCard({ item, onPlay, busy }: { item: Item; onPlay(): void; busy?: boolean }) {
  const { t } = useTranslation();
  return (
    <li className="w-36 shrink-0 snap-start sm:w-40">
      {/* The spoken name is "Play", then the visible text (WCAG 2.5.3, label in name). */}
      <button onClick={onPlay} disabled={busy}
        className="group block w-full rounded-2xl text-left focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
        <span className="sr-only">{t('music.player.play')} </span>
        <span className="relative block">
          <Cover item={item} className="aspect-square h-auto w-full" />
          <span aria-hidden className={cx('absolute bottom-2 right-2 grid h-10 w-10 place-items-center rounded-full bg-white/90 text-sage-700 shadow transition-opacity duration-200 dark:bg-ink-900/90 dark:text-sage-100',
            busy ? 'opacity-100' : 'opacity-0 group-hover:opacity-100 group-focus-visible:opacity-100')}>
            {busy ? <span className="h-4 w-4 animate-spin rounded-full border-2 border-sage-200 border-t-sage-700 motion-reduce:animate-none" /> : '▶'}
          </span>
        </span>
        <span className="mt-2 block truncate text-sm font-medium">{item.title}</span>
        <span className="block truncate text-xs text-ink-500 dark:text-sand-200">{item.artist}</span>
      </button>
    </li>
  );
}

function CardSkeleton() {
  return (
    <li aria-hidden className="w-36 shrink-0 sm:w-40">
      <span className="block aspect-square w-full animate-pulse rounded-2xl bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" />
      <span className="mt-2 block h-3 w-3/4 animate-pulse rounded bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" />
      <span className="mt-1.5 block h-3 w-1/2 animate-pulse rounded bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" />
    </li>
  );
}

export function RowSkeleton({ n = 6 }: { n?: number }) {
  return (
    <ul aria-hidden className="space-y-2">
      {Array.from({ length: n }, (_, i) => (
        <li key={i} className="flex items-center gap-3 rounded-2xl bg-white p-2 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
          <span className="h-14 w-14 animate-pulse rounded-2xl bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" />
          <span className="flex-1 space-y-2"><span className="block h-3 w-1/2 animate-pulse rounded bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" /><span className="block h-3 w-1/3 animate-pulse rounded bg-sand-100 motion-reduce:animate-none dark:bg-ink-800" /></span>
        </li>
      ))}
    </ul>
  );
}

/** True once [ref] is near the screen (stays true). */
function useNear<T extends Element>(start: boolean) {
  const ref = useRef<T | null>(null);
  const [near, setNear] = useState(start);
  useEffect(() => {
    if (near || !ref.current || typeof IntersectionObserver === 'undefined') {
      if (!near && typeof IntersectionObserver === 'undefined') setNear(true);
      return;
    }
    const o = new IntersectionObserver((es) => es.some((e) => e.isIntersecting) && setNear(true), { rootMargin: '400px 0px' });
    o.observe(ref.current);
    return () => o.disconnect();
  }, [near]);
  return { ref, near };
}

export function Notice({ children }: { children: ReactNode }) {
  return <p role="status" className="rounded-2xl bg-sand-50 px-4 py-3 text-sm text-ink-700 ring-1 ring-sand-200 dark:bg-ink-900 dark:text-sand-200 dark:ring-ink-700">{children}</p>;
}

/** Category chips (home, empty search, before typing). */
export function CategoryChips({ onPick, label }: { onPick(c: Category): void; label?: string }) {
  const { t } = useTranslation();
  return (
    <nav aria-label={label ?? t('music.home.browse')}>
      <ul className="flex flex-wrap gap-2">
        {CATEGORIES.map((c) => (
          <li key={c}>
            <button onClick={() => onPick(c)} className="min-h-11 rounded-full bg-white px-4 text-sm font-medium ring-1 ring-sand-200 transition-colors duration-200 hover:bg-sage-50 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700 dark:hover:bg-ink-950">
              {t(`music.home.chip.${c}`)}
            </button>
          </li>
        ))}
      </ul>
    </nav>
  );
}

// ───────────── Home rows ─────────────

/** One home row: ~10 songs and "See all". Loads, fails and retries on its own. */
export function Row({ id, index, onSeeAll, onBundled }: { id: RowId; index: number; onSeeAll(id: RowId): void; onBundled?(id: RowId, bundled: boolean): void }) {
  const { t } = useTranslation();
  const message = useListError();
  const { ref, near } = useNear<HTMLElement>(index < EAGER);
  const q = useQuery({
    queryKey: ['music', 'row', id],
    queryFn: ({ signal }) => fetchRow(id, undefined, ROW_SIZE, signal),
    enabled: near,
    staleTime: 10 * 60_000,
    retry,
    retryDelay,
  });
  const player = usePlayItems();
  const items = q.data?.items ?? [];
  const bundled = !!q.data && onlyBundled(items);
  // The page shows one "taking a short break" note for all rows, not one per row.
  useEffect(() => onBundled?.(id, bundled), [id, bundled, onBundled]);
  const name = t(`music.home.row.${id}`);
  const headingId = `row-${id}`;
  return (
    <section ref={ref} aria-labelledby={headingId} className="space-y-3">
      <div className="flex items-end justify-between gap-3">
        <h2 id={headingId} className="text-lg font-semibold">{name}</h2>
        {id !== 'trending' || items.length ? (
          <button onClick={() => onSeeAll(id)} aria-label={t('music.home.seeAllOf', { name })} className="min-h-11 rounded-xl px-2 text-sm font-medium text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:text-sage-200 dark:hover:bg-ink-900">
            {t('music.home.seeAll')}
          </button>
        ) : null}
      </div>
      {q.isError ? (
        <div className="flex flex-wrap items-center gap-3 rounded-2xl bg-sand-50 px-4 py-3 text-sm ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
          <span>{message(q.error)}</span>
          <Button variant="secondary" className="!min-h-11" onClick={() => void q.refetch()}>{t('music.home.retry')}</Button>
        </div>
      ) : (
        <ul className="-mx-1 flex snap-x gap-3 overflow-x-auto px-1 pb-2" aria-label={name} aria-busy={!q.data}>
          {!q.data ? Array.from({ length: 6 }, (_, i) => <CardSkeleton key={i} />) : items.map((it) => (
            <ItemCard key={it.ref} item={it} busy={player.busy === it.ref} onPlay={() => void player.play(items, it)} />
          ))}
        </ul>
      )}
      {player.error && <Notice>{player.error}</Notice>}
    </section>
  );
}

// ───────────── Endless lists (category page, search) ─────────────

export function useEndless<T extends HTMLElement>(more: () => void, active: boolean) {
  const ref = useRef<T | null>(null);
  useEffect(() => {
    if (!active || !ref.current || typeof IntersectionObserver === 'undefined') return;
    const o = new IntersectionObserver((es) => es.some((e) => e.isIntersecting) && more(), { rootMargin: '600px 0px' });
    o.observe(ref.current);
    return () => o.disconnect();
  }, [more, active]);
  return ref;
}

function EndlessList({ pages, label, fetchNext, hasNext, fetchingNext, error, onRetry, addToPlaylist }: {
  pages: Page[]; label: string; fetchNext(): void; hasNext: boolean; fetchingNext: boolean; error: unknown; onRetry(): void; addToPlaylist?(item: Item): void;
}) {
  const { t } = useTranslation();
  const message = useListError();
  const player = usePlayItems();
  // A song shows once, even if two pages both carry it.
  const seen = new Set<string>();
  const items = pages.flatMap((p) => p.items).filter((x) => !seen.has(x.ref) && !!seen.add(x.ref));
  const sentinel = useEndless<HTMLDivElement>(fetchNext, hasNext && !fetchingNext && !error);
  return (
    <div className="space-y-3">
      {onlyBundled(items) && <Notice>{t('music.home.allDown')}</Notice>}
      {player.error && <Notice>{player.error}</Notice>}
      <ul className="space-y-2" aria-label={label}>
        {items.map((it) => <ItemRow key={it.ref} item={it} busy={player.busy === it.ref} onPlay={() => void player.play(items, it)} addToPlaylist={addToPlaylist} />)}
      </ul>
      <div ref={sentinel} />
      {fetchingNext && <div className="flex justify-center py-3" aria-label={t('music.home.loadingMore')}><Spinner /></div>}
      {error != null && items.length > 0 && (
        <div className="flex flex-wrap items-center gap-3 text-sm">
          <span>{message(error)}</span>
          <Button variant="secondary" className="!min-h-11" onClick={onRetry}>{t('music.home.retry')}</Button>
        </div>
      )}
    </div>
  );
}

/** "See all": a category (or Trending) that keeps going as the person scrolls. */
export function CategoryPage({ id, onBack, addToPlaylist }: { id: RowId; onBack(): void; addToPlaylist?(item: Item): void }) {
  const { t } = useTranslation();
  const message = useListError();
  const q = useInfiniteQuery({
    queryKey: ['music', 'list', id],
    queryFn: ({ pageParam, signal }) => fetchRow(id, pageParam, PAGE, signal),
    initialPageParam: undefined as string | undefined,
    getNextPageParam: (last) => last.nextCursor ?? undefined,
    staleTime: 10 * 60_000,
    retry,
    retryDelay,
  });
  const name = t(`music.home.row.${id}`);
  return (
    <div className="space-y-4">
      <button onClick={onBack} className="min-h-11 rounded-xl px-2 text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-900">← {t('music.home.back')}</button>
      <h2 className="text-2xl font-semibold">{name}</h2>
      {q.isPending ? <RowSkeleton /> : q.isError && !q.data ? (
        <div className="flex flex-wrap items-center gap-3"><span>{message(q.error)}</span><Button variant="secondary" onClick={() => void q.refetch()}>{t('music.home.retry')}</Button></div>
      ) : (
        <EndlessList pages={q.data.pages} label={name} fetchNext={() => void q.fetchNextPage()} hasNext={q.hasNextPage} fetchingNext={q.isFetchingNextPage}
          error={q.isFetchNextPageError ? q.error : null} onRetry={() => void q.fetchNextPage()} addToPlaylist={addToPlaylist} />
      )}
    </div>
  );
}

// ───────────── Search ─────────────

export type Filter = 'all' | 'calm' | 'sleep' | 'focus' | 'happy' | 'instrumental';
export const FILTERS: Filter[] = ['all', 'calm', 'sleep', 'focus', 'happy', 'instrumental'];

const RECENT_KEY = 'mindpulse.music.recentSearches';
export function readRecent(): string[] {
  try {
    const v = JSON.parse(localStorage.getItem(RECENT_KEY) ?? '[]');
    return Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string').slice(0, 8) : [];
  } catch {
    return [];
  }
}
/** Recent searches stay on this device only. */
export function rememberSearch(q: string) {
  const v = [q, ...readRecent().filter((x) => x.toLowerCase() !== q.toLowerCase())].slice(0, 8);
  try { localStorage.setItem(RECENT_KEY, JSON.stringify(v)); } catch { /* private mode */ }
}
export function clearRecent() {
  try { localStorage.removeItem(RECENT_KEY); } catch { /* private mode */ }
}

/** Waits [ms] after the last change. */
export function useDebounced<T>(value: T, ms: number) {
  const [v, setV] = useState(value);
  useEffect(() => {
    const id = window.setTimeout(() => setV(value), ms);
    return () => window.clearTimeout(id);
  }, [value, ms]);
  return v;
}

/**
 * Results for [term] (already debounced). [settled] = Enter pressed or typing paused: Jamendo joins and the
 * server runs its crisis check. A changed term or filter is a new query, so an old answer never replaces a newer one.
 */
export function SearchResults({ term, settled, filter, onFilter, onPick, addToPlaylist, supportLink }: {
  term: string; settled: boolean; filter: Filter; onFilter(f: Filter): void; onPick(c: Category): void; addToPlaylist?(item: Item): void; supportLink: ReactNode;
}) {
  const { t } = useTranslation();
  const message = useListError();
  const q = useInfiniteQuery({
    queryKey: ['music', 'search', term, filter, settled],
    queryFn: ({ pageParam, signal }) => call(api.GET('/music/search', {
      params: { query: {
        q: term, cursor: pageParam ?? '', limit: PAGE, settled: settled ? 'true' : 'false',
        ...(filter === 'instrumental' ? { instrumental: 'true' as const } : filter !== 'all' ? { category: filter } : {}),
      } },
      signal,
    })) as Promise<Page>,
    initialPageParam: undefined as string | undefined,
    getNextPageParam: (last) => last.nextCursor ?? undefined,
    staleTime: 5 * 60_000,
    // Same words, now settled: keep the rows until the fuller answer arrives, so an open menu isn't closed.
    placeholderData: (prev, prevQuery) => (prevQuery?.queryKey[2] === term && prevQuery.queryKey[3] === filter ? prev : undefined),
    retry,
    retryDelay,
  });
  // A settled search with results goes into this device's recent searches.
  useEffect(() => {
    if (settled && !q.isPlaceholderData && q.data?.pages[0]?.items.length) rememberSearch(term);
  }, [settled, term, q.data, q.isPlaceholderData]);
  const support = !!q.data?.pages[0]?.support;
  const count = q.data?.pages.reduce((n, p) => n + p.items.length, 0) ?? 0;
  return (
    <div className="space-y-4">
      <div role="group" aria-label={t('music.home.filters')} className="flex flex-wrap gap-2">
        {FILTERS.map((f) => (
          <button key={f} onClick={() => onFilter(f)} aria-pressed={filter === f}
            className={cx('min-h-11 rounded-full px-4 text-sm ring-1 transition-colors duration-200 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
              filter === f ? 'bg-sage-600 text-white ring-sage-600' : 'bg-white ring-sand-200 hover:bg-sage-50 dark:bg-ink-900 dark:ring-ink-700')}>
            {t(`music.home.filter.${f}`)}
          </button>
        ))}
      </div>
      {support && supportLink}
      <p className="sr-only" role="status">{q.isSuccess ? t('music.home.resultsCount', { count }) : ''}</p>
      {q.isPending ? <RowSkeleton /> : q.isError && !q.data ? (
        <div className="flex flex-wrap items-center gap-3"><span>{message(q.error)}</span><Button variant="secondary" onClick={() => void q.refetch()}>{t('music.home.retry')}</Button></div>
      ) : count === 0 ? (support ? null : (
        <div className="space-y-3">
          <p>{t('music.home.noResults', { q: term })}</p>
          <CategoryChips onPick={onPick} />
        </div>
      )) : (
        <EndlessList pages={q.data.pages} label={t('music.home.results', { q: term })} fetchNext={() => void q.fetchNextPage()} hasNext={q.hasNextPage}
          fetchingNext={q.isFetchingNextPage} error={q.isFetchNextPageError ? q.error : null} onRetry={() => void q.fetchNextPage()} addToPlaylist={addToPlaylist} />
      )}
    </div>
  );
}
