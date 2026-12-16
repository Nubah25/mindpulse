/**
 * Journal → Voice: record, listen back, then save (or record again, or discard).
 * The recording is kept on this device the moment Save is pressed, so it is never lost; "Saved" is shown only once
 * the server confirms it. Nothing here turns the voice into text.
 */
import { useEffect, useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useQuery } from '@tanstack/react-query';
import { api, call } from '../api/client';
import { Button, Input, cx } from '../components/ui';
import { usePlayer } from '../music/player';
import { recordingSupported, useRecorder } from './useRecorder';
import { clock, noteWhen, sha256Hex, type PendingVoiceNote } from './voice';
import { keepOnDevice, uploadPending } from './voiceQueue';

export const FACES = ['😢', '😕', '😐', '🙂', '😊'] as const;

/** The five mood faces (1 lowest – 5), as a radio group. */
export function MoodFaces({ value, onChange, label }: { value: number | null; onChange(v: number | null): void; label: string }) {
  const { t } = useTranslation();
  return (
    <fieldset>
      <legend className="mb-2 text-sm font-medium text-ink-700 dark:text-sand-200">{label}</legend>
      <div role="radiogroup" aria-label={label} className="flex gap-2">
        {FACES.map((f, i) => {
          const v = i + 1;
          const on = value === v;
          return (
            <button
              key={v}
              type="button"
              role="radio"
              aria-checked={on}
              aria-label={t(`journal.faces.${v}`)}
              title={t(`journal.faces.${v}`)}
              onClick={() => onChange(on ? null : v)}
              className={cx(
                'grid h-12 w-12 place-items-center rounded-full text-2xl transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300',
                on ? 'bg-sage-100 ring-2 ring-sage-600 dark:bg-sage-900' : 'bg-sand-100 hover:bg-sand-200 dark:bg-ink-900',
              )}
            >
              <span aria-hidden>{f}</span>
            </button>
          );
        })}
      </div>
    </fieldset>
  );
}

export function GetSupportNow() {
  const { t } = useTranslation();
  return (
    <Link
      to="/app/support"
      className="inline-flex min-h-12 items-center justify-center rounded-2xl border border-rose-200 px-4 font-semibold text-rose-700 hover:bg-rose-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-rose-200 dark:border-rose-700/40 dark:text-rose-100 dark:hover:bg-rose-700/20"
    >
      {t('nav.support')}
    </Link>
  );
}

type SaveState = { kind: 'idle' } | { kind: 'saving' } | { kind: 'saved' } | { kind: 'local' } | { kind: 'error'; message: string };

export function VoiceRecorder({
  userId,
  onSaved,
  onWriteInstead,
}: {
  userId: string;
  onSaved(res: { supportEvent?: { id: string; level: string } | null } | null): void;
  onWriteInstead(): void;
}) {
  const { t, i18n } = useTranslation();
  const settings = useQuery({ queryKey: ['journal-settings'], queryFn: () => call(api.GET('/journal/settings')), staleTime: 60 * 60_000 });
  const maxSeconds = settings.data?.maxSeconds ?? 60;
  const rec = useRecorder({ maxSeconds });
  const music = usePlayer();
  const [title, setTitle] = useState('');
  const [mood, setMood] = useState<number | null>(null);
  const [save, setSave] = useState<SaveState>({ kind: 'idle' });
  const [confirm, setConfirm] = useState<null | 'cancel' | 'discard'>(null);
  const liveRef = useRef<HTMLParagraphElement>(null);

  const url = useMemo(() => (rec.recording ? URL.createObjectURL(rec.recording.blob) : null), [rec.recording]);
  useEffect(() => () => {
    if (url) URL.revokeObjectURL(url);
  }, [url]);

  const begin = () => {
    if (music.playing) music.toggle(); // the mic would pick the music up; it resumes only if the patient chooses
    setSave({ kind: 'idle' });
    setTitle('');
    setMood(null);
    void rec.start();
  };

  const remaining = maxSeconds * 1000 - rec.elapsedMs;
  const recordingNow = rec.state === 'recording' || rec.state === 'paused';
  const defaultTitle = rec.recording ? t('journal.review.defaultTitle', { when: noteWhen(new Date(rec.recording.recordedAt), i18n.language) }) : '';

  async function doSave() {
    const r = rec.recording;
    if (!r) return;
    setSave({ kind: 'saving' });
    const note: PendingVoiceNote = {
      clientEntryId: crypto.randomUUID(),
      userId,
      blob: r.blob,
      mime: r.mime,
      durationMs: r.durationMs,
      recordedAt: r.recordedAt,
      sha256: await sha256Hex(await r.blob.arrayBuffer()),
      title: title.trim() || undefined,
      mood: mood ?? undefined,
      waveform: r.waveform,
      attempts: 0,
      nextAt: Date.now(),
    };
    try {
      await keepOnDevice(note); // safe on this device before anything else
    } catch {
      /* private mode or storage full: upload straight away; if that fails too, the patient is told */
    }
    const out = await uploadPending(note);
    if (out.status === 'saved') {
      setSave({ kind: 'saved' });
      rec.reset();
      onSaved(out.body);
    } else if (out.status === 'waiting') {
      setSave({ kind: 'local' });
      rec.reset();
      onSaved(null);
    } else {
      setSave({ kind: 'error', message: out.message });
    }
  }

  if (!recordingSupported()) {
    return (
      <div className="space-y-3">
        <p role="alert" className="rounded-2xl bg-sand-100 px-4 py-3 text-ink-700 dark:bg-ink-900 dark:text-sand-200">{t('journal.rec.unsupported')}</p>
        <Button variant="secondary" onClick={onWriteInstead}>{t('journal.rec.writeInstead')}</Button>
      </div>
    );
  }

  return (
    <section className="space-y-4" aria-labelledby="voice-heading">
      <h2 id="voice-heading" className="sr-only">{t('journal.voice')}</h2>
      <p className="text-sm text-ink-500 dark:text-sand-200">{t('journal.rec.privacy')}</p>

      {rec.state !== 'stopped' && (
        <div className="flex flex-col items-center gap-4 py-2">
          {!recordingNow && <p className="text-center text-sm text-ink-500 dark:text-sand-200">{t('journal.rec.why')}</p>}
          <div className="flex items-center gap-2" aria-live="polite">
            {rec.state === 'recording' && <span aria-hidden className="h-3 w-3 animate-pulse rounded-full bg-rose-600 motion-reduce:animate-none" />}
            {rec.state === 'paused' && <span aria-hidden>⏸</span>}
            <span className="font-semibold">{rec.state === 'recording' ? t('journal.rec.recording') : rec.state === 'paused' ? t('journal.rec.paused') : ''}</span>
          </div>

          {!recordingNow ? (
            <button
              type="button"
              onClick={begin}
              disabled={rec.state === 'asking'}
              aria-label={t('journal.rec.start')}
              className="grid h-28 w-28 place-items-center rounded-full bg-sage-600 text-white shadow ring-[10px] ring-sage-100 transition hover:bg-sage-700 focus:outline-none focus-visible:ring-sage-300 disabled:opacity-60 dark:ring-sage-900"
            >
              <svg aria-hidden width="36" height="36" viewBox="0 0 24 24" fill="none"><rect x="9" y="2" width="6" height="12" rx="3" fill="currentColor" /><path d="M5 11a7 7 0 0014 0M12 18v3" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
            </button>
          ) : (
            <>
              <div aria-hidden className="flex h-12 w-full max-w-xs items-center justify-center gap-[3px]">
                {Array.from({ length: 40 }, (_, i) => rec.bars[rec.bars.length - 40 + i] ?? 0).map((l, i) => (
                  <span key={i} className="w-1 rounded-full bg-sage-600 dark:bg-sage-300" style={{ height: `${Math.max(6, Math.round(l * 100))}%` }} />
                ))}
              </div>
              <p className="text-2xl font-semibold tabular-nums">
                <span className="sr-only">{t('journal.rec.elapsed')} </span>
                {clock(rec.elapsedMs)} <span className="text-base font-normal text-ink-500">/ {clock(maxSeconds * 1000)}</span>
              </p>
              <div className="flex flex-wrap justify-center gap-2">
                {rec.state === 'recording' ? (
                  <Button variant="secondary" onClick={rec.pause}>{t('journal.rec.pause')}</Button>
                ) : (
                  <Button variant="secondary" onClick={rec.resume}>{t('journal.rec.resume')}</Button>
                )}
                <Button onClick={rec.stop}>{t('journal.rec.stop')}</Button>
                <Button variant="ghost" onClick={() => (rec.elapsedMs > 3000 ? setConfirm('cancel') : rec.cancel())}>{t('journal.rec.cancel')}</Button>
              </div>
            </>
          )}

          <div ref={liveRef} aria-live="polite" className="space-y-2 text-center">
            {recordingNow && remaining <= 10_000 && remaining > 0 && <p className="text-sm text-ink-700 dark:text-sand-200">{t('journal.rec.nearLimit')}</p>}
            {recordingNow && rec.quiet && <p className="text-sm text-ink-700 dark:text-sand-200">{t('journal.rec.quiet')}</p>}
          </div>

          {rec.error && (
            <div role="alert" className="space-y-2 text-center">
              <p className="text-sm text-rose-700 dark:text-rose-100">{t(`journal.rec.${rec.error}`)}</p>
              <Button variant="secondary" onClick={onWriteInstead}>{t('journal.rec.writeInstead')}</Button>
            </div>
          )}
        </div>
      )}

      {rec.state === 'stopped' && rec.recording && url && (
        <div className="space-y-4">
          <h3 className="text-lg font-semibold">{t('journal.review.heading')}</h3>
          {rec.hitLimit && <p role="status" className="text-sm text-ink-700 dark:text-sand-200">{t('journal.rec.limitReached', { seconds: maxSeconds })}</p>}
          <audio controls src={url} preload="metadata" className="w-full" aria-label={t('journal.review.player')} onPlay={() => music.playing && music.toggle()} />
          <p className="text-sm text-ink-500">{clock(rec.recording.durationMs)}</p>
          <div>
            <label htmlFor="voice-title" className="mb-1 block text-sm font-medium text-ink-700 dark:text-sand-200">{t('journal.review.title')}</label>
            <Input id="voice-title" maxLength={80} value={title} placeholder={defaultTitle} onChange={(e) => setTitle(e.target.value)} />
          </div>
          <MoodFaces value={mood} onChange={setMood} label={t('journal.review.mood')} />
          {save.kind === 'error' && <p role="alert" className="text-sm text-rose-700 dark:text-rose-100">{save.message}</p>}
          <div className="flex flex-wrap gap-2">
            <Button onClick={() => void doSave()} disabled={save.kind === 'saving'}>{save.kind === 'saving' ? t('journal.saveState.saving') : t('journal.review.save')}</Button>
            <Button variant="secondary" disabled={save.kind === 'saving'} onClick={begin}>{t('journal.review.again')}</Button>
            <Button variant="ghost" disabled={save.kind === 'saving'} onClick={() => setConfirm('discard')}>{t('journal.review.discard')}</Button>
          </div>
        </div>
      )}

      <div aria-live="polite">
        {save.kind === 'saved' && (
          <div role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-sage-800 dark:bg-sage-900 dark:text-sage-100">
            <p className="font-semibold">{t('journal.saveState.saved')}</p>
            <p>{t('journal.saveState.warm')}</p>
          </div>
        )}
        {save.kind === 'local' && (
          <p role="status" className="rounded-2xl bg-sand-100 px-4 py-3 text-ink-700 dark:bg-ink-900 dark:text-sand-200">{t('journal.saveState.local')}</p>
        )}
      </div>

      {confirm && (
        <div role="alertdialog" aria-modal="false" aria-labelledby="voice-confirm" className="space-y-3 rounded-2xl border border-sand-300 p-4 dark:border-ink-700">
          <p id="voice-confirm">{confirm === 'cancel' ? t('journal.rec.cancelConfirm') : t('journal.review.discardConfirm')}</p>
          <div className="flex gap-2">
            <Button variant="secondary" autoFocus onClick={() => setConfirm(null)}>{confirm === 'cancel' ? t('journal.rec.keep') : t('common.cancel')}</Button>
            <Button onClick={() => { setConfirm(null); rec.cancel(); }}>{t('journal.review.discard')}</Button>
          </div>
        </div>
      )}

      <div className="flex justify-center"><GetSupportNow /></div>
    </section>
  );
}
