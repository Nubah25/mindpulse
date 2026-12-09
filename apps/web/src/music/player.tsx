/**
 * The music player: one <audio> element for the whole patient area, so music keeps playing between pages.
 * A mini-player sits above the tab bar; tapping it opens the full player (seek, shuffle, repeat, sleep
 * timer, "breathe with it"). YouTube favourites play in YouTube's own visible player, never in the queue.
 * Listening sessions are recorded (mood before, tracks played) and end with an optional "How do you feel now?".
 */
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../api/client';
import { cx } from '../components/ui';
import { createQueue, current, cycleRepeat, next, prev, skipFailed, toggleShuffle, type Queue } from './queue';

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
}
interface Player {
  queue: Queue<Track> | null;
  track: Track | null;
  playing: boolean;
  time: number;
  duration: number;
  error: string | null;
  youtube: Track | null;
  play(tracks: Track[], opts?: PlayOptions): void;
  openYoutube(t: Track): void;
  closeYoutube(): void;
  toggle(): void;
  skip(): void;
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

export function PlayerProvider({ children }: { children: ReactNode }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const audio = useRef<HTMLAudioElement | null>(null);
  const [queue, setQueue] = useState<Queue<Track> | null>(null);
  const [playing, setPlaying] = useState(false);
  const [time, setTime] = useState(0);
  const [duration, setDuration] = useState(0);
  const [error, setError] = useState<string | null>(null);
  const [youtube, setYoutube] = useState<Track | null>(null);
  const [sleepAt, setSleepAt] = useState<number | null>(null);
  const [volume, setVolumeState] = useState(1);
  const [ask, setAsk] = useState<{ id: string; mood: Mood } | null>(null);
  const failed = useRef(new Set<string>());
  const session = useRef<{ id: string | null; mood: Mood; played: Set<string>; seconds: number; asked: boolean; pending?: Promise<string | null> } | null>(null);
  const lastTick = useRef<number | null>(null);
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

  // ── Audio element wiring ──
  const load = useCallback((q: Queue<Track> | null, autoplay = true) => {
    const a = audio.current;
    setQueue(q);
    setError(null);
    if (!a) return;
    if (!q) {
      a.pause();
      a.removeAttribute('src');
      a.load();
      setPlaying(false);
      return;
    }
    const tr = current(q);
    a.src = tr.streamUrl!;
    a.currentTime = 0;
    setTime(0);
    setDuration(tr.durationSec ?? 0);
    if (autoplay) void a.play().catch(() => setPlaying(false));
    session.current?.played.add(tr.id);
  }, []);

  useEffect(() => {
    const a = audio.current;
    if (!a) return;
    const onTime = () => {
      setTime(a.currentTime);
      const now = performance.now();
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
    };
    const onMeta = () => Number.isFinite(a.duration) && setDuration(a.duration);
    const onPlay = () => { setPlaying(true); lastTick.current = performance.now(); };
    const onPause = () => { setPlaying(false); lastTick.current = null; };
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
      failed.current.add(current(q).id);
      const n = skipFailed(q, failed.current);
      load(n);
      setError(t('music.player.cantPlay')); // after load(), which clears the previous error
    };
    a.addEventListener('timeupdate', onTime);
    a.addEventListener('loadedmetadata', onMeta);
    a.addEventListener('play', onPlay);
    a.addEventListener('pause', onPause);
    a.addEventListener('ended', onEnded);
    a.addEventListener('error', onError);
    return () => {
      a.removeEventListener('timeupdate', onTime);
      a.removeEventListener('loadedmetadata', onMeta);
      a.removeEventListener('play', onPlay);
      a.removeEventListener('pause', onPause);
      a.removeEventListener('ended', onEnded);
      a.removeEventListener('error', onError);
    };
  }, [load, endSession, saveSession, t]);

  // Stop everything (and save the session) when the patient area unmounts, e.g. on sign-out.
  useEffect(() => () => {
    endSession(false);
    audio.current?.pause();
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

  const player: Player = useMemo(() => ({
    queue,
    track,
    playing,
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
      if (a.paused) void a.play().catch(() => undefined);
      else a.pause();
    },
    skip() {
      if (!queue) return;
      const n = next(queue, false);
      if (n) load(n);
    },
    back() {
      const a = audio.current;
      if (!queue || !a) return;
      if (a.currentTime > 3) a.currentTime = 0;
      else load(prev(queue));
    },
    seek(s) {
      if (audio.current) audio.current.currentTime = s;
    },
    shuffle() {
      if (queue) setQueue(toggleShuffle(queue));
    },
    repeat() {
      if (queue) setQueue({ ...queue, repeat: cycleRepeat(queue.repeat) });
    },
    stop() {
      endSession(true);
      load(null);
      setSleepAt(null);
    },
    setSleep(minutes) {
      if (audio.current) audio.current.volume = volume;
      setSleepAt(minutes ? Date.now() + minutes * 60_000 : null);
    },
    setVolume(v) {
      setVolumeState(v);
      if (audio.current) audio.current.volume = v;
    },
  }), [queue, track, playing, time, duration, error, youtube, sleepAt, volume, load, endSession]);

  // Media keys.
  useEffect(() => {
    if (!('mediaSession' in navigator)) return;
    const ms = navigator.mediaSession;
    ms.setActionHandler('play', () => player.toggle());
    ms.setActionHandler('pause', () => player.toggle());
    ms.setActionHandler('nexttrack', () => player.skip());
    ms.setActionHandler('previoustrack', () => player.back());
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
export function Artwork({ track, size = 'h-12 w-12', big }: { track: Pick<Track, 'artworkUrl' | 'energy'>; size?: string; big?: boolean }) {
  if (track.artworkUrl) return <img src={track.artworkUrl} alt="" className={cx(size, 'shrink-0 rounded-xl object-cover')} />;
  return <span aria-hidden className={cx(size, 'grid shrink-0 place-items-center rounded-xl', big ? 'text-7xl' : 'text-xl', ENERGY_TILE[Math.max(0, Math.min(4, track.energy))])}>🎵</span>;
}

const iconBtn = 'grid h-12 w-12 shrink-0 place-items-center rounded-full text-xl transition hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 disabled:opacity-40 dark:hover:bg-ink-900';

/** Persistent mini-player above the phone tab bar (and at the bottom on wide screens). */
export function MiniPlayer() {
  const { t } = useTranslation();
  const p = usePlayer();
  const [open, setOpen] = useState(false);
  if (p.youtube) return <YouTubePanel />;
  if (!p.track) return null;
  return (
    <>
      <div className="fixed inset-x-0 bottom-[4.5rem] z-40 px-2 md:bottom-3 md:left-auto md:right-6 md:w-[26rem]">
        <div className="relative flex items-center gap-2 overflow-hidden rounded-2xl bg-white p-2 shadow-lg ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
          <span aria-hidden className="absolute inset-x-0 top-0 h-0.5 bg-sage-500" style={{ width: `${p.duration ? (p.time / p.duration) * 100 : 0}%` }} />
          <button onClick={() => setOpen(true)} className="flex min-h-12 min-w-0 flex-1 items-center gap-3 rounded-xl text-left focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
            <Artwork track={p.track} />
            <span className="sr-only">{t('music.player.open')}: </span>
            <span className="min-w-0">
              <span className="block truncate font-medium">{p.track.title}</span>
              <span className="block truncate text-sm text-ink-500 dark:text-sand-200">{p.error ?? p.track.artist}</span>
            </span>
          </button>
          <button onClick={p.toggle} aria-label={p.playing ? t('music.player.pause') : t('music.player.play')} className={iconBtn}>{p.playing ? '⏸' : '▶'}</button>
          <button onClick={p.skip} aria-label={t('music.player.next')} className={iconBtn} disabled={!p.queue || (p.queue.pos + 1 >= p.queue.order.length && p.queue.repeat === 'off')}>⏭</button>
        </div>
      </div>
      {open && <FullPlayer onClose={() => setOpen(false)} />}
    </>
  );
}

function FullPlayer({ onClose }: { onClose(): void }) {
  const { t } = useTranslation();
  const p = usePlayer();
  const [breathe, setBreathe] = useState(false);
  const closeRef = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    closeRef.current?.focus();
    const esc = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', esc);
    return () => window.removeEventListener('keydown', esc);
  }, [onClose]);
  if (!p.track || !p.queue) return null;
  const tr = p.track;
  const sleepLeft = p.sleepAt ? Math.max(0, Math.round((p.sleepAt - Date.now()) / 60_000)) : null;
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
        <div>
          <h2 className="text-2xl font-semibold">{tr.title}</h2>
          <p className="text-ink-500 dark:text-sand-200">{tr.artist}</p>
          {p.error && <p role="status" className="mt-1 text-sm text-rose-700 dark:text-rose-200">{p.error}</p>}
        </div>
        <div>
          <input type="range" min={0} max={Math.max(1, Math.round(p.duration))} value={Math.round(p.time)} onChange={(e) => p.seek(Number(e.target.value))}
            aria-label={t('music.player.seek')} aria-valuetext={`${fmt(p.time)} / ${fmt(p.duration)}`} className="w-full accent-sage-600" />
          <div className="flex justify-between text-sm text-ink-500"><span>{fmt(p.time)}</span><span>{fmt(p.duration)}</span></div>
        </div>
        <div className="flex items-center justify-between">
          <button onClick={p.shuffle} aria-pressed={p.queue.shuffle} aria-label={t('music.player.shuffle')} className={cx(iconBtn, p.queue.shuffle && 'bg-sage-100 dark:bg-sage-900')}>🔀</button>
          <button onClick={p.back} aria-label={t('music.player.previous')} className={iconBtn}>⏮</button>
          <button onClick={p.toggle} aria-label={p.playing ? t('music.player.pause') : t('music.player.play')} className="grid h-16 w-16 place-items-center rounded-full bg-sage-600 text-2xl text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">{p.playing ? '⏸' : '▶'}</button>
          <button onClick={p.skip} aria-label={t('music.player.next')} className={iconBtn}>⏭</button>
          <button onClick={p.repeat} aria-label={t(`music.player.repeat_${p.queue.repeat}`)} aria-pressed={p.queue.repeat !== 'off'} className={cx(iconBtn, p.queue.repeat !== 'off' && 'bg-sage-100 dark:bg-sage-900')}>{p.queue.repeat === 'one' ? '🔂' : '🔁'}</button>
        </div>
        <label className="flex items-center gap-3 text-sm">
          <span aria-hidden>🔈</span>
          <span className="sr-only">{t('music.player.volume')}</span>
          <input type="range" min={0} max={1} step={0.05} value={p.volume} onChange={(e) => p.setVolume(Number(e.target.value))} className="flex-1 accent-sage-600" />
        </label>
        <div className="flex flex-wrap gap-2">
          <label className="flex min-h-12 items-center gap-2 rounded-2xl bg-white px-3 text-sm ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
            🌙 {t('music.player.sleep')}
            <select value={p.sleepAt ? 'on' : ''} onChange={(e) => p.setSleep(e.target.value ? Number(e.target.value) : null)} className="min-h-10 rounded-lg bg-transparent">
              <option value="">{sleepLeft != null ? t('music.player.sleepLeft', { n: sleepLeft }) : t('music.player.sleepOff')}</option>
              {p.sleepAt && <option value="on" hidden>{t('music.player.sleepLeft', { n: sleepLeft })}</option>}
              {[15, 30, 60].map((m) => <option key={m} value={m}>{t('music.player.minutes', { n: m })}</option>)}
            </select>
          </label>
          <button onClick={() => setBreathe((b) => !b)} aria-pressed={breathe} className={cx('min-h-12 rounded-2xl px-4 text-sm ring-1 ring-sand-200 dark:ring-ink-700', breathe ? 'bg-sage-600 text-white' : 'bg-white dark:bg-ink-900')}>
            🫧 {t('music.player.breathe')}
          </button>
        </div>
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
