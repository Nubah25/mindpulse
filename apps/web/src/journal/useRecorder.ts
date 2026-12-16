/**
 * Records one voice note with MediaRecorder, in the best format the browser has (pickMime), with the voice left
 * natural: no echo cancellation, noise suppression or automatic gain where the browser allows it. The level meter
 * is driven by the real microphone. The microphone is always released when recording ends or the screen closes.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { downsamplePeaks, pickMime } from './voice';

export type RecState = 'idle' | 'asking' | 'recording' | 'paused' | 'stopped';
export type RecError = 'denied' | 'unsupported' | 'nomic' | 'failed';
export interface Recording {
  blob: Blob;
  mime: string;
  durationMs: number;
  recordedAt: string;
  waveform: number[];
}

/** A level below this for the first few seconds means we can barely hear the patient. */
const QUIET_LEVEL = 0.03;
const QUIET_AFTER_MS = 3000;

export const recordingSupported = () =>
  typeof window !== 'undefined' && typeof window.MediaRecorder !== 'undefined' && !!navigator.mediaDevices?.getUserMedia;

export function useRecorder({ maxSeconds }: { maxSeconds: number }) {
  const [state, setState] = useState<RecState>('idle');
  const [error, setError] = useState<RecError | null>(null);
  const [elapsedMs, setElapsed] = useState(0);
  const [level, setLevel] = useState(0);
  const [bars, setBars] = useState<number[]>([]);
  const [quiet, setQuiet] = useState(false);
  const [hitLimit, setHitLimit] = useState(false);
  const [recording, setRecording] = useState<Recording | null>(null);

  const r = useRef<{
    stream?: MediaStream;
    rec?: MediaRecorder;
    ctx?: AudioContext;
    raf?: number;
    chunks: Blob[];
    levels: number[];
    loudest: number;
    startedAt: number; // performance.now() when the current run started
    banked: number; // ms recorded before the last pause
    recordedAt: string;
    cancelled: boolean;
  }>({ chunks: [], levels: [], loudest: 0, startedAt: 0, banked: 0, recordedAt: '', cancelled: false });

  const elapsedNow = () => (r.current.rec?.state === 'recording' ? r.current.banked + performance.now() - r.current.startedAt : r.current.banked);

  const release = useCallback(() => {
    const c = r.current;
    if (c.raf) cancelAnimationFrame(c.raf);
    c.raf = undefined;
    c.stream?.getTracks().forEach((t) => t.stop()); // turns the browser's mic indicator off
    c.stream = undefined;
    void c.ctx?.close().catch(() => undefined);
    c.ctx = undefined;
  }, []);

  useEffect(() => () => {
    r.current.cancelled = true;
    if (r.current.rec && r.current.rec.state !== 'inactive') r.current.rec.stop();
    release();
  }, [release]);

  const stop = useCallback(() => {
    const rec = r.current.rec;
    if (!rec || rec.state === 'inactive') return;
    r.current.banked = elapsedNow();
    rec.stop(); // onstop builds the recording
  }, []);

  const start = useCallback(async () => {
    setError(null);
    setQuiet(false);
    setHitLimit(false);
    setRecording(null);
    setElapsed(0);
    setBars([]);
    if (!recordingSupported()) return setError('unsupported');
    setState('asking');
    let stream: MediaStream;
    try {
      stream = await navigator.mediaDevices.getUserMedia({
        audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: false, channelCount: 1 },
      });
    } catch (e) {
      const name = (e as DOMException)?.name;
      setState('idle');
      return setError(name === 'NotAllowedError' || name === 'SecurityError' ? 'denied' : name === 'NotFoundError' ? 'nomic' : 'failed');
    }
    const mime = pickMime((t) => MediaRecorder.isTypeSupported(t));
    let rec: MediaRecorder;
    try {
      rec = mime ? new MediaRecorder(stream, { mimeType: mime }) : new MediaRecorder(stream);
    } catch {
      stream.getTracks().forEach((t) => t.stop());
      setState('idle');
      return setError('unsupported');
    }
    const c = r.current;
    Object.assign(c, { stream, rec, chunks: [], levels: [], loudest: 0, banked: 0, startedAt: performance.now(), recordedAt: new Date().toISOString(), cancelled: false });

    rec.ondataavailable = (ev) => ev.data.size && c.chunks.push(ev.data);
    rec.onstop = () => {
      release();
      if (c.cancelled) {
        c.chunks = [];
        return;
      }
      const type = rec.mimeType || c.chunks[0]?.type || mime || 'audio/webm';
      const blob = new Blob(c.chunks, { type });
      c.chunks = [];
      setRecording({ blob, mime: type.split(';')[0], durationMs: Math.round(c.banked), recordedAt: c.recordedAt, waveform: downsamplePeaks(c.levels) });
      setElapsed(c.banked);
      setLevel(0);
      setState('stopped');
    };

    // The level meter: the real microphone, through an analyser (never recorded or sent anywhere).
    try {
      const ctx = new AudioContext();
      const analyser = ctx.createAnalyser();
      analyser.fftSize = 1024;
      ctx.createMediaStreamSource(stream).connect(analyser);
      c.ctx = ctx;
      const buf = new Uint8Array(analyser.fftSize);
      let lastBar = 0;
      const tick = () => {
        analyser.getByteTimeDomainData(buf);
        let sum = 0;
        for (const v of buf) sum += ((v - 128) / 128) ** 2;
        const lv = Math.min(1, Math.sqrt(sum / buf.length) * 4);
        const ms = elapsedNow();
        if (rec.state === 'recording') {
          setLevel(lv);
          c.loudest = Math.max(c.loudest, lv);
          if (ms - lastBar >= 100) {
            lastBar = ms;
            c.levels.push(lv);
            setBars((b) => [...b.slice(-39), lv]);
          }
          if (ms >= QUIET_AFTER_MS) setQuiet(c.loudest < QUIET_LEVEL);
        }
        setElapsed(ms);
        if (ms >= maxSeconds * 1000 && rec.state !== 'inactive') {
          setHitLimit(true);
          stop();
          return;
        }
        c.raf = requestAnimationFrame(tick);
      };
      c.raf = requestAnimationFrame(tick);
    } catch {
      /* no meter, recording still works; a timer keeps the limit */
      const iv = window.setInterval(() => {
        const ms = elapsedNow();
        setElapsed(ms);
        if (ms >= maxSeconds * 1000 || rec.state === 'inactive') {
          window.clearInterval(iv);
          if (rec.state !== 'inactive') {
            setHitLimit(true);
            stop();
          }
        }
      }, 200);
    }

    rec.start(250);
    setState('recording');
  }, [maxSeconds, release, stop]);

  const pause = useCallback(() => {
    const rec = r.current.rec;
    if (rec?.state !== 'recording') return;
    r.current.banked = elapsedNow();
    rec.pause();
    setLevel(0);
    setState('paused');
  }, []);

  const resume = useCallback(() => {
    const rec = r.current.rec;
    if (rec?.state !== 'paused') return;
    r.current.startedAt = performance.now();
    rec.resume();
    setState('recording');
  }, []);

  /** Throws the recording away and releases the microphone. */
  const cancel = useCallback(() => {
    r.current.cancelled = true;
    if (r.current.rec && r.current.rec.state !== 'inactive') r.current.rec.stop();
    release();
    setRecording(null);
    setElapsed(0);
    setLevel(0);
    setBars([]);
    setQuiet(false);
    setState('idle');
  }, [release]);

  return { state, error, elapsedMs, level, bars, quiet, hitLimit, recording, start, pause, resume, stop, cancel, reset: cancel };
}
