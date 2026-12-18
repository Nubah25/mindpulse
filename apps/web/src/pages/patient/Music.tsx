import { useCallback, useEffect, useRef, useState, type FormEvent, type LiHTMLAttributes, type ReactNode } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, ApiError, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Input, PageTitle, Segmented, Spinner, cx } from '../../components/ui';
import { AddToPlaylist, PLAYLIST_SUGGESTIONS } from '../../music/AddToPlaylist';
import { Artwork, MOODS, MOOD_EMOJI, fmt, usePlayer, type Mood, type Track } from '../../music/player';
import {
  CategoryChips, CategoryPage, Notice, ROWS, Row, RowSkeleton, SearchResults, clearRecent, readRecent, useDebounced, useEndless,
  type Category, type Filter, type Item, type RowId,
} from '../../music/catalogue';

type Tab = 'for-you' | 'library';
type Lib = 'songs' | 'playlists' | 'recent';
const LIBS: Lib[] = ['songs', 'playlists', 'recent'];
type PlaylistSummary = Schemas['PlaylistSummary'];

const keys = {
  moods: ['music', 'moods'] as const,
  mix: (mood: Mood, instrumental: boolean) => ['music', 'mix', mood, instrumental] as const,
  favourites: ['music', 'favourites'] as const,
  library: ['music', 'library'] as const,
  recent: ['music', 'recent'] as const,
  playlists: ['music', 'playlists'] as const,
  playlist: (id: string) => ['music', 'playlist', id] as const,
};

const ROW_IDS = new Set<string>(ROWS);

/**
 * Changes made on another device while this page is open: a light check every 20 s (and on focus) of which
 * songs are in My Library and what the playlists hold. Only when that changed do the lists reload — never
 * the mix, which would reshuffle under the person.
 */
function useMusicFromOtherDevices() {
  const qc = useQueryClient();
  const seen = useRef<string | null>(null);
  const check = useQuery({
    queryKey: ['music-sync'],
    queryFn: async () => {
      const [lib, lists] = await Promise.all([call(api.GET('/music/library/refs')), call(api.GET('/music/playlists'))]);
      return JSON.stringify([[...lib.refs].sort(), lists.playlists.map((p) => [p.id, p.name, p.trackCount])]);
    },
    refetchInterval: 20_000,
    staleTime: 0,
  });
  useEffect(() => {
    if (!check.data) return;
    if (seen.current !== null && seen.current !== check.data) {
      for (const k of ['favourites', 'library', 'recent', 'row', 'list', 'search', 'playlists', 'playlist']) {
        void qc.invalidateQueries({ queryKey: ['music', k] });
      }
    }
    seen.current = check.data;
  }, [check.data, qc]);
}

/**
 * Music: the search bar (always there), then Home (mood picker, Continue listening, Recommended, categories,
 * rows, Recently Played, My Library) · My Library (Songs · Playlists · Recently Played). "See all" opens an
 * endless category page (?category=). Old links (?tab=favourites / playlists) open the matching library tab.
 */
export function Music() {
  const { t } = useTranslation();
  useMusicFromOtherDevices();
  const [params, setParams] = useSearchParams();
  const rawTab = params.get('tab');
  const tab: Tab = rawTab === 'library' || rawTab === 'favourites' || rawTab === 'playlists' ? 'library' : 'for-you';
  const rawLib = params.get('lib') as Lib | null;
  const lib: Lib = rawTab === 'playlists' || params.get('playlist') ? 'playlists' : rawLib && LIBS.includes(rawLib) ? rawLib : 'songs';
  const category = ROW_IDS.has(params.get('category') ?? '') ? (params.get('category') as RowId) : null;
  const setTab = (v: Tab) => setParams((p) => { p.set('tab', v); p.delete('lib'); p.delete('playlist'); p.delete('category'); return p; }, { replace: true });
  const setLib = (v: Lib) => setParams((p) => { p.set('tab', 'library'); p.set('lib', v); p.delete('playlist'); p.delete('category'); return p; }, { replace: true });
  const findMusic = () => { setTab('for-you'); window.setTimeout(() => document.getElementById('music-search')?.focus(), 0); };
  const openCategory = (id: RowId | null) => setParams((p) => { if (id) { p.set('category', id); p.set('tab', 'for-you'); } else p.delete('category'); return p; });

  // Search: starts after 2 characters, 350 ms after typing stops; "settled" after Enter or a 1 s pause.
  const [text, setText] = useState('');
  const [focused, setFocused] = useState(false);
  const [filter, setFilter] = useState<Filter>('all');
  const [entered, setEntered] = useState<string | null>(null);
  const [recent, setRecent] = useState<string[]>(() => readRecent());
  const term = useDebounced(text.trim(), 350);
  const paused = useDebounced(text.trim(), 1000);
  const searching = term.length >= 2;
  const settled = searching && (entered === term || paused === term);
  const pick = (c: Category) => { setText(''); setEntered(null); openCategory(c); };

  const [adding, setAdding] = useState<Track | null>(null);
  const addToPlaylist = async (it: Item) => {
    const { tracks } = await call(api.POST('/music/tracks/resolve', { body: { refs: [it.ref] } })).catch(() => ({ tracks: [] as Track[] }));
    if (tracks[0]) setAdding(tracks[0]);
  };

  return (
    <div className="mx-auto max-w-3xl space-y-6 pb-24">
      <PageTitle subtitle={t('music.subtitle')}>{t('music.title')}</PageTitle>
      <form role="search" className="relative" onSubmit={(e) => { e.preventDefault(); setEntered(text.trim()); }}>
        <label htmlFor="music-search" className="sr-only">{t('music.home.searchLabel')}</label>
        <span aria-hidden className="pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-ink-500">⌕</span>
        <Input id="music-search" type="search" value={text} maxLength={100} autoComplete="off" enterKeyHint="search"
          onChange={(e) => { setText(e.target.value); setEntered(null); }}
          onFocus={() => { setFocused(true); setRecent(readRecent()); }} onBlur={() => window.setTimeout(() => setFocused(false), 150)}
          placeholder={t('music.home.searchPlaceholder')} className="!pl-10" />
      </form>

      {searching ? (
        <SearchResults term={term} settled={settled} filter={filter} onFilter={setFilter} onPick={pick} addToPlaylist={addToPlaylist}
          supportLink={(
            <Card className="space-y-3 !bg-rose-50 ring-rose-100 dark:!bg-rose-700/20">
              <h2 className="text-lg font-semibold text-rose-800 dark:text-rose-100">{t('music.supportFirst.title')}</h2>
              <p>{t('music.supportFirst.body')}</p>
              <Link to="/app/support" className="inline-flex min-h-12 items-center rounded-2xl bg-rose-600 px-5 font-medium text-white hover:bg-rose-700">{t('music.supportFirst.cta')}</Link>
            </Card>
          )} />
      ) : (
        <>
      {focused && !text.trim() && (
        <section className="space-y-4" aria-label={t('music.home.beforeSearch')}>
          {recent.length > 0 && (
            <div className="space-y-2">
              <div className="flex items-center justify-between">
                <h2 className="font-semibold">{t('music.home.recentSearches')}</h2>
                <button onMouseDown={(e) => e.preventDefault()} onClick={() => { clearRecent(); setRecent([]); }} className="min-h-11 rounded-xl px-2 text-sm text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-900">{t('music.home.clear')}</button>
              </div>
              <ul className="flex flex-wrap gap-2">
                {recent.map((r) => (
                  <li key={r}><button onMouseDown={(e) => e.preventDefault()} onClick={() => { setText(r); setEntered(r); }} className="min-h-11 rounded-full bg-white px-4 text-sm ring-1 ring-sand-200 hover:bg-sage-50 dark:bg-ink-900 dark:ring-ink-700">{r}</button></li>
                ))}
              </ul>
            </div>
          )}
          <div onMouseDown={(e) => e.preventDefault()}><CategoryChips onPick={pick} /></div>
        </section>
      )}
      {category ? (
        <CategoryPage id={category} onBack={() => openCategory(null)} addToPlaylist={addToPlaylist} />
      ) : (
        <>
          <Segmented<Tab>
            label={t('music.title')}
            value={tab}
            onChange={setTab}
            options={[
              { value: 'for-you', label: t('music.tabs.home') },
              { value: 'library', label: t('music.tabs.library') },
            ]}
          />
          <div role="tabpanel">
            {tab === 'for-you' && <Home onCategory={openCategory} onLib={setLib} />}
            {tab === 'library' && (
              <div className="space-y-5">
                <Segmented<Lib>
                  label={t('music.tabs.library')}
                  value={lib}
                  onChange={setLib}
                  options={LIBS.map((v) => ({ value: v, label: t(`music.library.${v}`) }))}
                />
                {lib === 'songs' && <Songs onFindMusic={findMusic} />}
                {lib === 'playlists' && <Playlists />}
                {lib === 'recent' && <Recent />}
              </div>
            )}
          </div>
        </>
      )}
        </>
      )}

      {adding && (
        <div role="dialog" aria-modal="true" aria-label={t('music.addToPlaylist')} className="fixed inset-0 z-50 grid place-items-end bg-ink-950/40 p-3 sm:place-items-center"
          onClick={(e) => e.target === e.currentTarget && setAdding(null)} onKeyDown={(e) => e.key === 'Escape' && setAdding(null)}>
          <div className="w-full max-w-md rounded-3xl bg-white shadow-xl dark:bg-ink-900">
            <p className="truncate px-4 pt-4 font-semibold">{adding.title}</p>
            <AddToPlaylist track={adding} onDone={() => setAdding(null)} />
          </div>
        </div>
      )}
    </div>
  );
}

/** Home: mood picker, Continue listening, Recommended, category chips, the rows, Recently Played, My Library. */
function Home({ onCategory, onLib }: { onCategory(id: RowId): void; onLib(l: Lib): void }) {
  const { t } = useTranslation();
  const saved = useQuery({ queryKey: [...keys.library, 'count'], queryFn: () => call(api.GET('/music/library', { params: { query: { limit: 1 } } })) });
  const recent = useRecent();
  const lists = useQuery({ queryKey: keys.playlists, queryFn: () => call(api.GET('/music/playlists')) });
  const [bundledRows, setBundledRows] = useState<ReadonlySet<RowId>>(new Set());
  const onBundled = useCallback((id: RowId, b: boolean) => setBundledRows((s) => {
    if (s.has(id) === b) return s;
    const n = new Set(s);
    if (b) n.add(id); else n.delete(id);
    return n;
  }), []);
  return (
    <div className="space-y-8">
      <ForYou between={recent.data?.items.length ? <ContinueListening items={recent.data.items} /> : null} />
      <section aria-labelledby="browse" className="space-y-3">
        <h2 id="browse" className="text-lg font-semibold">{t('music.home.browse')}</h2>
        <CategoryChips onPick={onCategory} />
      </section>
      {bundledRows.size > 0 && <Notice>{t('music.home.allDown')}</Notice>}
      {ROWS.map((id, i) => <Row key={id} id={id} index={i} onSeeAll={onCategory} onBundled={onBundled} />)}
      {!!recent.data?.items.length && <RecentRow items={recent.data.items.slice(0, 10)} all={recent.data.items} onSeeAll={() => onLib('recent')} />}
      <section aria-labelledby="my-library" className="space-y-3">
        <h2 id="my-library" className="text-lg font-semibold">{t('music.home.library')}</h2>
        <div className="grid gap-3 sm:grid-cols-2">
          <button onClick={() => onLib('songs')} className="flex min-h-16 items-center gap-3 rounded-3xl bg-white p-4 text-left ring-1 ring-sand-200 transition-colors duration-200 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
            <span aria-hidden className="grid h-12 w-12 place-items-center rounded-2xl bg-rose-50 text-2xl text-rose-600 dark:bg-rose-700/20">♥</span>
            <span><span className="block font-semibold">{t('music.library.songs')}</span><span className="block text-sm text-ink-500 dark:text-sand-200">{t('music.songs', { count: saved.data?.total ?? 0 })}</span></span>
          </button>
          <button onClick={() => onLib('playlists')} className="flex min-h-16 items-center gap-3 rounded-3xl bg-white p-4 text-left ring-1 ring-sand-200 transition-colors duration-200 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
            <span aria-hidden className="grid h-12 w-12 place-items-center rounded-2xl bg-sage-50 text-2xl dark:bg-sage-900">🎵</span>
            <span><span className="block font-semibold">{t('music.tabs.playlists')}</span><span className="block text-sm text-ink-500 dark:text-sand-200">{t('music.home.playlistCount', { count: lists.data?.playlists.length ?? 0 })}</span></span>
          </button>
        </div>
      </section>
    </div>
  );
}

// ───────────── Shared actions ─────────────

function useTrackActions() {
  const qc = useQueryClient();
  const refresh = () => qc.invalidateQueries({ queryKey: ['music'] });
  // ♥ changes the heart where the song is shown, without re-making the mix (it would reshuffle under the person).
  const setHeart = (id: string, favourite: boolean) => {
    const mark = (x: Track) => (x.id === id ? { ...x, favourite } : x);
    qc.setQueriesData<{ tracks: Track[] }>({ queryKey: ['music', 'mix'] }, (d) => (d ? { ...d, tracks: d.tracks.map(mark) } : d));
    qc.setQueriesData<{ tracks: Track[] }>({ queryKey: ['music', 'playlist'] }, (d) => (d ? { ...d, tracks: d.tracks.map(mark) } : d));
  };
  const favourite = useMutation({
    mutationFn: (tr: Track) => (tr.favourite
      ? call(api.DELETE('/music/favorites/{trackId}', { params: { path: { trackId: tr.id } } }))
      : call(api.POST('/music/favorites', { body: { trackId: tr.id } }))),
    onMutate: (tr) => setHeart(tr.id, !tr.favourite),
    onError: (_e, tr) => setHeart(tr.id, !!tr.favourite),
    onSettled: () => Promise.all([
      qc.invalidateQueries({ queryKey: ['music', 'favourites'] }),
      qc.invalidateQueries({ queryKey: ['music', 'library'] }),
      qc.invalidateQueries({ queryKey: ['music', 'recent'] }),
      qc.invalidateQueries({ queryKey: ['music', 'row'] }),
      qc.invalidateQueries({ queryKey: ['music', 'list'] }),
      qc.invalidateQueries({ queryKey: ['music', 'search'] }),
    ]),
  });
  const opinion = useMutation({
    mutationFn: ({ tr, opinion, mood }: { tr: Track; opinion: 'helped' | 'not_for_me' | null; mood?: Mood }) =>
      call(api.POST('/music/tracks/{id}/opinion', { params: { path: { id: tr.id } }, body: { opinion, ...(mood && { mood }) } })),
    onSettled: refresh,
  });
  return { favourite, opinion };
}

function Toast({ children, action }: { children: ReactNode; action?: ReactNode }) {
  return (
    <p role="status" className="flex items-center justify-between gap-3 rounded-2xl bg-sage-50 px-4 py-3 text-sage-900 ring-1 ring-sage-100 dark:bg-sage-900 dark:text-sage-50 dark:ring-sage-800">
      <span>{children}</span>
      {action}
    </p>
  );
}

const rowBtn = 'grid h-12 w-12 shrink-0 place-items-center rounded-full text-lg transition hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-950';

function TrackRow({ track, onPlay, mood, extra, liProps, onHeart }: { track: Track; onPlay(): void; mood?: Mood; extra?: ReactNode; liProps?: LiHTMLAttributes<HTMLLIElement>; onHeart?(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const { favourite, opinion } = useTrackActions();
  const [menu, setMenu] = useState<'more' | 'add' | null>(null);
  const isNow = p.track?.id === track.id;
  const yt = track.source === 'youtube';
  return (
    // Rows off the screen aren't drawn (content-visibility), so hundreds of songs still scroll smoothly.
    <li {...liProps} className="rounded-2xl bg-white ring-1 ring-sand-200 [content-visibility:auto] [contain-intrinsic-size:auto_4.5rem] dark:bg-ink-900 dark:ring-ink-700">
      <div className="flex items-center gap-1 p-1.5 sm:gap-2 sm:p-2">
        {/* The spoken name starts with "Play" and then reads the visible text (WCAG 2.5.3, label in name). */}
        <button onClick={onPlay}
          className="flex min-h-12 min-w-0 flex-1 items-center gap-3 rounded-xl text-left focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
          <Artwork track={track} />
          <span className="sr-only">{yt ? t('music.openYoutube') : t('music.player.play')} </span>
          <span className="min-w-0 flex-1">
            <span className={cx('line-clamp-2 break-words font-medium leading-snug', isNow && 'text-sage-700 dark:text-sage-200')}>{isNow && p.playing ? '♪ ' : ''}{track.title}</span>
            <span className="block truncate text-sm text-ink-500 dark:text-sand-200">
              {track.artist}{yt ? ` · ${t('music.playsOnYoutube')}` : track.durationSec ? ` · ${fmt(track.durationSec)}` : ''}
            </span>
          </span>
        </button>
        {extra}
        <button onClick={() => (onHeart ? onHeart() : favourite.mutate(track))} aria-pressed={track.favourite}
          aria-label={track.favourite ? t('music.track.unfavourite', { title: track.title }) : t('music.track.favourite', { title: track.title })}
          className={cx(rowBtn, track.favourite ? 'text-rose-600' : 'text-ink-500')}>{track.favourite ? '♥' : '♡'}</button>
        <button onClick={() => setMenu(menu === 'add' ? null : 'add')} aria-expanded={menu === 'add'} aria-label={t('music.track.addTo', { title: track.title })} className={cx(rowBtn, 'hidden sm:grid')}>＋</button>
        <button onClick={() => setMenu(menu === 'more' ? null : 'more')} aria-expanded={menu === 'more'} aria-label={t('music.track.more', { title: track.title })} className={rowBtn}>⋯</button>
      </div>
      {menu === 'add' && <AddToPlaylist track={track} onDone={() => setMenu(null)} />}
      {menu === 'more' && (
        <div className="space-y-2 border-t border-sand-200 p-3 text-sm dark:border-ink-700">
          <div className="flex flex-wrap gap-2">
            <button onClick={() => setMenu('add')} className="min-h-11 rounded-full px-4 ring-1 ring-sand-300 sm:hidden dark:ring-ink-700">＋ {t('music.addToPlaylist')}</button>
            {(['helped', 'not_for_me'] as const).map((o) => (
              <button key={o} onClick={() => opinion.mutate({ tr: track, opinion: track.opinion === o ? null : o, mood })} aria-pressed={track.opinion === o}
                className={cx('min-h-11 rounded-full px-4 ring-1', track.opinion === o ? 'bg-sage-600 text-white ring-sage-600' : 'ring-sand-300 dark:ring-ink-700')}>
                {o === 'helped' ? `🌱 ${t('music.track.helped')}` : `🙅 ${t('music.track.notForMe')}`}
              </button>
            ))}
          </div>
          <p className="text-ink-500 dark:text-sand-200">
            {t('music.source', { source: t(`music.sources.${track.source}`) })}{track.licence && track.source !== 'youtube' ? ` · ${track.licence}` : ''}
            {track.pageUrl && <> · <a href={track.pageUrl} target="_blank" rel="noreferrer" className="underline">{t('music.sourceLink')}</a></>}
          </p>
        </div>
      )}
    </li>
  );
}

function play(p: ReturnType<typeof usePlayer>, list: Track[], tr: Track, mood?: Mood | null, fallback?: boolean) {
  if (tr.source === 'youtube') return p.openYoutube(tr);
  p.play(list, { startId: tr.id, mood: mood ?? null, fallback });
}

// ───────────── For you ─────────────

function ForYou({ between }: { between?: ReactNode }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const moods = useQuery({ queryKey: keys.moods, queryFn: () => call(api.GET('/music/moods')) });
  const [params] = useSearchParams();
  // ?mood=tired from a Weekly Progress next step opens that mix (e.g. the wind-down one).
  const [mood, setMood] = useState<Mood | null>(() => (MOODS as readonly string[]).includes(params.get('mood') ?? '') ? (params.get('mood') as Mood) : null);
  const [instrumental, setInstrumental] = useState<boolean | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [all, setAll] = useState(false);
  const chosen: Mood = mood ?? moods.data?.suggested ?? 'neutral';
  const instr = instrumental ?? !!moods.data?.moods.find((m) => m.key === chosen)?.instrumental;
  const mix = useQuery({
    queryKey: keys.mix(chosen, instr),
    queryFn: () => call(api.GET('/music/mix', { params: { query: { mood: chosen, instrumental: instr ? 'true' : 'false' } } })),
    enabled: moods.isSuccess,
    staleTime: 5 * 60_000,
  });
  const save = useMutation({
    mutationFn: () => call(api.POST('/music/playlists', { body: { name: `${MOOD_EMOJI[chosen]} ${t(`music.moods.${chosen}`)}`, mood: chosen, coverEmoji: MOOD_EMOJI[chosen], trackIds: mix.data!.tracks.map((x) => x.id) } })),
    onSuccess: () => { setNotice(t('music.saved')); void qc.invalidateQueries({ queryKey: keys.playlists }); },
  });

  if (moods.isPending) return <Spinner />;
  if (moods.error) return <ErrorText error={moods.error} />;
  const tracks = mix.data?.tracks ?? [];
  const fromLastPick = !mood && moods.data.suggested;

  return (
    <section className="space-y-5" aria-labelledby="recommended">
      <h2 id="recommended" className="sr-only">{t('music.home.recommended')}</h2>
      <fieldset>
        <legend className="text-lg font-semibold">{t('music.howFeeling')}</legend>
        {fromLastPick && <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.fromLastPick')}</p>}
        <div role="radiogroup" aria-label={t('music.howFeeling')} className="mt-3 grid grid-cols-2 gap-2 sm:grid-cols-3">
          {MOODS.map((m) => (
            <button key={m} role="radio" aria-checked={chosen === m} onClick={() => { setMood(m); setInstrumental(null); setNotice(null); setAll(false); }}
              className={cx('flex min-h-14 items-center gap-2 rounded-2xl border-2 px-3 text-left transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
                chosen === m ? 'border-sage-600 bg-sage-50 dark:bg-sage-900' : 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}>
              <span aria-hidden className="text-2xl">{MOOD_EMOJI[m]}</span>
              <span className="text-sm font-medium">{t(`music.moods.${m}`)}</span>
            </button>
          ))}
        </div>
      </fieldset>

      {between}

      {mix.data?.support ? (
        <Card className="space-y-3 !bg-rose-50 ring-rose-100 dark:!bg-rose-700/20">
          <h2 className="text-lg font-semibold text-rose-800 dark:text-rose-100">{t('music.supportFirst.title')}</h2>
          <p>{t('music.supportFirst.body')}</p>
          <Link to={`/app/support?event=${mix.data.support.supportEventId}`} className="inline-flex min-h-12 items-center rounded-2xl bg-rose-600 px-5 font-medium text-white hover:bg-rose-700">{t('music.supportFirst.cta')}</Link>
        </Card>
      ) : (
        <Card className="space-y-4 !p-3 sm:!p-6">
          <p className="text-ink-700 dark:text-sand-200">{t(`music.moodGoal.${chosen}`)}</p>
          <div className="flex flex-wrap items-center gap-2">
            <Button onClick={() => p.play(tracks, { mood: chosen, fallback: mix.data?.source === 'fallback' })} disabled={!tracks.length}>▶ {t('music.playAll')}</Button>
            <Button variant="secondary" onClick={() => p.play(tracks, { mood: chosen, shuffle: true, fallback: mix.data?.source === 'fallback' })} disabled={!tracks.length}>🔀 {t('music.shuffle')}</Button>
            <Button variant="ghost" onClick={() => save.mutate()} disabled={!tracks.length || save.isPending}>＋ {t('music.saveMix')}</Button>
            <label className="ml-auto flex min-h-12 cursor-pointer items-center gap-2 text-sm">
              <input type="checkbox" role="switch" checked={instr} onChange={(e) => setInstrumental(e.target.checked)} className="h-5 w-5 accent-sage-600" />
              {t('music.instrumental')}
            </label>
          </div>
          {notice && <Toast>{notice}</Toast>}
          <ErrorText error={save.error} />
          {mix.data?.source === 'fallback' && tracks.length > 0 && <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.mixFallback')}</p>}
          {mix.isPending ? <Spinner /> : mix.error ? <ErrorText error={mix.error} /> : !tracks.length ? <p>{t('music.empty')}</p> : (
            <>
              <ul className="space-y-2" aria-label={t(`music.moods.${chosen}`)}>
                {(all ? tracks : tracks.slice(0, 10)).map((tr) => <TrackRow key={tr.id} track={tr} mood={chosen} onPlay={() => play(p, tracks, tr, chosen, mix.data?.source === 'fallback')} />)}
              </ul>
              {!all && tracks.length > 10 && (
                <Button variant="ghost" onClick={() => setAll(true)}>{t('music.home.showAll', { count: tracks.length })}</Button>
              )}
            </>
          )}
        </Card>
      )}
    </section>
  );
}

// ───────────── My Library: Songs ─────────────

const UNDO_MS = 10_000;
const refOf = (tr: Track) => tr.ref ?? `${tr.source === 'bundled' ? 'local' : tr.source}:${tr.externalId}`;

/** A short message with Undo that goes away by itself after 10 seconds. */
function useUndo<T>() {
  const [item, setItem] = useState<T | null>(null);
  const timer = useRef<number | undefined>(undefined);
  useEffect(() => () => window.clearTimeout(timer.current), []);
  const show = (x: T) => {
    window.clearTimeout(timer.current);
    setItem(x);
    timer.current = window.setTimeout(() => setItem(null), UNDO_MS);
  };
  return { item, show, clear: () => { window.clearTimeout(timer.current); setItem(null); } };
}

function Songs({ onFindMusic }: { onFindMusic(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const [sort, setSort] = useState<'newest' | 'az'>('newest');
  const [filter, setFilter] = useState('');
  const q = useDebounced(filter.trim(), 300);
  const lib = useInfiniteQuery({
    queryKey: [...keys.library, sort, q],
    queryFn: ({ pageParam }) => call(api.GET('/music/library', { params: { query: { sort, limit: 50, ...(q && { q }), ...(pageParam && { cursor: pageParam }) } } })),
    initialPageParam: '',
    getNextPageParam: (last) => last.nextCursor ?? undefined,
  });
  const [hidden, setHidden] = useState<ReadonlySet<string>>(new Set());
  const undo = useUndo<Track>();
  const [failed, setFailed] = useState(false);
  const sentinel = useEndless<HTMLDivElement>(() => void lib.fetchNextPage(), !!lib.hasNextPage && !lib.isFetchingNextPage);
  const refresh = () => Promise.all([
    qc.invalidateQueries({ queryKey: keys.library }),
    qc.invalidateQueries({ queryKey: keys.favourites }),
    qc.invalidateQueries({ queryKey: ['music', 'row'] }),
    qc.invalidateQueries({ queryKey: ['music', 'list'] }),
    qc.invalidateQueries({ queryKey: ['music', 'search'] }),
  ]);
  // The row goes at once; the server follows. A failure puts it back with a short message.
  const remove = (tr: Track) => {
    setFailed(false);
    setHidden((h) => new Set(h).add(tr.id));
    undo.show(tr);
    void call(api.DELETE('/music/library/{ref}', { params: { path: { ref: refOf(tr) } } })).then(refresh, () => {
      setHidden((h) => { const n = new Set(h); n.delete(tr.id); return n; });
      undo.clear();
      setFailed(true);
    });
  };
  const restore = (tr: Track) => {
    undo.clear();
    void call(api.PUT('/music/library/{ref}', { params: { path: { ref: refOf(tr) } } })).then(
      () => refresh().then(() => setHidden((h) => { const n = new Set(h); n.delete(tr.id); return n; })),
      () => setFailed(true),
    );
  };

  const list = (lib.data?.pages.flatMap((pg) => pg.items) ?? []).filter((tr) => !hidden.has(tr.id));
  const total = lib.data?.pages[0]?.total ?? 0;
  const playable = list.filter((x) => x.source !== 'youtube' && x.available !== false);

  return (
    <div className="space-y-5">
      {undo.item && (
        <Toast action={<Button variant="secondary" className="!min-h-11" onClick={() => restore(undo.item!)}>{t('music.library.undo')}</Button>}>
          {t('music.library.removed', { title: undo.item.title })}
        </Toast>
      )}
      {failed && <Notice>{t('music.library.saveFailed')}</Notice>}
      {lib.isPending ? <RowSkeleton n={4} /> : lib.error ? <ErrorText error={lib.error} /> : total === 0 && !q ? (
        <Card className="space-y-3 text-center">
          <p aria-hidden className="text-4xl">🎧</p>
          <p className="text-ink-700 dark:text-sand-200">{t('music.library.empty')}</p>
          <Button onClick={onFindMusic}>{t('music.library.findMusic')}</Button>
        </Card>
      ) : (
        <section className="space-y-3">
          <div className="flex flex-wrap items-end gap-2">
            <div className="min-w-48 flex-1">
              <label htmlFor="lib-filter" className="sr-only">{t('music.library.filter')}</label>
              <Input id="lib-filter" type="search" value={filter} maxLength={100} onChange={(e) => setFilter(e.target.value)} placeholder={t('music.library.filter')} />
            </div>
            <label className="flex min-h-12 items-center gap-2 text-sm">
              <span>{t('music.library.sort')}</span>
              <select value={sort} onChange={(e) => setSort(e.target.value as 'newest' | 'az')}
                className="min-h-12 rounded-2xl bg-white px-3 ring-1 ring-sand-200 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
                <option value="newest">{t('music.library.newest')}</option>
                <option value="az">{t('music.library.az')}</option>
              </select>
            </label>
          </div>
          <div className="flex gap-2">
            <Button onClick={() => p.play(playable, {})} disabled={!playable.length}>▶ {t('music.playAll')}</Button>
            <Button variant="secondary" onClick={() => p.play(playable, { shuffle: true })} disabled={!playable.length}>🔀 {t('music.shuffle')}</Button>
          </div>
          {list.length === 0 ? <p className="text-ink-500 dark:text-sand-200">{t('music.library.noMatch', { q })}</p> : (
            <ul className="space-y-2" aria-label={t('music.library.songs')}>
              {list.map((tr) => (tr.available === false
                ? <UnavailableRow key={tr.id} track={tr} onRemove={() => remove(tr)} />
                : <TrackRow key={tr.id} track={{ ...tr, favourite: true }} onPlay={() => play(p, playable, tr)} onHeart={() => remove(tr)} />))}
            </ul>
          )}
          <div ref={sentinel} />
          {lib.isFetchingNextPage && <Spinner />}
        </section>
      )}
      <AddYoutube />
    </div>
  );
}

/** A saved song the provider removed: its saved name, "Unavailable" and Remove (never removed by itself). */
function UnavailableRow({ track, onRemove, extra, liProps }: { track: Track; onRemove?(): void; extra?: ReactNode; liProps?: LiHTMLAttributes<HTMLLIElement> }) {
  const { t } = useTranslation();
  return (
    <li {...liProps} className="flex items-center gap-3 rounded-2xl bg-sand-50 p-2 ring-1 ring-sand-200 dark:bg-ink-950 dark:ring-ink-700">
      <span aria-hidden className="grid h-12 w-12 shrink-0 place-items-center rounded-xl bg-sand-100 text-ink-500 dark:bg-ink-900">♪</span>
      <span className="min-w-0 flex-1 text-ink-500 dark:text-sand-200">
        <span className="block truncate font-medium">{track.title || t('music.library.unavailable')}</span>
        <span className="block truncate text-sm">{track.artist ? `${track.artist} · ` : ''}{t('music.library.unavailable')}</span>
      </span>
      {extra}
      {onRemove && <Button variant="ghost" className="!min-h-11" onClick={onRemove} aria-label={t('music.library.removeSong', { title: track.title })}>{t('music.library.remove')}</Button>}
    </li>
  );
}

/** Save a YouTube link (it plays in YouTube's own player). */
function AddYoutube() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const [link, setLink] = useState('');
  const [msg, setMsg] = useState<string | null>(null);
  const addYt = useMutation({
    mutationFn: () => call(api.POST('/music/youtube', { body: { url: link.trim() } })),
    onSuccess: () => { setLink(''); setMsg(t('music.youtube.added')); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  const ytError = addYt.error instanceof ApiError && addYt.error.code === 'invalid_link' ? new Error(t('music.youtube.invalid')) : addYt.error;
  return (
    <Card className="space-y-4">
      <h2 className="text-lg font-semibold">{t('music.addSong')}</h2>
      <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.home.addSongHint')}</p>
      <form className="space-y-1.5" onSubmit={(e: FormEvent) => { e.preventDefault(); setMsg(null); addYt.mutate(); }}>
        <label htmlFor="yt-link" className="block text-sm font-medium">{t('music.youtube.label')}</label>
        <div className="flex gap-2">
          <Input id="yt-link" type="url" inputMode="url" value={link} maxLength={500} onChange={(e) => setLink(e.target.value)} placeholder={t('music.youtube.placeholder')} />
          <Button type="submit" variant="secondary" disabled={!link.trim() || addYt.isPending}>{t('music.youtube.add')}</Button>
        </div>
      </form>
      {msg && <Toast>{msg}</Toast>}
      <ErrorText error={ytError} />
    </Card>
  );
}

// ───────────── Recently Played ─────────────

function useRecent() {
  return useQuery({ queryKey: keys.recent, queryFn: () => call(api.GET('/music/recent')) });
}

type RecentTrack = Track & { playedAt?: string };

function Recent() {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const recent = useRecent();
  const clear = useMutation({
    mutationFn: () => call(api.DELETE('/music/recent')),
    onSettled: () => qc.invalidateQueries({ queryKey: keys.recent }),
  });
  if (recent.isPending) return <RowSkeleton n={4} />;
  if (recent.error) return <ErrorText error={recent.error} />;
  const list = recent.data.items;
  const playable = list.filter((x) => x.source !== 'youtube' && x.available !== false);
  if (!list.length) return <p className="text-ink-500 dark:text-sand-200">{t('music.library.recentEmpty')}</p>;
  return (
    <section className="space-y-3">
      <div className="flex flex-wrap gap-2">
        <Button onClick={() => p.play(playable, {})} disabled={!playable.length}>▶ {t('music.playAll')}</Button>
        <Button variant="ghost" className="ml-auto" onClick={() => window.confirm(t('music.library.confirmClear')) && clear.mutate()} disabled={clear.isPending}>{t('music.library.clearHistory')}</Button>
      </div>
      <ErrorText error={clear.error} />
      <ul className="space-y-2" aria-label={t('music.library.recent')}>
        {list.map((tr) => (tr.available === false
          ? <UnavailableRow key={tr.id} track={tr} />
          : <TrackRow key={tr.id} track={tr} onPlay={() => play(p, playable, tr)} />))}
      </ul>
    </section>
  );
}

/** The last song played, to pick up again (with the rest of Recently Played after it). */
function ContinueListening({ items }: { items: RecentTrack[] }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const list = items.filter((x) => x.source !== 'youtube' && x.available !== false);
  const last = list[0];
  if (!last || p.track?.id === last.id) return null;
  return (
    <section aria-labelledby="continue" className="space-y-2">
      <h2 id="continue" className="text-lg font-semibold">{t('music.library.continue')}</h2>
      <button onClick={() => p.play(list, { startId: last.id })}
        className="flex w-full items-center gap-3 rounded-3xl bg-white p-3 text-left ring-1 ring-sand-200 transition-colors duration-200 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
        <Artwork track={last} />
        <span className="sr-only">{t('music.player.play')} </span>
        <span className="min-w-0 flex-1">
          <span className="block truncate font-medium">{last.title}</span>
          <span className="block truncate text-sm text-ink-500 dark:text-sand-200">{last.artist}</span>
        </span>
        <span aria-hidden className="grid h-11 w-11 place-items-center rounded-full bg-sage-600 text-white">▶</span>
      </button>
    </section>
  );
}

/** Home's Recently Played row (10, with See all). */
function RecentRow({ items, all, onSeeAll }: { items: RecentTrack[]; all: RecentTrack[]; onSeeAll(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const playable = all.filter((x) => x.source !== 'youtube' && x.available !== false);
  const name = t('music.library.recent');
  return (
    <section aria-labelledby="recent-row" className="space-y-3">
      <div className="flex items-end justify-between gap-3">
        <h2 id="recent-row" className="text-lg font-semibold">{name}</h2>
        <button onClick={onSeeAll} aria-label={t('music.home.seeAllOf', { name })} className="min-h-11 rounded-xl px-2 text-sm font-medium text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:text-sage-200 dark:hover:bg-ink-900">
          {t('music.home.seeAll')}
        </button>
      </div>
      <ul className="-mx-1 flex snap-x gap-3 overflow-x-auto px-1 pb-2" aria-label={name}>
        {items.filter((x) => x.available !== false).map((tr) => (
          <li key={tr.id} className="w-36 shrink-0 snap-start sm:w-40">
            <button onClick={() => play(p, playable, tr)}
              className="block w-full rounded-2xl text-left focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
              <Artwork track={tr} size="aspect-square h-auto w-full" big />
              <span className="sr-only">{tr.source === 'youtube' ? t('music.openYoutube') : t('music.player.play')} </span>
              <span className="mt-2 block truncate text-sm font-medium">{tr.title}</span>
              <span className="block truncate text-xs text-ink-500 dark:text-sand-200">{tr.artist}</span>
            </button>
          </li>
        ))}
      </ul>
    </section>
  );
}

// ───────────── Playlists ─────────────

function Playlists() {
  const { t, i18n } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const [params, setParams] = useSearchParams();
  const openId = params.get('playlist');
  const lists = useQuery({ queryKey: keys.playlists, queryFn: () => call(api.GET('/music/playlists')) });
  const [name, setName] = useState('');
  const [msg, setMsg] = useState<string | null>(null);
  const create = useMutation({
    mutationFn: (body: Schemas['PlaylistInput']) => call(api.POST('/music/playlists', { body })),
    onSuccess: (_r, body) => { setName(''); setMsg(body.fromStarter ? t('music.copied') : null); void qc.invalidateQueries({ queryKey: keys.playlists }); },
  });
  const open = (id: string | null) => setParams((sp) => { if (id) sp.set('playlist', id); else sp.delete('playlist'); return sp; });
  const deleted = useUndo<{ id: string; name: string }>();
  const restore = useMutation({
    mutationFn: (id: string) => call(api.POST('/music/playlists/{id}/restore', { params: { path: { id } } })),
    onSuccess: () => deleted.clear(),
    onSettled: () => qc.invalidateQueries({ queryKey: keys.playlists }),
  });

  if (openId) return <PlaylistDetail id={openId} onBack={() => open(null)} onDeleted={(pl) => { deleted.show(pl); open(null); }} />;
  if (lists.isPending) return <Spinner />;
  if (lists.error) return <ErrorText error={lists.error} />;
  const bn = i18n.language === 'bn';

  return (
    <div className="space-y-6">
      <section className="space-y-3">
        <h2 className="text-lg font-semibold">{t('music.yourPlaylists')}</h2>
        <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); if (name.trim()) create.mutate({ name: name.trim() }); }}>
          <label htmlFor="new-playlist" className="sr-only">{t('music.playlist.name')}</label>
          <Input id="new-playlist" value={name} maxLength={60} onChange={(e) => setName(e.target.value)} placeholder={t('music.newPlaylist')} />
          <Button type="submit" disabled={!name.trim() || create.isPending}>{t('music.playlist.create')}</Button>
        </form>
        <div className="flex flex-wrap gap-2" role="group" aria-label={t('music.playlist.suggestions')}>
          {PLAYLIST_SUGGESTIONS.map((k) => t(`music.playlist.suggest.${k}`))
            .filter((n) => !lists.data.playlists.some((pl) => pl.name.toLowerCase() === n.toLowerCase()))
            .map((n) => (
              <button key={n} type="button" onClick={() => setName(n)} className="min-h-11 rounded-full bg-white px-3 text-sm ring-1 ring-sand-200 hover:bg-sage-50 dark:bg-ink-900 dark:ring-ink-700">{n}</button>
            ))}
        </div>
        {deleted.item && (
          <Toast action={<Button variant="secondary" className="!min-h-11" onClick={() => restore.mutate(deleted.item!.id)}>{t('music.playlist.undo')}</Button>}>
            {t('music.playlist.deleted', { name: deleted.item.name })}
          </Toast>
        )}
        {msg && <Toast>{msg}</Toast>}
        <ErrorText error={create.error ?? restore.error} />
        {lists.data.playlists.length === 0 ? <p className="text-ink-500 dark:text-sand-200">{t('music.playlistsEmpty')}</p> : (
          <ul className="grid gap-3 sm:grid-cols-2">
            {lists.data.playlists.map((pl: PlaylistSummary) => (
              <li key={pl.id}>
                <button onClick={() => open(pl.id)} className="flex w-full items-center gap-3 rounded-3xl bg-white p-4 text-left ring-1 ring-sand-200 hover:ring-sage-300 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-900 dark:ring-ink-700">
                  <span aria-hidden className="grid h-12 w-12 shrink-0 place-items-center rounded-2xl bg-sage-50 text-2xl dark:bg-sage-900">{pl.coverEmoji ?? '🎵'}</span>
                  <span className="min-w-0">
                    <span className="block truncate font-semibold">{pl.name}</span>
                    <span className="block text-sm text-ink-500 dark:text-sand-200">{t('music.songs', { count: pl.trackCount })}</span>
                  </span>
                </button>
              </li>
            ))}
          </ul>
        )}
      </section>
      <section className="space-y-3">
        <h2 className="text-lg font-semibold">{t('music.starters')}</h2>
        <ul className="grid gap-3 sm:grid-cols-3">
          {lists.data.starters.map((s) => (
            <li key={s.key} className="flex flex-col gap-3 rounded-3xl bg-white p-4 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
              <span className="flex items-center gap-2">
                <span aria-hidden className="text-2xl">{s.coverEmoji}</span>
                <span>
                  <span className="block font-semibold">{bn ? s.nameBn : s.name}</span>
                  <span className="block text-sm text-ink-500 dark:text-sand-200">{t('music.songs', { count: s.tracks.length })}</span>
                </span>
              </span>
              <span className="mt-auto flex gap-2">
                <Button variant="secondary" className="flex-1 !px-3" onClick={() => p.play(s.tracks, { mood: s.mood })} aria-label={`${t('music.playAll')}: ${bn ? s.nameBn : s.name}`}>▶</Button>
                <Button variant="ghost" className="flex-1 !px-3" onClick={() => create.mutate({ name: bn ? s.nameBn : s.name, fromStarter: s.key })}>{t('music.copy')}</Button>
              </span>
            </li>
          ))}
        </ul>
      </section>
    </div>
  );
}

function PlaylistDetail({ id, onBack, onDeleted }: { id: string; onBack(): void; onDeleted(pl: { id: string; name: string }): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const pl = useQuery({ queryKey: keys.playlist(id), queryFn: () => call(api.GET('/music/playlists/{id}', { params: { path: { id } } })) });
  const [order, setOrder] = useState<Track[] | null>(null);
  const [reorder, setReorder] = useState(false);
  const [renaming, setRenaming] = useState(false);
  const [name, setName] = useState('');
  const [removed, setRemoved] = useState<{ track: Track; index: number } | null>(null);
  const dragFrom = useRef<number | null>(null);
  useEffect(() => { if (pl.data) setOrder(pl.data.tracks); }, [pl.data]);
  const refresh = () => qc.invalidateQueries({ queryKey: ['music'] });

  // One move changes one song's place on the server.
  const saveMove = useMutation({
    mutationFn: ({ tr, index }: { tr: Track; index: number }) =>
      call(api.PATCH('/music/playlists/{id}/items/{trackId}/position', { params: { path: { id, trackId: tr.id } }, body: { index } })),
    onSettled: refresh,
  });
  const remove = useMutation({
    mutationFn: (tr: Track) => call(api.DELETE('/music/playlists/{id}/items/{trackId}', { params: { path: { id, trackId: tr.id } } })),
    onMutate: (tr) => {
      setRemoved({ track: tr, index: (order ?? []).findIndex((x) => x.id === tr.id) });
      setOrder((o) => o?.filter((x) => x.id !== tr.id) ?? null);
    },
    onSettled: refresh,
  });
  const undo = useMutation({
    mutationFn: async () => {
      if (!removed) return;
      await call(api.POST('/music/playlists/{id}/items', { params: { path: { id } }, body: { trackId: removed.track.id } }));
      await call(api.PATCH('/music/playlists/{id}/items/{trackId}/position', { params: { path: { id, trackId: removed.track.id } }, body: { index: Math.max(0, removed.index) } }));
    },
    onSuccess: () => setRemoved(null),
    onSettled: refresh,
  });
  const rename = useMutation({
    mutationFn: () => call(api.PATCH('/music/playlists/{id}', { params: { path: { id } }, body: { name: name.trim() } })),
    onSuccess: () => { setRenaming(false); void refresh(); },
  });
  const del = useMutation({
    mutationFn: () => call(api.DELETE('/music/playlists/{id}', { params: { path: { id } } })),
    onSuccess: () => { void refresh(); onDeleted({ id, name: pl.data?.name ?? '' }); },
  });

  if (pl.isPending || !order) return <Spinner />;
  if (pl.error) return <ErrorText error={pl.error} />;

  const move = (from: number, to: number) => {
    if (to < 0 || to >= order.length || from === to) return;
    const next = [...order];
    const [x] = next.splice(from, 1);
    next.splice(to, 0, x);
    setOrder(next);
    saveMove.mutate({ tr: x, index: to });
  };
  const playable = order.filter((x) => x.source !== 'youtube' && x.available !== false);
  const hasPlayable = playable.length > 0;

  return (
    <div className="space-y-4">
      <button onClick={onBack} className="min-h-11 rounded-xl px-2 text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-900">← {t('music.playlist.back')}</button>
      <Card className="space-y-4 !p-3 sm:!p-6">
        {renaming ? (
          <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); if (name.trim()) rename.mutate(); }}>
            <label htmlFor="rename" className="sr-only">{t('music.playlist.name')}</label>
            <Input id="rename" autoFocus value={name} maxLength={60} onChange={(e) => setName(e.target.value)} />
            <Button type="submit" disabled={!name.trim()}>{t('common.save')}</Button>
            <Button type="button" variant="ghost" onClick={() => setRenaming(false)}>{t('common.cancel')}</Button>
          </form>
        ) : (
          <div className="flex items-center gap-3">
            <span aria-hidden className="grid h-14 w-14 place-items-center rounded-2xl bg-sage-50 text-3xl dark:bg-sage-900">{pl.data.coverEmoji ?? '🎵'}</span>
            <div className="min-w-0 flex-1">
              <h2 className="truncate text-2xl font-semibold">{pl.data.name}</h2>
              <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.songs', { count: order.length })}</p>
            </div>
          </div>
        )}
        <div className="flex flex-wrap gap-2">
          <Button onClick={() => p.play(playable, { mood: pl.data.mood ?? null })} disabled={!hasPlayable}>▶ {t('music.playAll')}</Button>
          <Button variant="secondary" onClick={() => p.play(playable, { shuffle: true, mood: pl.data.mood ?? null })} disabled={!hasPlayable}>🔀 {t('music.shuffle')}</Button>
          <Button variant="ghost" onClick={() => setReorder((r) => !r)} aria-pressed={reorder} disabled={order.length < 2}>{reorder ? t('music.playlist.done') : `↕ ${t('music.playlist.reorder')}`}</Button>
          <Button variant="ghost" onClick={() => { setName(pl.data.name); setRenaming(true); }}>✎ {t('music.playlist.rename')}</Button>
          <Button variant="ghost" className="!text-rose-700" onClick={() => window.confirm(t('music.playlist.confirmDelete', { name: pl.data.name })) && del.mutate()}>{t('music.playlist.delete')}</Button>
        </div>
        {removed && (
          <Toast action={<Button variant="secondary" className="!min-h-11" onClick={() => undo.mutate()}>{t('music.playlist.undo')}</Button>}>
            {t('music.playlist.removed', { title: removed.track.title })}
          </Toast>
        )}
        <ErrorText error={saveMove.error ?? remove.error ?? rename.error ?? del.error ?? undo.error} />
        {order.length === 0 ? <p className="text-ink-500 dark:text-sand-200">{t('music.playlist.empty')}</p> : (
          <ul className="space-y-2" aria-label={pl.data.name}>
            {order.map((tr, i) => {
              const liProps: LiHTMLAttributes<HTMLLIElement> = {
                draggable: reorder,
                onDragStart: () => { dragFrom.current = i; },
                onDragOver: (e) => { if (reorder) e.preventDefault(); },
                onDrop: () => { if (dragFrom.current != null) move(dragFrom.current, i); dragFrom.current = null; },
              };
              const extra = reorder ? (
                <span className="flex">
                  <button onClick={() => move(i, i - 1)} disabled={i === 0} aria-label={t('music.playlist.up', { title: tr.title })} className={rowBtn}>↑</button>
                  <button onClick={() => move(i, i + 1)} disabled={i === order.length - 1} aria-label={t('music.playlist.down', { title: tr.title })} className={rowBtn}>↓</button>
                </span>
              ) : (
                <button onClick={() => remove.mutate(tr)} aria-label={t('music.playlist.remove', { title: tr.title })} className={cx(rowBtn, 'text-ink-500')}>✕</button>
              );
              return tr.available === false
                ? <UnavailableRow key={tr.id} track={tr} liProps={liProps} extra={extra} />
                : <TrackRow key={tr.id} track={tr} liProps={liProps} extra={extra} mood={pl.data.mood ?? undefined} onPlay={() => play(p, playable, tr, pl.data.mood ?? null)} />;
            })}
          </ul>
        )}
      </Card>
    </div>
  );
}
