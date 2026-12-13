import { useEffect, useRef, useState, type FormEvent, type LiHTMLAttributes, type ReactNode } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, ApiError, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Input, PageTitle, Segmented, Spinner, cx } from '../../components/ui';
import { Artwork, MOODS, MOOD_EMOJI, fmt, usePlayer, type Mood, type Track } from '../../music/player';

type Tab = 'for-you' | 'favourites' | 'playlists';
type PlaylistSummary = Schemas['PlaylistSummary'];

const keys = {
  moods: ['music', 'moods'] as const,
  mix: (mood: Mood, instrumental: boolean) => ['music', 'mix', mood, instrumental] as const,
  favourites: ['music', 'favourites'] as const,
  playlists: ['music', 'playlists'] as const,
  playlist: (id: string) => ['music', 'playlist', id] as const,
};

/** Music for your mood: For you · Favourites · Playlists. */
export function Music() {
  const { t } = useTranslation();
  const [params, setParams] = useSearchParams();
  const tab = (params.get('tab') as Tab) ?? 'for-you';
  const setTab = (v: Tab) => setParams((p) => { p.set('tab', v); p.delete('playlist'); return p; }, { replace: true });
  return (
    <div className="mx-auto max-w-3xl space-y-6 pb-24">
      <PageTitle subtitle={t('music.subtitle')}>{t('music.title')}</PageTitle>
      <Segmented<Tab>
        label={t('music.title')}
        value={tab}
        onChange={setTab}
        options={[
          { value: 'for-you', label: t('music.tabs.forYou') },
          { value: 'favourites', label: t('music.tabs.favourites') },
          { value: 'playlists', label: t('music.tabs.playlists') },
        ]}
      />
      <div role="tabpanel">
        {tab === 'for-you' && <ForYou />}
        {tab === 'favourites' && <Favourites />}
        {tab === 'playlists' && <Playlists />}
      </div>
    </div>
  );
}

// ───────────── Shared actions ─────────────

function useTrackActions() {
  const qc = useQueryClient();
  const refresh = () => qc.invalidateQueries({ queryKey: ['music'] });
  const favourite = useMutation({
    mutationFn: (tr: Track) => (tr.favourite
      ? call(api.DELETE('/music/favorites/{trackId}', { params: { path: { trackId: tr.id } } }))
      : call(api.POST('/music/favorites', { body: { trackId: tr.id } }))),
    onSettled: refresh,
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

function TrackRow({ track, onPlay, mood, extra, liProps }: { track: Track; onPlay(): void; mood?: Mood; extra?: ReactNode; liProps?: LiHTMLAttributes<HTMLLIElement> }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const { favourite, opinion } = useTrackActions();
  const [menu, setMenu] = useState<'more' | 'add' | null>(null);
  const isNow = p.track?.id === track.id;
  const yt = track.source === 'youtube';
  return (
    <li {...liProps} className="rounded-2xl bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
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
        <button onClick={() => favourite.mutate(track)} aria-pressed={track.favourite}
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

function AddToPlaylist({ track, onDone }: { track: Track; onDone(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const lists = useQuery({ queryKey: keys.playlists, queryFn: () => call(api.GET('/music/playlists')) });
  const [msg, setMsg] = useState<string | null>(null);
  const [name, setName] = useState('');
  const add = useMutation({
    mutationFn: async (pl: { id: string; name: string }) => {
      const r = await call(api.POST('/music/playlists/{id}/items', { params: { path: { id: pl.id } }, body: { trackId: track.id } }));
      return { ...r, name: pl.name };
    },
    onSuccess: (r) => { setMsg(r.added ? t('music.added', { name: r.name }) : t('music.alreadyThere', { name: r.name })); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  const create = useMutation({
    mutationFn: () => call(api.POST('/music/playlists', { body: { name: name.trim(), trackIds: [track.id] } })),
    onSuccess: (pl) => { setMsg(t('music.added', { name: pl.name })); setName(''); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  return (
    <div className="space-y-2 border-t border-sand-200 p-3 dark:border-ink-700">
      <p className="text-sm font-medium">{t('music.addToPlaylist')}</p>
      {msg && <p role="status" className="text-sm text-sage-800 dark:text-sage-100">{msg}</p>}
      <ErrorText error={add.error ?? create.error} />
      <div className="flex flex-wrap gap-2">
        {lists.data?.playlists.map((pl) => (
          <button key={pl.id} onClick={() => add.mutate(pl)} className="min-h-11 rounded-full px-4 text-sm ring-1 ring-sand-300 hover:bg-sage-50 dark:ring-ink-700 dark:hover:bg-ink-950">
            {pl.coverEmoji ?? '🎵'} {pl.name}
          </button>
        ))}
      </div>
      <form className="flex gap-2" onSubmit={(e) => { e.preventDefault(); if (name.trim()) create.mutate(); }}>
        <label className="sr-only" htmlFor={`np-${track.id}`}>{t('music.newPlaylist')}</label>
        <Input id={`np-${track.id}`} value={name} maxLength={60} onChange={(e) => setName(e.target.value)} placeholder={t('music.newPlaylist')} />
        <Button type="submit" variant="secondary" disabled={!name.trim() || create.isPending}>{t('common.add')}</Button>
        <Button type="button" variant="ghost" onClick={onDone}>{t('common.close')}</Button>
      </form>
    </div>
  );
}

function play(p: ReturnType<typeof usePlayer>, list: Track[], tr: Track, mood?: Mood | null, fallback?: boolean) {
  if (tr.source === 'youtube') return p.openYoutube(tr);
  p.play(list, { startId: tr.id, mood: mood ?? null, fallback });
}

// ───────────── For you ─────────────

function ForYou() {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const moods = useQuery({ queryKey: keys.moods, queryFn: () => call(api.GET('/music/moods')) });
  const [params] = useSearchParams();
  // ?mood=tired from a Weekly Progress next step opens that mix (e.g. the wind-down one).
  const [mood, setMood] = useState<Mood | null>(() => (MOODS as readonly string[]).includes(params.get('mood') ?? '') ? (params.get('mood') as Mood) : null);
  const [instrumental, setInstrumental] = useState<boolean | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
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
    <div className="space-y-5">
      <fieldset>
        <legend className="text-lg font-semibold">{t('music.howFeeling')}</legend>
        {fromLastPick && <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.fromLastPick')}</p>}
        <div role="radiogroup" aria-label={t('music.howFeeling')} className="mt-3 grid grid-cols-2 gap-2 sm:grid-cols-3">
          {MOODS.map((m) => (
            <button key={m} role="radio" aria-checked={chosen === m} onClick={() => { setMood(m); setInstrumental(null); setNotice(null); }}
              className={cx('flex min-h-14 items-center gap-2 rounded-2xl border-2 px-3 text-left transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
                chosen === m ? 'border-sage-600 bg-sage-50 dark:bg-sage-900' : 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}>
              <span aria-hidden className="text-2xl">{MOOD_EMOJI[m]}</span>
              <span className="text-sm font-medium">{t(`music.moods.${m}`)}</span>
            </button>
          ))}
        </div>
      </fieldset>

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
            <ul className="space-y-2" aria-label={t(`music.moods.${chosen}`)}>
              {tracks.map((tr) => <TrackRow key={tr.id} track={tr} mood={chosen} onPlay={() => play(p, tracks, tr, chosen, mix.data?.source === 'fallback')} />)}
            </ul>
          )}
        </Card>
      )}
    </div>
  );
}

// ───────────── Favourites ─────────────

function Favourites() {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const favs = useQuery({ queryKey: keys.favourites, queryFn: () => call(api.GET('/music/favorites')) });
  const [q, setQ] = useState('');
  const [term, setTerm] = useState('');
  const [link, setLink] = useState('');
  const [msg, setMsg] = useState<string | null>(null);
  const search = useQuery({
    queryKey: ['music', 'search', term],
    queryFn: () => call(api.GET('/music/search', { params: { query: { q: term } } })),
    enabled: term.length > 0,
  });
  const addYt = useMutation({
    mutationFn: () => call(api.POST('/music/youtube', { body: { url: link.trim() } })),
    onSuccess: () => { setLink(''); setMsg(t('music.youtube.added')); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  const ytError = addYt.error instanceof ApiError && addYt.error.code === 'invalid_link' ? new Error(t('music.youtube.invalid')) : addYt.error;
  const list = favs.data ?? [];

  return (
    <div className="space-y-5">
      <Card className="space-y-4">
        <h2 className="text-lg font-semibold">{t('music.addSong')}</h2>
        <form role="search" className="flex gap-2" onSubmit={(e: FormEvent) => { e.preventDefault(); setTerm(q.trim()); }}>
          <label htmlFor="music-search" className="sr-only">{t('music.search')}</label>
          <Input id="music-search" type="search" value={q} maxLength={100} onChange={(e) => setQ(e.target.value)} placeholder={t('music.searchPlaceholder')} />
          <Button type="submit" variant="secondary" disabled={!q.trim()}>{t('music.search')}</Button>
        </form>
        {term && (search.isPending ? <Spinner /> : search.error ? <ErrorText error={search.error} /> : search.data!.tracks.length === 0 ? <p className="text-ink-500">{t('music.searchEmpty')}</p> : (
          <ul className="space-y-2" aria-label={t('music.search')}>
            {search.data!.tracks.map((tr) => <TrackRow key={tr.id} track={tr} onPlay={() => play(p, search.data!.tracks, tr)} />)}
          </ul>
        ))}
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

      {favs.isPending ? <Spinner /> : favs.error ? <ErrorText error={favs.error} /> : list.length === 0 ? (
        <Card className="text-center">
          <p aria-hidden className="text-4xl">🎧</p>
          <p className="mt-2 text-ink-700 dark:text-sand-200">{t('music.favEmpty')}</p>
        </Card>
      ) : (
        <section className="space-y-3">
          <div className="flex gap-2">
            <Button onClick={() => p.play(list, {})} disabled={!list.some((x) => x.source !== 'youtube')}>▶ {t('music.playAll')}</Button>
            <Button variant="secondary" onClick={() => p.play(list, { shuffle: true })} disabled={!list.some((x) => x.source !== 'youtube')}>🔀 {t('music.shuffle')}</Button>
          </div>
          <ul className="space-y-2" aria-label={t('music.tabs.favourites')}>
            {list.map((tr) => <TrackRow key={tr.id} track={tr} onPlay={() => play(p, list, tr)} />)}
          </ul>
        </section>
      )}
    </div>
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

  if (openId) return <PlaylistDetail id={openId} onBack={() => open(null)} />;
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
        {msg && <Toast>{msg}</Toast>}
        <ErrorText error={create.error} />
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

function PlaylistDetail({ id, onBack }: { id: string; onBack(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const qc = useQueryClient();
  const pl = useQuery({ queryKey: keys.playlist(id), queryFn: () => call(api.GET('/music/playlists/{id}', { params: { path: { id } } })) });
  const [order, setOrder] = useState<Track[] | null>(null);
  const [reorder, setReorder] = useState(false);
  const [renaming, setRenaming] = useState(false);
  const [name, setName] = useState('');
  const [removed, setRemoved] = useState<{ track: Track; ids: string[] } | null>(null);
  const dragFrom = useRef<number | null>(null);
  useEffect(() => { if (pl.data) setOrder(pl.data.tracks); }, [pl.data]);
  const refresh = () => qc.invalidateQueries({ queryKey: ['music'] });

  const saveOrder = useMutation({
    mutationFn: (ids: string[]) => call(api.PUT('/music/playlists/{id}/order', { params: { path: { id } }, body: { trackIds: ids } })),
    onSettled: refresh,
  });
  const remove = useMutation({
    mutationFn: (tr: Track) => call(api.DELETE('/music/playlists/{id}/items/{trackId}', { params: { path: { id, trackId: tr.id } } })),
    onMutate: (tr) => {
      setRemoved({ track: tr, ids: (order ?? []).map((x) => x.id) });
      setOrder((o) => o?.filter((x) => x.id !== tr.id) ?? null);
    },
    onSettled: refresh,
  });
  const undo = useMutation({
    mutationFn: async () => {
      if (!removed) return;
      await call(api.POST('/music/playlists/{id}/items', { params: { path: { id } }, body: { trackId: removed.track.id } }));
      await call(api.PUT('/music/playlists/{id}/order', { params: { path: { id } }, body: { trackIds: removed.ids } }));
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
    onSuccess: () => { void refresh(); onBack(); },
  });

  if (pl.isPending || !order) return <Spinner />;
  if (pl.error) return <ErrorText error={pl.error} />;

  const move = (from: number, to: number) => {
    if (to < 0 || to >= order.length || from === to) return;
    const next = [...order];
    const [x] = next.splice(from, 1);
    next.splice(to, 0, x);
    setOrder(next);
    saveOrder.mutate(next.map((tr) => tr.id));
  };
  const hasPlayable = order.some((x) => x.source !== 'youtube');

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
          <Button onClick={() => p.play(order, { mood: pl.data.mood ?? null })} disabled={!hasPlayable}>▶ {t('music.playAll')}</Button>
          <Button variant="secondary" onClick={() => p.play(order, { shuffle: true, mood: pl.data.mood ?? null })} disabled={!hasPlayable}>🔀 {t('music.shuffle')}</Button>
          <Button variant="ghost" onClick={() => setReorder((r) => !r)} aria-pressed={reorder} disabled={order.length < 2}>{reorder ? t('music.playlist.done') : `↕ ${t('music.playlist.reorder')}`}</Button>
          <Button variant="ghost" onClick={() => { setName(pl.data.name); setRenaming(true); }}>✎ {t('music.playlist.rename')}</Button>
          <Button variant="ghost" className="!text-rose-700" onClick={() => window.confirm(t('music.playlist.confirmDelete', { name: pl.data.name })) && del.mutate()}>{t('music.playlist.delete')}</Button>
        </div>
        {removed && (
          <Toast action={<Button variant="secondary" className="!min-h-11" onClick={() => undo.mutate()}>{t('music.playlist.undo')}</Button>}>
            {t('music.playlist.removed', { title: removed.track.title })}
          </Toast>
        )}
        <ErrorText error={saveOrder.error ?? remove.error ?? rename.error ?? del.error ?? undo.error} />
        {order.length === 0 ? <p className="text-ink-500 dark:text-sand-200">{t('music.playlist.empty')}</p> : (
          <ul className="space-y-2" aria-label={pl.data.name}>
            {order.map((tr, i) => (
                <TrackRow key={tr.id} track={tr}
                  liProps={{
                    draggable: reorder,
                    onDragStart: () => { dragFrom.current = i; },
                    onDragOver: (e) => { if (reorder) e.preventDefault(); },
                    onDrop: () => { if (dragFrom.current != null) move(dragFrom.current, i); dragFrom.current = null; },
                  }} mood={pl.data.mood ?? undefined} onPlay={() => play(p, order, tr, pl.data.mood ?? null)}
                  extra={reorder ? (
                    <span className="flex">
                      <button onClick={() => move(i, i - 1)} disabled={i === 0} aria-label={t('music.playlist.up', { title: tr.title })} className={rowBtn}>↑</button>
                      <button onClick={() => move(i, i + 1)} disabled={i === order.length - 1} aria-label={t('music.playlist.down', { title: tr.title })} className={rowBtn}>↓</button>
                    </span>
                  ) : (
                    <button onClick={() => remove.mutate(tr)} aria-label={t('music.playlist.remove', { title: tr.title })} className={cx(rowBtn, 'text-ink-500')}>✕</button>
                  )} />
            ))}
          </ul>
        )}
      </Card>
    </div>
  );
}
