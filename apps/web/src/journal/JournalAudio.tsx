/**
 * Playback for voice notes: one shared <audio> element for the whole Journal.
 *
 * - The link is fetched when the patient presses play (never for every card), and it is private and short-lived.
 *   If it expires during playback or a pause, a fresh one is fetched and playback continues from the same place.
 * - Only one recording plays at a time, and starting one pauses Music (which resumes only if the patient chooses).
 * - Browser recordings can report no duration (Infinity/NaN/0): the saved duration is used instead.
 * - Leaving the Journal (or signing out, which leaves it) stops playback and releases the element.
 */
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { api, call } from '../api/client';
import { usePlayer } from '../music/player';

export interface Playable {
  id: string;
  durationMs?: number | null;
}

interface State {
  id: string | null;
  playing: boolean;
  loading: boolean;
  error: string | null;
  /** Seconds. */
  position: number;
  duration: number;
  rate: number;
}

interface JournalAudio extends State {
  toggle(e: Playable): void;
  play(e: Playable): Promise<void>;
  pause(): void;
  seek(seconds: number): void;
  skip(seconds: number): void;
  setRate(r: number): void;
  stop(): void;
}

export const RATES = [1, 1.25, 1.5] as const;
const Ctx = createContext<JournalAudio | null>(null);

export const useJournalAudio = () => {
  const c = useContext(Ctx);
  if (!c) throw new Error('useJournalAudio outside JournalAudioProvider');
  return c;
};

/** A link is renewed this long before it runs out, so a long pause never resumes on a dead link. */
const RENEW_MS = 30_000;

export function JournalAudioProvider({ children }: { children: ReactNode }) {
  const music = usePlayer();
  const musicRef = useRef(music);
  musicRef.current = music;
  const el = useRef<HTMLAudioElement | null>(null);
  const link = useRef<{ id: string; url: string; expiresAt: number } | null>(null);
  const savedDuration = useRef(0);
  const retried = useRef(false);
  /** Each start() gets a number, so a late failure of an earlier attempt can't overwrite a newer one. */
  const attempt = useRef(0);
  const [s, setS] = useState<State>({ id: null, playing: false, loading: false, error: null, position: 0, duration: 0, rate: 1 });

  const audio = () => {
    if (!el.current) {
      const a = new Audio();
      a.preload = 'metadata';
      el.current = a;
    }
    return el.current;
  };

  const knownDuration = (a: HTMLAudioElement) => (Number.isFinite(a.duration) && a.duration > 0 ? a.duration : savedDuration.current);

  const fetchLink = useCallback(async (id: string) => {
    const r = await call(api.GET('/journal/{id}/audio-url', { params: { path: { id }, query: { variant: 'playback' } } }));
    link.current = { id, url: r.url, expiresAt: new Date(r.expiresAt).getTime() };
    return link.current;
  }, []);

  /** Loads a (fresh, if needed) link into the element and plays from `from` seconds. */
  const start = useCallback(
    async (e: Playable, from: number, keepRate: boolean) => {
      const a = audio();
      const mine = ++attempt.current;
      setS((p) => ({ ...p, id: e.id, loading: true, error: null, position: from, rate: keepRate ? p.rate : 1 }));
      if (musicRef.current.playing) musicRef.current.toggle();
      savedDuration.current = (e.durationMs ?? 0) / 1000;
      try {
        let l = link.current;
        if (!l || l.id !== e.id || l.expiresAt - Date.now() < RENEW_MS) l = await fetchLink(e.id);
        if (a.src !== l.url || a.error) {
          a.src = l.url;
          a.load();
        }
        if (!keepRate) a.playbackRate = 1; // a new recording always starts at 1×
        if (from > 0) {
          await new Promise<void>((resolve) => {
            if (a.readyState >= 1) return resolve();
            a.addEventListener('loadedmetadata', () => resolve(), { once: true });
            a.addEventListener('error', () => resolve(), { once: true });
          });
          a.currentTime = from;
        }
        await a.play();
        retried.current = false;
      } catch (err) {
        if (mine !== attempt.current || (err as Error)?.name === 'AbortError') return;
        const msg = (err as Error)?.name === 'NotAllowedError' ? 'blocked' : (err as Error)?.message || 'failed';
        setS((p) => ({ ...p, loading: false, playing: false, error: msg }));
      }
    },
    [fetchLink],
  );

  useEffect(() => {
    const a = audio();
    const sync = () =>
      setS((p) => ({ ...p, playing: !a.paused, position: a.currentTime, duration: knownDuration(a) }));
    const onPlaying = () => setS((p) => ({ ...p, loading: false, playing: true, error: null }));
    const onWaiting = () => setS((p) => ({ ...p, loading: true }));
    const onEnded = () => setS((p) => ({ ...p, playing: false, position: 0 }));
    const onError = () => {
      // Most often an expired link: get a new one once and carry on from the same place.
      const id = link.current?.id;
      if (id && !retried.current) {
        retried.current = true;
        link.current = null;
        void start({ id, durationMs: savedDuration.current * 1000 }, a.currentTime || 0, true);
        return;
      }
      setS((p) => ({ ...p, loading: false, playing: false, error: 'failed' }));
    };
    a.addEventListener('timeupdate', sync);
    a.addEventListener('durationchange', sync);
    a.addEventListener('loadedmetadata', sync);
    a.addEventListener('play', sync);
    a.addEventListener('pause', sync);
    a.addEventListener('playing', onPlaying);
    a.addEventListener('waiting', onWaiting);
    a.addEventListener('ended', onEnded);
    a.addEventListener('error', onError);
    return () => {
      a.removeEventListener('timeupdate', sync);
      a.removeEventListener('durationchange', sync);
      a.removeEventListener('loadedmetadata', sync);
      a.removeEventListener('play', sync);
      a.removeEventListener('pause', sync);
      a.removeEventListener('playing', onPlaying);
      a.removeEventListener('waiting', onWaiting);
      a.removeEventListener('ended', onEnded);
      a.removeEventListener('error', onError);
      // Leaving the Journal: stop and let go of the recording.
      a.pause();
      a.removeAttribute('src');
      a.load();
      link.current = null;
    };
  }, [start]);

  const value = useMemo<JournalAudio>(() => {
    const a = () => audio();
    return {
      ...s,
      play: (e) => start(e, s.id === e.id ? a().currentTime : 0, s.id === e.id),
      toggle: (e) => {
        if (s.id === e.id && !a().paused) return a().pause();
        void start(e, s.id === e.id ? a().currentTime : 0, s.id === e.id);
      },
      pause: () => a().pause(),
      seek: (sec) => {
        const d = knownDuration(a());
        const t = Math.max(0, d ? Math.min(d, sec) : sec);
        a().currentTime = t;
        setS((p) => ({ ...p, position: t }));
      },
      skip: (sec) => {
        const d = knownDuration(a());
        const t = Math.max(0, d ? Math.min(d, a().currentTime + sec) : a().currentTime + sec);
        a().currentTime = t;
        setS((p) => ({ ...p, position: t }));
      },
      setRate: (r) => {
        a().playbackRate = r;
        setS((p) => ({ ...p, rate: r }));
      },
      stop: () => {
        a().pause();
        a().removeAttribute('src');
        link.current = null;
        setS({ id: null, playing: false, loading: false, error: null, position: 0, duration: 0, rate: 1 });
      },
    };
  }, [s, start]);

  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}
