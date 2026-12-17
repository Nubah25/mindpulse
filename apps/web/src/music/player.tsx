/**
 * The music player: one <audio> element for the whole patient area, so music keeps playing between pages.
 * A mini-player sits above the tab bar; tapping it opens the full player (seek, shuffle, repeat, sleep
 * timer, "breathe with it"). YouTube favourites play in YouTube's own visible player, never in the queue.
 * Listening sessions are recorded (mood before, tracks played) and end with an optional "How do you feel now?".
 */
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, ApiError, tokens, type Schemas } from '../api/client';
import { useAuth } from '../auth/AuthContext';
import { AddToPlaylist } from './AddToPlaylist';
import { cx } from '../components/ui';
import { appendTracks, createQueue, current, cycleRepeat, jumpTo, next, prev, skipFailed, toggleShuffle, upNext, type Queue } from './queue';

export type Track = Schemas['MusicTrack'];
export type Mood = Schemas['MusicMood'];
export const MOODS: Mood[] = ['low', 'anxious', 'angry', 'tired', 'neutral', 'happy'];
export const MOOD_EMOJI: Record<Mood, string> = { low: '🌧️', anxious: '🌊', angry: '🔥', tired: '🌙', neutral: '☁️', happy: '☀️' };

/** After this much listening, gently ask how they feel now. */
const ASK_AFTER_S = 10 * 60;

interface PlayOptions {
  startId?: string;
  shuffle?: boolean;
  /** The mood this listening is for (starts a session); null for plain playlists. */
  mood?: Mood | null;
  fallback?: boolean;
  /** More songs for the end of the queue (search results, a category); [] when there are no more. */
  more?: () => Promise<Track[]>;
}
interface Player {
  queue: Queue<Track> | null;
  track: Track | null;
  playing: boolean;
  /** Getting the song ready (spinner on Play). */
  buffering: boolean;
  /** Stopped after 3 songs in a row couldn't play: show Retry. */
  stalled: boolean;
  time: number;
  duration: number;
  error: string | null;
  youtube: Track | null;
  play(tracks: Track[], opts?: PlayOptions): void;
  openYoutube(t: Track): void;
  closeYoutube(): void;
  toggle(): void;
  pause(): void;
  retry(): void;
  skip(): void;
  /** Jump to a position in the play order (Up next). */
  jump(pos: number): void;
  back(): void;
  seek(s: number): void;
  shuffle(): void;
  repeat(): void;
  stop(): void;
  sleepAt: number | null;
  setSleep(minutes: number | null): void;
  volume: number;
  setVolume(v: number): void;
}

const Ctx = createContext<Player | null>(null);
export const usePlayer = () => {
  const c = useContext(Ctx);
  if (!c) throw new Error('usePlayer outside PlayerProvider');
  return c;
};

export const fmt = (s: number | null | undefined) => {
  if (s == null || !Number.isFinite(s)) return '–:––';
  const m = Math.floor(s / 60);
  return `${m}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
};

/** The song's id for the music API ("audius:D7KyD"; our own tracks are "local:…"). */
export const refOf = (t: Pick<Track, 'source' | 'externalId'>) => `${t.source === 'bundled' ? 'local' : t.source}:${t.externalId}`;

/** Fails in a row before the player stops and offers Retry. */
const MAX_FAILS = 3;
/** Ask for a fresh link this long before the old one expires. */
const EXPIRY_MARGIN_MS = 15_000;
const lastKey = (userId: string) => `mindpulse.music.last.${userId}`;

interface Saved { track: Track; time: number }
function readSaved(userId: string | undefined): Saved | null {
  if (!userId) return null;
  try {
    const v = JSON.parse(localStorage.getItem(lastKey(userId)) ?? 'null') as Saved | null;
    return v && typeof v.time === 'number' && v.track?.id ? v : null;
  } catch {
    return null;
  }
}

export function PlayerProvider({ children }: { children: ReactNode }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const { me } = useAuth();
  const userId = me?.id;
  const audio = useRef<HTMLAudioElement | null>(null);
  // After a reload: the last song, paused, ready to continue (never started without a tap).
  const restored = useRef<Saved | null>(readSaved(userId));
  const [queue, setQueue] = useState<Queue<Track> | null>(() => (restored.current ? createQueue([restored.current.track]) : null));
  const [playing, setPlaying] = useState(false);
  const [buffering, setBuffering] = useState(false);
  const [stalled, setStalled] = useState(false);
  const [time, setTime] = useState(restored.current?.time ?? 0);
  const [duration, setDuration] = useState(restored.current?.track.durationSec ?? 0);
  const [error, setError] = useState<string | null>(null);
  const [youtube, setYoutube] = useState<Track | null>(null);
  const [sleepAt, setSleepAt] = useState<number | null>(null);
  const [volume, setVolumeState] = useState(1);
  const [ask, setAsk] = useState<{ id: string; mood: Mood } | null>(null);
  const failed = useRef(new Set<string>());
  const failsInRow = useRef(0);
  const loadSeq = useRef(0);
  const expiresAt = useRef<number | null>(null);
  const pendingSeek = useRef<number | null>(null);
  /** The current link already failed once mid-song and was refreshed. */
  const refreshed = useRef(false);
  const more = useRef<(() => Promise<Track[]>) | null>(null);
  const loadingMore = useRef(false);
  const session = useRef<{ id: string | null; mood: Mood; played: Set<string>; seconds: number; asked: boolean; pending?: Promise<string | null> } | null>(null);
  const lastTick = useRef<number | null>(null);
  const lastSave = useRef(0);
  /** Listening time for Recently Played: 30 s, or half of a song shorter than a minute, records it once. */
  const heard = useRef({ id: '', seconds: 0, sent: false });
  const track = queue ? current(queue) : null;
  const queueRef = useRef(queue);
  queueRef.current = queue;

  if (!audio.current && typeof Audio !== 'undefined') {
    audio.current = new Audio();
    audio.current.preload = 'auto';
  }

  // ── Listening sessions ──
  const saveSession = useCallback((ended: boolean) => {
    const s = session.current;
    if (!s) return;
    void (s.pending ?? Promise.resolve(s.id)).then((id) => {
      if (!id) return;
      void api.PATCH('/music/sessions/{id}', { params: { path: { id } }, body: { trackIds: [...s.played], seconds: Math.round(s.seconds), ended } });
    });
  }, []);
  const endSession = useCallback((askNow: boolean) => {
    const s = session.current;
    if (!s) return;
    saveSession(true);
    session.current = null;
    if (askNow && s.seconds >= 20) void (s.pending ?? Promise.resolve(s.id)).then((id) => id && setAsk({ id, mood: s.mood }));
  }, [saveSession]);

  const answer = (moodAfter: Mood | null) => {
    if (ask && moodAfter) {
      void api.PATCH('/music/sessions/{id}', { params: { path: { id: ask.id } }, body: { moodAfter } }).then(() => qc.invalidateQueries({ queryKey: ['music', 'insights'] }));
    }
    setAsk(null);
  };

  // ── Remember the last song (this person, this browser) ──
  const remember = useCallback((tr: Track | null, at: number) => {
    if (!userId || !tokens.hasSession()) return;
    try {
      if (tr) localStorage.setItem(lastKey(userId), JSON.stringify({ track: tr, time: Math.floor(at) }));
      else localStorage.removeItem(lastKey(userId));
    } catch { /* private mode */ }
  }, [userId]);

  // ── The audio link: our own files directly, provider songs through the playback endpoint (no token sent on) ──
  const linkFor = useCallback(async (tr: Track): Promise<{ url: string; expiresAt: number | null }> => {
    if (tr.source === 'bundled') return { url: tr.streamUrl!, expiresAt: null };
    const r = await call(api.POST('/music/tracks/{ref}/playback', { params: { path: { ref: refOf(tr) } } }));
    return { url: r.url, expiresAt: r.expiresAt ? Date.parse(r.expiresAt) : null };
  }, []);

  /** Near the end of the queue, ask for more songs (search results and categories keep going). */
  const topUp = useCallback((q: Queue<Track>) => {
    const fetchMore = more.current;
    if (!fetchMore || loadingMore.current || q.pos < q.order.length - 2) return;
    loadingMore.current = true;
    void fetchMore()
      .then((list) => {
        if (!list.length) more.current = null;
        setQueue((cur) => (cur ? appendTracks(cur, list) : cur));
      })
      .catch(() => { more.current = null; })
      .finally(() => { loadingMore.current = false; });
  }, []);

  // ── Audio element wiring ──
  const load = useCallback((q: Queue<Track> | null, autoplay = true, startAt = 0) => {
    const a = audio.current;
    setQueue(q);
    setError(null);
    setStalled(false);
    const seq = ++loadSeq.current;
    if (!a) return;
    if (!q) {
      a.pause();
      a.removeAttribute('src');
      a.load();
      setPlaying(false);
      setBuffering(false);
      return;
    }
    const tr = current(q);
    a.pause();
    setTime(startAt);
    setDuration(tr.durationSec ?? 0);
    setBuffering(autoplay);
    refreshed.current = false;
    if (heard.current.id !== tr.id || startAt === 0) heard.current = { id: tr.id, seconds: 0, sent: false };
    if (startAt === 0) session.current?.played.add(tr.id);
    topUp(q);
    void linkFor(tr).then(
      (link) => {
        if (seq !== loadSeq.current) return; // a newer song was picked meanwhile
        expiresAt.current = link.expiresAt;
        pendingSeek.current = startAt > 0 ? startAt : null;
        a.src = link.url;
        if (autoplay) void a.play().catch(() => { setPlaying(false); setBuffering(false); });
        else setBuffering(false);
      },
      (e: unknown) => {
        if (seq !== loadSeq.current) return;
        onFailRef.current(e);
      },
    );
  }, [linkFor, topUp]);

  /** A song that can't play: say so, move on; after 3 in a row, stop and offer Retry. */
  const onFail = useCallback((e?: unknown) => {
    const a = audio.current;
    const q = queueRef.current;
    if (!q) return;
    setBuffering(false);
    const busy = e instanceof ApiError && e.status === 429;
    const message = busy ? t('music.home.busy') : t('music.home.unavailable');
    if (busy) {
      // Too many requests: wait a moment and try the same song again.
      const seq = loadSeq.current;
      window.setTimeout(() => seq === loadSeq.current && load(q), 3000);
      setError(message);
      return;
    }
    failsInRow.current += 1;
    failed.current.add(current(q).id);
    const n = failsInRow.current >= MAX_FAILS ? null : skipFailed(q, failed.current);
    if (!n) {
      a?.pause();
      a?.removeAttribute('src');
      setPlaying(false);
      setStalled(true);
      setError(message);
      return;
    }
    load(n);
    setError(message); // after load(), which clears the previous message
  }, [load, t]);
  const onFailRef = useRef(onFail);
  onFailRef.current = onFail;

  useEffect(() => {
    const a = audio.current;
    if (!a) return;
    const onTime = () => {
      setTime(a.currentTime);
      const now = performance.now();
      const q0 = queueRef.current;
      if (q0 && lastTick.current != null && !a.paused && !heard.current.sent) {
        const tr = current(q0);
        if (heard.current.id === tr.id) {
          heard.current.seconds += Math.min(2, (now - lastTick.current) / 1000);
          const need = Number.isFinite(a.duration) && a.duration > 0 && a.duration < 60 ? a.duration / 2 : 30;
          if (heard.current.seconds >= need && tr.source !== 'youtube') {
            heard.current.sent = true;
            void call(api.POST('/music/recent', { body: { ref: refOf(tr) } }))
              .then(() => qc.invalidateQueries({ queryKey: ['music', 'recent'] }))
              .catch(() => { heard.current.sent = false; });
          }
        }
      }
      if (session.current && lastTick.current != null && !a.paused) {
        session.current.seconds += Math.min(2, (now - lastTick.current) / 1000);
        if (!session.current.asked && session.current.seconds >= ASK_AFTER_S) {
          session.current.asked = true;
          saveSession(false);
          const s = session.current;
          void (s.pending ?? Promise.resolve(s.id)).then((id) => id && setAsk({ id, mood: s.mood }));
        }
      }
      lastTick.current = now;
      if (now - lastSave.current > 5000) {
        lastSave.current = now;
        const q = queueRef.current;
        if (q) remember(current(q), a.currentTime);
      }
    };
    const onMeta = () => {
      if (Number.isFinite(a.duration)) setDuration(a.duration);
      if (pendingSeek.current != null) {
        a.currentTime = pendingSeek.current;
        pendingSeek.current = null;
      }
    };
    const onPlay = () => { setPlaying(true); lastTick.current = performance.now(); };
    const onPlaying = () => { setBuffering(false); failsInRow.current = 0; };
    const onWaiting = () => setBuffering(true);
    const onPause = () => {
      setPlaying(false);
      lastTick.current = null;
      const q = queueRef.current;
      if (q) remember(current(q), a.currentTime);
    };
    const onEnded = () => {
      const q = queueRef.current;
      if (!q) return;
      const n = next(q, true);
      if (n) return load(n);
      endSession(true);
      setPlaying(false);
    };
    const onError = () => {
      const q = queueRef.current;
      if (!q || !a.getAttribute('src')) return;
      // A link that stopped working mid-song (e.g. it expired): get a fresh one once, from the same spot.
      if (!refreshed.current && a.currentTime > 1) {
        const at = a.currentTime;
        const seq = ++loadSeq.current;
        refreshed.current = true;
        void linkFor(current(q)).then((link) => {
          if (seq !== loadSeq.current) return;
          expiresAt.current = link.expiresAt;
          pendingSeek.current = at;
          a.src = link.url;
          void a.play().catch(() => setPlaying(false));
        }, (e: unknown) => seq === loadSeq.current && onFailRef.current(e));
        return;
      }
      onFailRef.current();
    };
    a.addEventListener('timeupdate', onTime);
    a.addEventListener('loadedmetadata', onMeta);
    a.addEventListener('play', onPlay);
    a.addEventListener('playing', onPlaying);
    a.addEventListener('waiting', onWaiting);
    a.addEventListener('pause', onPause);
    a.addEventListener('ended', onEnded);
    a.addEventListener('error', onError);
    return () => {
      a.removeEventListener('timeupdate', onTime);
      a.removeEventListener('loadedmetadata', onMeta);
      a.removeEventListener('play', onPlay);
      a.removeEventListener('playing', onPlaying);
      a.removeEventListener('waiting', onWaiting);
      a.removeEventListener('pause', onPause);
      a.removeEventListener('ended', onEnded);
      a.removeEventListener('error', onError);
    };
  }, [load, endSession, saveSession, linkFor, remember, qc]);

  // Remember the current song as soon as it changes.
  useEffect(() => {
    if (track) remember(track, audio.current?.currentTime ?? 0);
  }, [track, remember]);

  // Leaving the patient area (Emergency Support, signing out): the music stops. The song stays remembered
  // (paused) for coming back; signing out forgets it (AuthContext).
  useEffect(() => () => {
    endSession(false);
    audio.current?.pause();
    audio.current?.removeAttribute('src');
  }, [endSession]);

  // ── Sleep timer: fade out over the last 30 s, then stop ──
  useEffect(() => {
    if (!sleepAt) return;
    const id = window.setInterval(() => {
      const a = audio.current;
      const left = sleepAt - Date.now();
      if (!a) return;
      if (left <= 0) {
        a.pause();
        a.volume = volume;
        setSleepAt(null);
        endSession(false);
      } else if (left < 30_000) a.volume = volume * (left / 30_000);
    }, 500);
    return () => window.clearInterval(id);
  }, [sleepAt, volume, endSession]);

  // ── Media Session: title and artwork on the lock screen / media keys ──
  useEffect(() => {
    if (!('mediaSession' in navigator) || !track) return;
    navigator.mediaSession.metadata = new MediaMetadata({ title: track.title, artist: track.artist, artwork: track.artworkUrl ? [{ src: track.artworkUrl, sizes: '200x200' }] : [] });
  }, [track]);
  useEffect(() => {
    if (!('mediaSession' in navigator) || !navigator.mediaSession.setPositionState || !duration) return;
    try {
      navigator.mediaSession.setPositionState({ duration, position: Math.min(time, duration), playbackRate: 1 });
    } catch { /* some browsers refuse while loading */ }
  }, [time, duration]);

  const player: Player = useMemo(() => ({
    queue,
    track,
    playing,
    buffering,
    stalled,
    time,
    duration,
    error,
    youtube,
    sleepAt,
    volume,
    play(tracks, opts = {}) {
      const q = createQueue(tracks, opts.startId, { shuffle: opts.shuffle });
      if (!q) return;
      failed.current = new Set();
      failsInRow.current = 0;
      more.current = opts.more ?? null;
      setYoutube(null);
      // A new list ends the previous listening session; a mood list starts a new one.
      endSession(false);
      if (opts.mood) {
        const s = { id: null as string | null, mood: opts.mood, played: new Set<string>(), seconds: 0, asked: false } as NonNullable<typeof session.current>;
        s.pending = call(api.POST('/music/sessions', { body: { mood: opts.mood, fallback: !!opts.fallback } }))
          .then((r) => (s.id = r.id))
          .catch(() => null);
        session.current = s;
      }
      load(q);
    },
    openYoutube(tr) {
      audio.current?.pause();
      setYoutube(tr);
    },
    closeYoutube: () => setYoutube(null),
    toggle() {
      const a = audio.current;
      if (!a || !queue) return;
      if (!a.paused) return a.pause();
      // Nothing loaded yet (the song remembered from before a reload, or after a stop for errors), or the
      // link has (nearly) expired during the pause: get a link and continue from the same spot.
      const stale = expiresAt.current != null && Date.now() > expiresAt.current - EXPIRY_MARGIN_MS;
      if (!a.getAttribute('src') || stale) {
        failsInRow.current = 0;
        return load(queue, true, a.getAttribute('src') ? a.currentTime : time);
      }
      void a.play().catch(() => undefined);
    },
    pause() {
      audio.current?.pause();
    },
    retry() {
      if (!queue) return;
      failed.current = new Set();
      failsInRow.current = 0;
      load(queue);
    },
    skip() {
      if (!queue) return;
      const n = next(queue, false);
      if (n) load(n);
    },
    back() {
      const a = audio.current;
      if (!queue || !a) return;
      // Previous restarts the song after 3 seconds; before that it goes back one.
      if (a.currentTime > 3) a.currentTime = 0;
      else load(prev(queue));
    },
    jump(pos) {
      if (queue) load(jumpTo(queue, pos));
    },
    seek(s) {
      const a = audio.current;
      if (!a) return;
      if (a.getAttribute('src')) a.currentTime = s;
      else setTime(s); // remembered song, not loaded yet: start from there
    },
    shuffle() {
      if (queue) setQueue(toggleShuffle(queue));
    },
    repeat() {
      if (queue) setQueue({ ...queue, repeat: cycleRepeat(queue.repeat) });
    },
    stop() {
      endSession(true);
      more.current = null;
      load(null);
      setSleepAt(null);
      remember(null, 0);
    },
    setSleep(minutes) {
      if (audio.current) audio.current.volume = volume;
      setSleepAt(minutes ? Date.now() + minutes * 60_000 : null);
    },
    setVolume(v) {
      setVolumeState(v);
      if (audio.current) audio.current.volume = v;
    },
  }), [queue, track, playing, buffering, stalled, time, duration, error, youtube, sleepAt, volume, load, endSession, remember]);

  // Media keys.
  useEffect(() => {
    if (!('mediaSession' in navigator)) return;
    const ms = navigator.mediaSession;
    ms.setActionHandler('play', () => player.toggle());
    ms.setActionHandler('pause', () => player.pause());
    ms.setActionHandler('nexttrack', () => player.skip());
    ms.setActionHandler('previoustrack', () => player.back());
    try { ms.setActionHandler('seekto', (d) => d.seekTime != null && player.seek(d.seekTime)); } catch { /* not supported */ }
  }, [player]);

  return (
    <Ctx.Provider value={player}>
      {children}
      {ask && <FeelNow mood={ask.mood} onAnswer={answer} />}
    </Ctx.Provider>
  );
}

/** "How do you feel now?" — one optional tap, after a session. */
function FeelNow({ mood, onAnswer }: { mood: Mood; onAnswer(m: Mood | null): void }) {
  const { t } = useTranslation();
  return (
    <div role="dialog" aria-labelledby="feel-now" className="fixed inset-x-3 bottom-36 z-50 mx-auto max-w-md rounded-3xl bg-white p-5 shadow-xl ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700 md:bottom-28">
      <p id="feel-now" className="font-semibold">{t('music.feelNow.title')}</p>
      <p className="text-sm text-ink-500 dark:text-sand-200">{t('music.feelNow.before', { mood: t(`music.moods.${mood}`) })}</p>
      <div className="mt-3 grid grid-cols-3 gap-2">
        {MOODS.map((m) => (
          <button key={m} onClick={() => onAnswer(m)} className="flex min-h-12 flex-col items-center justify-center rounded-2xl bg-sage-50 px-2 py-1 text-sm hover:bg-sage-100 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:bg-ink-950">
            <span aria-hidden>{MOOD_EMOJI[m]}</span>
            {t(`music.moods.${m}`)}
          </button>
        ))}
      </div>
      <button onClick={() => onAnswer(null)} className="mt-2 min-h-11 w-full rounded-xl text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950">{t('music.feelNow.skip')}</button>
    </div>
  );
}

/** Cover art, or a soft tile whose colour follows the track's energy (calm blue → warm amber). */
const ENERGY_TILE = ['bg-sky-100 dark:bg-sky-900/60', 'bg-sage-100 dark:bg-sage-900', 'bg-emerald-100 dark:bg-emerald-900/60', 'bg-amber-100 dark:bg-amber-900/50', 'bg-orange-100 dark:bg-orange-900/50'];
/** The large cover for the full player (Audius and Jamendo offer bigger sizes of the same image). */
export const largeArt = (url: string) => url.replace(/\/150x150\.(jpg|png|webp)/, '/480x480.$1').replace(/([?&]width=)\d+/, '$1600');

export function Artwork({ track, size = 'h-12 w-12', big }: { track: Pick<Track, 'artworkUrl' | 'energy'>; size?: string; big?: boolean }) {
  if (track.artworkUrl) {
    return <img src={big ? largeArt(track.artworkUrl) : track.artworkUrl} alt="" onError={(e) => { if (big && e.currentTarget.src !== track.artworkUrl) e.currentTarget.src = track.artworkUrl!; }} className={cx(size, 'shrink-0 rounded-xl object-cover')} />;
  }
  return <span aria-hidden className={cx(size, 'grid shrink-0 place-items-center rounded-xl', big ? 'text-7xl' : 'text-xl', ENERGY_TILE[Math.max(0, Math.min(4, track.energy))])}>🎵</span>;
}

const iconBtn = 'grid h-12 w-12 shrink-0 place-items-center rounded-full text-xl transition hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 disabled:opacity-40 dark:hover:bg-ink-900';

/** ♡ / ♥ for the playing song (the same list as Favourites), shown at once. */
function useHeart(tr: Track | null) {
  const qc = useQueryClient();
  const favs = useQuery({ queryKey: ['music', 'favourites'], queryFn: () => call(api.GET('/music/favorites')), staleTime: 60_000, enabled: !!tr });
  const on = !!tr && (favs.data ? favs.data.some((x) => x.id === tr.id) : tr.favourite);
  const m = useMutation({
    mutationFn: ({ track, add }: { track: Track; add: boolean }) => (add
      ? call(api.POST('/music/favorites', { body: { trackId: track.id } }))
      : call(api.DELETE('/music/favorites/{trackId}', { params: { path: { trackId: track.id } } }))),
    onMutate: ({ track, add }) => {
      qc.setQueryData<Track[]>(['music', 'favourites'], (d) => (d ? (add ? [{ ...track, favourite: true }, ...d.filter((x) => x.id !== track.id)] : d.filter((x) => x.id !== track.id)) : d));
      const mark = (x: Track) => (x.id === track.id ? { ...x, favourite: add } : x);
      qc.setQueriesData<{ tracks: Track[] }>({ queryKey: ['music', 'mix'] }, (d) => (d ? { ...d, tracks: d.tracks.map(mark) } : d));
    },
    onSettled: () => Promise.all([qc.invalidateQueries({ queryKey: ['music', 'favourites'] }), qc.invalidateQueries({ queryKey: ['music', 'search'] })]),
  });
  return { on, toggle: () => tr && m.mutate({ track: tr, add: !on }) };
}

function PlayButton({ big }: { big?: boolean }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const label = p.playing ? t('music.player.pause') : t('music.player.play');
  return (
    <button onClick={p.toggle} aria-label={label} aria-busy={p.buffering}
      className={big ? 'grid h-16 w-16 place-items-center rounded-full bg-sage-600 text-2xl text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300' : iconBtn}>
      {p.buffering
        ? <span aria-hidden className={cx('animate-spin rounded-full border-2 motion-reduce:animate-none', big ? 'h-7 w-7 border-white/40 border-t-white' : 'h-5 w-5 border-sage-200 border-t-sage-700')} />
        : <span aria-hidden>{p.playing ? '⏸' : '▶'}</span>}
    </button>
  );
}

/** Persistent mini-player above the phone tab bar (and docked at the bottom on wide screens). */
export function MiniPlayer() {
  const { t } = useTranslation();
  const p = usePlayer();
  const heart = useHeart(p.track);
  const [open, setOpen] = useState(false);
  if (p.youtube) return <YouTubePanel />;
  if (!p.track) return null;
  const title = p.track.title;
  return (
    <>
      <div className="fixed inset-x-0 bottom-[4.5rem] z-40 px-2 md:bottom-3 md:left-auto md:right-6 md:w-[28rem]">
        <div className="relative flex items-center gap-1 overflow-hidden rounded-2xl bg-white p-2 shadow-lg ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
          <span aria-hidden className="absolute inset-x-0 top-0 h-0.5 bg-sage-500 transition-[width] duration-200" style={{ width: `${p.duration ? (p.time / p.duration) * 100 : 0}%` }} />
          <button onClick={() => setOpen(true)} className="flex min-h-12 min-w-0 flex-1 items-center gap-3 rounded-xl text-left focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
            <Artwork track={p.track} />
            <span className="sr-only">{t('music.player.open')}: </span>
            <span className="min-w-0">
              <span className="block truncate font-medium">{title}</span>
              <span className="block truncate text-sm text-ink-500 dark:text-sand-200">{p.error ?? p.track.artist}</span>
            </span>
          </button>
          {p.stalled ? (
            <button onClick={p.retry} className="min-h-12 rounded-xl px-3 text-sm font-medium text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-950">{t('music.home.retry')}</button>
          ) : <PlayButton />}
          <button onClick={p.skip} aria-label={t('music.player.next')} className={cx(iconBtn, 'hidden min-[360px]:grid')} disabled={!p.queue || (p.queue.pos + 1 >= p.queue.order.length && p.queue.repeat === 'off')}>⏭</button>
          <button onClick={heart.toggle} aria-pressed={heart.on}
            aria-label={heart.on ? t('music.track.unfavourite', { title }) : t('music.track.favourite', { title })}
            className={cx(iconBtn, heart.on ? 'text-rose-600' : 'text-ink-500')}>{heart.on ? '♥' : '♡'}</button>
        </div>
      </div>
      {open && <FullPlayer onClose={() => setOpen(false)} />}
    </>
  );
}

function FullPlayer({ onClose }: { onClose(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const heart = useHeart(p.track);
  const [breathe, setBreathe] = useState(false);
  const [panel, setPanel] = useState<'queue' | 'add' | 'more' | null>(null);
  const [copied, setCopied] = useState(false);
  const closeRef = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    closeRef.current?.focus();
    const esc = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', esc);
    return () => window.removeEventListener('keydown', esc);
  }, [onClose]);
  useEffect(() => setCopied(false), [p.track?.id]);
  if (!p.track || !p.queue) return null;
  const tr = p.track;
  const sleepLeft = p.sleepAt ? Math.max(0, Math.round((p.sleepAt - Date.now()) / 60_000)) : null;
  const coming = upNext(p.queue);
  const chip = (on: boolean) => cx('min-h-12 rounded-2xl px-4 text-sm ring-1 ring-sand-200 transition-colors duration-200 dark:ring-ink-700', on ? 'bg-sage-600 text-white ring-sage-600' : 'bg-white hover:bg-sage-50 dark:bg-ink-900 dark:hover:bg-ink-950');
  const copy = async () => {
    if (!tr.pageUrl) return;
    try { await navigator.clipboard.writeText(tr.pageUrl); setCopied(true); } catch { /* no clipboard */ }
  };
  return (
    <div role="dialog" aria-modal="true" aria-label={t('music.player.title')} className="fixed inset-0 z-50 overflow-y-auto bg-sand-50/95 backdrop-blur dark:bg-ink-950/95">
      <div className="mx-auto flex min-h-full max-w-md flex-col gap-5 p-6">
        <div className="flex items-center justify-between">
          <button ref={closeRef} onClick={onClose} className="min-h-12 rounded-xl px-3 text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:text-sage-200 dark:hover:bg-ink-900">⌄ {t('common.close')}</button>
          <button onClick={() => { p.stop(); onClose(); }} className="min-h-12 rounded-xl px-3 text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-900">{t('music.player.stop')}</button>
        </div>
        <div className="relative mx-auto grid aspect-square w-full max-w-xs place-items-center">
          {breathe ? (
            <div className="grid h-full w-full place-items-center" aria-live="polite">
              <span aria-hidden className="breathe-circle block h-1/2 w-1/2 rounded-full bg-sage-300/70 dark:bg-sage-700/70" />
              <span className="absolute text-lg font-medium text-sage-900 dark:text-sage-50">{t('music.player.breatheHint')}</span>
            </div>
          ) : (
            <Artwork track={tr} size="h-full w-full !rounded-3xl" big />
          )}
        </div>
        <div className="flex items-start gap-2">
          <div className="min-w-0 flex-1">
            <h2 className="text-2xl font-semibold">{tr.title}</h2>
            <p className="text-ink-500 dark:text-sand-200">{tr.artist}</p>
          </div>
          <button onClick={heart.toggle} aria-pressed={heart.on}
            aria-label={heart.on ? t('music.track.unfavourite', { title: tr.title }) : t('music.track.favourite', { title: tr.title })}
            className={cx(iconBtn, 'text-2xl', heart.on ? 'text-rose-600' : 'text-ink-500')}>{heart.on ? '♥' : '♡'}</button>
        </div>
        {p.error && (
          <div role="status" className="flex flex-wrap items-center gap-3 text-sm text-rose-700 dark:text-rose-200">
            <span>{p.error}</span>
            {p.stalled && <button onClick={p.retry} className="min-h-11 rounded-xl px-3 font-medium text-sage-700 ring-1 ring-sage-300 dark:text-sage-200">{t('music.home.retry')}</button>}
          </div>
        )}
        <div>
          <input type="range" min={0} max={Math.max(1, Math.round(p.duration))} value={Math.round(p.time)} onChange={(e) => p.seek(Number(e.target.value))}
            aria-label={t('music.player.seek')} aria-valuetext={`${fmt(p.time)} / ${fmt(p.duration)}`} className="w-full accent-sage-600" />
          <div className="flex justify-between text-sm text-ink-500"><span>{fmt(p.time)}</span><span>{fmt(p.duration)}</span></div>
        </div>
        <div className="flex items-center justify-between">
          <button onClick={p.shuffle} aria-pressed={p.queue.shuffle} aria-label={t('music.player.shuffle')} className={cx(iconBtn, p.queue.shuffle && 'bg-sage-100 dark:bg-sage-900')}>🔀</button>
          <button onClick={p.back} aria-label={t('music.player.previous')} className={iconBtn}>⏮</button>
          <PlayButton big />
          <button onClick={p.skip} aria-label={t('music.player.next')} className={iconBtn}>⏭</button>
          <button onClick={p.repeat} aria-label={t(`music.player.repeat_${p.queue.repeat}`)} aria-pressed={p.queue.repeat !== 'off'} className={cx(iconBtn, p.queue.repeat !== 'off' && 'bg-sage-100 dark:bg-sage-900')}>{p.queue.repeat === 'one' ? '🔂' : '🔁'}</button>
        </div>
        <label className="flex items-center gap-3 text-sm">
          <span aria-hidden>🔈</span>
          <span className="sr-only">{t('music.player.volume')}</span>
          <input type="range" min={0} max={1} step={0.05} value={p.volume} onChange={(e) => p.setVolume(Number(e.target.value))} className="flex-1 accent-sage-600" />
        </label>
        <div className="flex flex-wrap gap-2">
          <button onClick={() => setPanel(panel === 'queue' ? null : 'queue')} aria-expanded={panel === 'queue'} className={chip(panel === 'queue')}>☰ {t('music.player.upNext')}</button>
          <button onClick={() => setPanel(panel === 'add' ? null : 'add')} aria-expanded={panel === 'add'} className={chip(panel === 'add')}>＋ {t('music.addToPlaylist')}</button>
          <button onClick={() => setPanel(panel === 'more' ? null : 'more')} aria-expanded={panel === 'more'} aria-label={t('music.track.more', { title: tr.title })} className={chip(panel === 'more')}>⋯</button>
          <label className="flex min-h-12 items-center gap-2 rounded-2xl bg-white px-3 text-sm ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
            🌙 {t('music.player.sleep')}
            <select value={p.sleepAt ? 'on' : ''} onChange={(e) => p.setSleep(e.target.value ? Number(e.target.value) : null)} className="min-h-10 rounded-lg bg-transparent">
              <option value="">{sleepLeft != null ? t('music.player.sleepLeft', { n: sleepLeft }) : t('music.player.sleepOff')}</option>
              {p.sleepAt && <option value="on" hidden>{t('music.player.sleepLeft', { n: sleepLeft })}</option>}
              {[15, 30, 60].map((m) => <option key={m} value={m}>{t('music.player.minutes', { n: m })}</option>)}
            </select>
          </label>
          <button onClick={() => setBreathe((b) => !b)} aria-pressed={breathe} className={chip(breathe)}>🫧 {t('music.player.breathe')}</button>
        </div>
        {panel === 'queue' && (
          <section aria-label={t('music.player.upNext')} className="rounded-3xl bg-white p-3 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
            {coming.length === 0 ? <p className="p-2 text-sm text-ink-500 dark:text-sand-200">{t('music.player.queueEnd')}</p> : (
              <ol className="space-y-1">
                {coming.map(({ pos, track: x }) => (
                  <li key={`${pos}-${x.id}`}>
                    <button onClick={() => p.jump(pos)} className="flex min-h-12 w-full items-center gap-3 rounded-2xl px-2 text-left hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-950">
                      <Artwork track={x} size="h-10 w-10" />
                      <span className="sr-only">{t('music.track.play', { title: x.title })}: </span>
                      <span className="min-w-0"><span className="block truncate text-sm font-medium">{x.title}</span><span className="block truncate text-xs text-ink-500 dark:text-sand-200">{x.artist}</span></span>
                    </button>
                  </li>
                ))}
              </ol>
            )}
          </section>
        )}
        {panel === 'add' && <div className="rounded-3xl bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700"><AddToPlaylist track={tr} onDone={() => setPanel(null)} /></div>}
        {panel === 'more' && (
          <div className="flex flex-wrap gap-2">
            {tr.pageUrl && <a href={tr.pageUrl} target="_blank" rel="noreferrer" className="inline-flex min-h-12 items-center rounded-2xl bg-white px-4 text-sm ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">{t('music.sourceLink')}</a>}
            {tr.pageUrl && <button onClick={copy} className={chip(false)}>{copied ? t('music.home.copied') : t('music.home.share')}</button>}
          </div>
        )}
        <p className="text-xs text-ink-500 dark:text-sand-200">
          {t('music.source', { source: t(`music.sources.${tr.source}`) })}{tr.licence ? ` · ${tr.licence}` : ''}
          {tr.pageUrl && <> · <a href={tr.pageUrl} target="_blank" rel="noreferrer" className="underline">{t('music.sourceLink')}</a></>}
        </p>
      </div>
    </div>
  );
}

/** YouTube's own player, visible — as YouTube's terms require (no audio-only or background playback). */
function YouTubePanel() {
  const { t } = useTranslation();
  const p = usePlayer();
  const yt = p.youtube!;
  return (
    <div className="fixed inset-x-0 bottom-[4.5rem] z-40 px-2 md:bottom-3 md:left-auto md:right-6 md:w-[26rem]">
      <div className="overflow-hidden rounded-2xl bg-white shadow-lg ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
        <div className="flex items-center gap-2 p-2">
          <span className="min-w-0 flex-1">
            <span className="block truncate font-medium">{yt.title}</span>
            <span className="block truncate text-xs text-ink-500">{t('music.playsOnYoutube')}</span>
          </span>
          <button onClick={p.closeYoutube} aria-label={t('common.close')} className={iconBtn}>✕</button>
        </div>
        <iframe
          title={yt.title}
          src={`https://www.youtube-nocookie.com/embed/${encodeURIComponent(yt.externalId)}?autoplay=1&rel=0`}
          allow="autoplay; encrypted-media; picture-in-picture"
          allowFullScreen
          className="aspect-video w-full"
        />
      </div>
    </div>
  );
}
