/**
 * Browser speech-to-text (Web Speech API) plus a live input level for the
 * waveform. Audio is processed by the browser; nothing is uploaded by MindPulse.
 */
import { useCallback, useEffect, useRef, useState } from 'react';

type Recognition = {
  lang: string;
  continuous: boolean;
  interimResults: boolean;
  start(): void;
  stop(): void;
  abort(): void;
  onresult: ((e: { resultIndex: number; results: ArrayLike<{ isFinal: boolean; 0: { transcript: string } }> }) => void) | null;
  onerror: ((e: { error: string }) => void) | null;
  onend: (() => void) | null;
};

const Ctor = () =>
  (globalThis as unknown as { SpeechRecognition?: new () => Recognition; webkitSpeechRecognition?: new () => Recognition }).SpeechRecognition ??
  (globalThis as unknown as { webkitSpeechRecognition?: new () => Recognition }).webkitSpeechRecognition;

export const speechSupported = () => !!Ctor();

export function useDictation({ lang, maxSeconds = 60, bars = 7 }: { lang: 'en' | 'bn'; maxSeconds?: number; bars?: number }) {
  const [listening, setListening] = useState(false);
  const [transcript, setTranscript] = useState('');
  const [interim, setInterim] = useState('');
  const [seconds, setSeconds] = useState(0);
  const [levels, setLevels] = useState<number[]>(() => Array(bars).fill(0.15));
  const [error, setError] = useState<string | null>(null);
  const rec = useRef<Recognition | null>(null);
  const stream = useRef<MediaStream | null>(null);
  const raf = useRef<number>(0);
  const timer = useRef<number>(0);
  const finalText = useRef('');

  const cleanup = useCallback(() => {
    cancelAnimationFrame(raf.current);
    clearInterval(timer.current);
    stream.current?.getTracks().forEach((t) => t.stop());
    stream.current = null;
    setLevels(Array(bars).fill(0.15));
  }, [bars]);

  const stop = useCallback(() => {
    rec.current?.stop();
    cleanup();
    setListening(false);
  }, [cleanup]);

  const start = useCallback(async () => {
    const C = Ctor();
    if (!C) return setError('unsupported');
    setError(null);
    setInterim('');
    finalText.current = '';
    setTranscript('');
    setSeconds(0);
    try {
      stream.current = await navigator.mediaDevices.getUserMedia({ audio: true });
    } catch {
      return setError('mic');
    }
    // Live level meter for the waveform bars.
    const ctx = new AudioContext();
    const analyser = ctx.createAnalyser();
    analyser.fftSize = 64;
    ctx.createMediaStreamSource(stream.current).connect(analyser);
    const data = new Uint8Array(analyser.frequencyBinCount);
    const tick = () => {
      analyser.getByteFrequencyData(data);
      const step = Math.floor(data.length / bars) || 1;
      setLevels(Array.from({ length: bars }, (_, i) => Math.max(0.15, Math.min(1, data[i * step] / 200))));
      raf.current = requestAnimationFrame(tick);
    };
    tick();

    const r = new C();
    r.lang = lang === 'bn' ? 'bn-BD' : 'en-US';
    r.continuous = true;
    r.interimResults = true;
    r.onresult = (e) => {
      let live = '';
      for (let i = e.resultIndex; i < e.results.length; i++) {
        const res = e.results[i];
        if (res.isFinal) finalText.current += `${res[0].transcript.trim()} `;
        else live += res[0].transcript;
      }
      setTranscript(finalText.current.trim());
      setInterim(live);
    };
    r.onerror = (e) => {
      if (e.error === 'not-allowed' || e.error === 'service-not-allowed') setError('mic');
    };
    r.onend = () => {
      setInterim('');
      setListening(false);
      cleanup();
      void ctx.close();
    };
    rec.current = r;
    r.start();
    setListening(true);
    const began = Date.now();
    timer.current = window.setInterval(() => {
      const s = Math.floor((Date.now() - began) / 1000);
      setSeconds(s);
      if (s >= maxSeconds) r.stop();
    }, 250);
  }, [bars, cleanup, lang, maxSeconds]);

  useEffect(() => () => {
    rec.current?.abort();
    cleanup();
  }, [cleanup]);

  const reset = () => {
    finalText.current = '';
    setTranscript('');
    setInterim('');
    setSeconds(0);
  };

  return { listening, transcript, interim, seconds, levels, error, start, stop, reset };
}

export const mmss = (s: number) => `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
