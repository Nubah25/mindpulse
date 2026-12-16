/** Voice note cards (play in the list) and the opened entry: full player, rename, mood, download, delete. */
import { useEffect, useRef, useState, type KeyboardEvent, type PointerEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../api/client';
import { Button, Card, Input, cx } from '../components/ui';
import { RATES, useJournalAudio } from './JournalAudio';
import { clock, noteWhen } from './voice';
import { FACES, GetSupportNow, MoodFaces } from './VoiceRecorder';

type Entry = Schemas['JournalEntry'];

export function useVoiceTitle() {
  const { t, i18n } = useTranslation();
  return (e: Pick<Entry, 'title' | 'recordedAt' | 'createdAt'>) =>
    e.title || t('journal.review.defaultTitle', { when: noteWhen(new Date(e.recordedAt ?? e.createdAt), i18n.language) });
}

const PlayIcon = ({ playing }: { playing: boolean }) =>
  playing ? (
    <svg aria-hidden width="22" height="22" viewBox="0 0 24 24"><rect x="6" y="5" width="4" height="14" rx="1" fill="currentColor" /><rect x="14" y="5" width="4" height="14" rx="1" fill="currentColor" /></svg>
  ) : (
    <svg aria-hidden width="22" height="22" viewBox="0 0 24 24"><path d="M8 5.5v13a1 1 0 001.5.86l10.4-6.5a1 1 0 000-1.72L9.5 4.64A1 1 0 008 5.5z" fill="currentColor" /></svg>
  );

/** The play/pause button, with a loading state. */
export function PlayButton({ entry, title, big }: { entry: Entry; title: string; big?: boolean }) {
  const { t } = useTranslation();
  const p = useJournalAudio();
  const mine = p.id === entry.id;
  const playing = mine && p.playing;
  const loading = mine && p.loading;
  return (
    <button
      type="button"
      onClick={() => p.toggle({ id: entry.id, durationMs: entry.durationMs })}
      aria-label={loading ? t('journal.player.loading') : playing ? t('journal.player.pause', { title }) : t('journal.player.play', { title })}
      aria-busy={loading}
      className={cx(
        'grid shrink-0 place-items-center rounded-full bg-sage-600 text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300',
        big ? 'h-16 w-16' : 'h-12 w-12',
      )}
    >
      {loading ? <span aria-hidden className="h-5 w-5 animate-spin rounded-full border-2 border-white/40 border-t-white motion-reduce:animate-none" /> : <PlayIcon playing={playing} />}
    </button>
  );
}

/** Seek bar drawn as the note's waveform. A slider for keyboards and screen readers (it announces the time). */
export function WaveSeek({ entry }: { entry: Entry }) {
  const { t } = useTranslation();
  const p = useJournalAudio();
  const ref = useRef<HTMLDivElement>(null);
  const mine = p.id === entry.id;
  const total = (mine && p.duration) || (entry.durationMs ?? 0) / 1000;
  const now = mine ? p.position : 0;
  const frac = total ? Math.min(1, now / total) : 0;
  const peaks = entry.waveform?.length ? entry.waveform : Array.from({ length: 60 }, () => 0.35);
  const at = (clientX: number) => {
    const r = ref.current!.getBoundingClientRect();
    return Math.max(0, Math.min(1, (clientX - r.left) / r.width)) * total;
  };
  const go = (sec: number) => {
    if (!mine) return void p.play({ id: entry.id, durationMs: entry.durationMs }).then(() => p.seek(sec));
    p.seek(sec);
  };
  const onKey = (e: KeyboardEvent) => {
    const step = { ArrowRight: 5, ArrowUp: 5, ArrowLeft: -5, ArrowDown: -5 }[e.key];
    if (step != null) p.seek(now + step);
    else if (e.key === 'Home') p.seek(0);
    else if (e.key === 'End') p.seek(total);
    else if (e.key === 'PageUp') p.seek(now + 10);
    else if (e.key === 'PageDown') p.seek(now - 10);
    else return;
    e.preventDefault();
  };
  const drag = (e: PointerEvent<HTMLDivElement>) => {
    if (e.buttons !== 1 && e.type === 'pointermove') return;
    if (e.type === 'pointerdown') e.currentTarget.setPointerCapture(e.pointerId);
    go(at(e.clientX));
  };
  return (
    <div
      ref={ref}
      role="slider"
      tabIndex={0}
      aria-label={t('journal.player.seek')}
      aria-valuemin={0}
      aria-valuemax={Math.round(total)}
      aria-valuenow={Math.round(now)}
      aria-valuetext={t('journal.player.seekValue', { now: clock(now * 1000), total: clock(total * 1000) })}
      onKeyDown={onKey}
      onPointerDown={drag}
      onPointerMove={drag}
      className="flex h-16 w-full cursor-pointer touch-none items-center gap-[2px] rounded-xl px-1 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300"
    >
      {peaks.map((v, i) => (
        <span
          key={i}
          aria-hidden
          className={cx('flex-1 rounded-full', i / peaks.length < frac ? 'bg-sage-600 dark:bg-sage-300' : 'bg-sand-300 dark:bg-ink-700')}
          style={{ height: `${Math.max(8, Math.round(v * 100))}%` }}
        />
      ))}
    </div>
  );
}

function PlayError({ entry }: { entry: Entry }) {
  const { t } = useTranslation();
  const p = useJournalAudio();
  if (p.id !== entry.id || !p.error) return null;
  return (
    <div role="alert" className="flex flex-wrap items-center gap-2 text-sm text-rose-700 dark:text-rose-100">
      <span>{t('journal.player.error')}</span>
      <Button variant="secondary" onClick={() => void p.play({ id: entry.id, durationMs: entry.durationMs })}>{t('journal.player.retry')}</Button>
    </div>
  );
}

/** A voice note in the list: plays right there; the title opens the entry. */
export function VoiceCard({ entry, onOpen, when }: { entry: Entry; onOpen(): void; when: string }) {
  const { t } = useTranslation();
  const title = useVoiceTitle()(entry);
  const p = useJournalAudio();
  const ready = entry.audioStatus === 'ready';
  return (
    <Card className="space-y-2 !p-4">
      <div className="flex items-center gap-3">
        {ready ? <PlayButton entry={entry} title={title} /> : <span aria-hidden className="grid h-12 w-12 shrink-0 place-items-center rounded-full bg-sand-100 text-xl dark:bg-ink-900">🎙️</span>}
        <div className="min-w-0 flex-1">
          <button type="button" onClick={onOpen} className="block max-w-full truncate text-left font-semibold underline-offset-2 hover:underline focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200">
            <span aria-hidden>🎙️ </span>{title}
          </button>
          <p className="text-sm text-ink-500 dark:text-sand-200">
            {when}
            {entry.durationMs != null && <> · <span className="tabular-nums">{p.id === entry.id && p.position > 0 ? `${clock(p.position * 1000)} / ` : ''}{clock(entry.durationMs)}</span></>}
          </p>
        </div>
        {entry.feeling != null && <span role="img" aria-label={t(`journal.faces.${entry.feeling}`)} className="text-2xl">{FACES[entry.feeling - 1]}</span>}
      </div>
      {!ready && <p className="text-sm font-medium text-ink-700 dark:text-sand-200">{t('journal.olderNoAudio')}</p>}
      {!ready && entry.text && <p className="line-clamp-2 text-ink-500 dark:text-sand-200">“{entry.text}”</p>}
      <PlayError entry={entry} />
    </Card>
  );
}

/** The opened voice note. */
export function VoiceEntry({ entry, onClose, when }: { entry: Entry; onClose(): void; when: string }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const p = useJournalAudio();
  const title = useVoiceTitle()(entry);
  const [name, setName] = useState(entry.title ?? '');
  const [confirm, setConfirm] = useState(false);
  const [downloadError, setDownloadError] = useState(false);
  const heading = useRef<HTMLHeadingElement>(null);
  const ready = entry.audioStatus === 'ready';
  const mine = p.id === entry.id;
  useEffect(() => heading.current?.focus(), []);

  const patch = useMutation({
    mutationFn: (body: { title?: string | null; mood?: number | null }) => call(api.PATCH('/journal/{id}', { params: { path: { id: entry.id } }, body })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['journal'] }),
  });
  const remove = useMutation({
    mutationFn: () => call(api.DELETE('/journal/{id}', { params: { path: { id: entry.id } } })),
    onSuccess: () => {
      if (mine) p.stop();
      void qc.invalidateQueries({ queryKey: ['journal'] });
      onClose();
    },
  });

  const download = async () => {
    setDownloadError(false);
    try {
      const r = await call(api.GET('/journal/{id}/audio-url', { params: { path: { id: entry.id }, query: { variant: 'original' } } }));
      const a = document.createElement('a');
      a.href = r.url; // the server sends it as an attachment, exactly as recorded
      a.rel = 'noopener';
      document.body.appendChild(a);
      a.click();
      a.remove();
    } catch {
      setDownloadError(true);
    }
  };

  return (
    <section aria-labelledby="entry-title" className="space-y-5">
      <button type="button" onClick={onClose} className="min-h-12 rounded-xl px-2 text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:text-sage-200 dark:hover:bg-ink-900">
        ← {t('journal.entry.back')}
      </button>
      <header>
        <h2 id="entry-title" ref={heading} tabIndex={-1} className="text-2xl font-semibold focus:outline-none">{title}</h2>
        <p className="text-ink-500 dark:text-sand-200">{when}</p>
      </header>

      {ready ? (
        <Card className="space-y-4">
          <WaveSeek entry={entry} />
          <div className="flex items-center justify-between text-sm tabular-nums text-ink-500 dark:text-sand-200">
            <span><span className="sr-only">{t('journal.player.elapsed')} </span>{clock((mine ? p.position : 0) * 1000)}</span>
            <span><span className="sr-only">{t('journal.player.total')} </span>{clock(((mine && p.duration) || (entry.durationMs ?? 0) / 1000) * 1000)}</span>
          </div>
          <div className="flex items-center justify-center gap-3">
            <button type="button" onClick={() => p.skip(-10)} disabled={!mine} aria-label={t('journal.player.back10')} className="grid h-12 w-12 place-items-center rounded-full font-semibold hover:bg-sand-100 disabled:opacity-40 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-900">−10</button>
            <PlayButton entry={entry} title={title} big />
            <button type="button" onClick={() => p.skip(10)} disabled={!mine} aria-label={t('journal.player.fwd10')} className="grid h-12 w-12 place-items-center rounded-full font-semibold hover:bg-sand-100 disabled:opacity-40 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-900">+10</button>
          </div>
          <div role="radiogroup" aria-label={t('journal.player.speed')} className="flex justify-center gap-2">
            {RATES.map((r) => {
              const on = (mine ? p.rate : 1) === r;
              return (
                <button key={r} type="button" role="radio" aria-checked={on} disabled={!mine} onClick={() => p.setRate(r)}
                  className={cx('min-h-12 min-w-14 rounded-full px-3 text-sm font-semibold focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 disabled:opacity-70', on ? 'bg-sage-600 text-white' : 'bg-sand-100 dark:bg-ink-900')}>
                  {r}×
                </button>
              );
            })}
          </div>
          <PlayError entry={entry} />
        </Card>
      ) : (
        <Card className="space-y-2">
          <p className="font-medium">{t('journal.olderNoAudio')}</p>
          {entry.text && <p className="whitespace-pre-wrap text-ink-500 dark:text-sand-200">“{entry.text}”</p>}
        </Card>
      )}

      <form
        className="flex flex-wrap items-end gap-2"
        onSubmit={(e) => { e.preventDefault(); patch.mutate({ title: name.trim() || null }); }}
      >
        <div className="min-w-0 flex-1">
          <label htmlFor="entry-name" className="mb-1 block text-sm font-medium">{t('journal.entry.rename')}</label>
          <Input id="entry-name" maxLength={80} value={name} placeholder={title} onChange={(e) => setName(e.target.value)} />
        </div>
        <Button type="submit" variant="secondary" disabled={patch.isPending || name.trim() === (entry.title ?? '')}>{t('journal.entry.saveTitle')}</Button>
      </form>
      <MoodFaces value={entry.feeling ?? null} onChange={(v) => patch.mutate({ mood: v })} label={t('journal.entry.mood')} />
      <div aria-live="polite">{patch.isSuccess && <p className="text-sm text-sage-700 dark:text-sage-200">{t('journal.entry.updated')}</p>}</div>

      <div className="flex flex-wrap gap-2">
        {ready && <Button variant="secondary" onClick={() => void download()}>{t('journal.entry.download')}</Button>}
        <Button variant="danger" onClick={() => setConfirm(true)}>{t('journal.entry.delete')}</Button>
      </div>
      {downloadError && <p role="alert" className="text-sm text-rose-700 dark:text-rose-100">{t('journal.player.error')}</p>}
      {confirm && (
        <div role="alertdialog" aria-labelledby="del-q" className="space-y-3 rounded-2xl border border-rose-200 p-4 dark:border-rose-700/40">
          <p id="del-q">{t('journal.entry.deleteConfirm')}</p>
          <div className="flex gap-2">
            <Button variant="secondary" autoFocus onClick={() => setConfirm(false)}>{t('common.cancel')}</Button>
            <Button variant="danger" disabled={remove.isPending} onClick={() => remove.mutate()}>{t('common.delete')}</Button>
          </div>
        </div>
      )}
      <GetSupportNow />
    </section>
  );
}
