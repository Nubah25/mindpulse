/** Voice notes kept on this device that haven't reached the server yet: "Waiting to upload", playable meanwhile. */
import { useEffect, useMemo, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useQueryClient } from '@tanstack/react-query';
import { Button, Card } from '../components/ui';
import { clock, noteWhen, type PendingVoiceNote } from './voice';
import { flushPending, listPending, onPendingChange, removeFromDevice } from './voiceQueue';

/** This account's waiting notes, kept up to date. */
export function usePendingVoice(userId: string | undefined) {
  const [list, setList] = useState<PendingVoiceNote[]>([]);
  useEffect(() => {
    let live = true;
    const load = () => void listPending(userId).then((l) => live && setList(l));
    load();
    const off = onPendingChange(load);
    return () => {
      live = false;
      off();
    };
  }, [userId]);
  return list;
}

/**
 * Keeps trying to upload waiting notes for the signed-in patient: on opening the app, when the browser comes back
 * online, and on a timer that honours each note's growing wait. Mounted once in the patient layout.
 */
export function useVoiceUploads(userId: string | undefined) {
  const qc = useQueryClient();
  useEffect(() => {
    if (!userId) return;
    const run = (force = false) =>
      void flushPending(userId, { force }).then((n) => {
        if (n) void qc.invalidateQueries({ queryKey: ['journal'] });
      });
    run();
    const online = () => run(true);
    window.addEventListener('online', online);
    const iv = window.setInterval(() => run(), 15_000);
    return () => {
      window.removeEventListener('online', online);
      window.clearInterval(iv);
    };
  }, [userId, qc]);
}

function PendingCard({ note, onRetry }: { note: PendingVoiceNote; onRetry(): void }) {
  const { t, i18n } = useTranslation();
  const url = useMemo(() => URL.createObjectURL(note.blob), [note.blob]);
  const [confirm, setConfirm] = useState(false);
  useEffect(() => () => URL.revokeObjectURL(url), [url]);
  const title = note.title || t('journal.review.defaultTitle', { when: noteWhen(new Date(note.recordedAt), i18n.language) });
  return (
    <Card className="space-y-2 !p-4">
      <div className="flex items-center justify-between gap-2">
        <span className="font-semibold"><span aria-hidden>🎙️ </span>{title}</span>
        <span className="text-sm text-ink-500">{clock(note.durationMs)}</span>
      </div>
      <p className="text-sm font-medium text-ink-700 dark:text-sand-200">
        <span aria-hidden>⏳ </span>
        {note.failed ? t('journal.pending.failed', { reason: note.failed }) : t('journal.pending.waiting')}
      </p>
      <audio controls src={url} preload="metadata" className="w-full" aria-label={t('journal.pending.play', { title })} />
      {confirm ? (
        <div role="alertdialog" aria-labelledby={`pd-${note.clientEntryId}`} className="space-y-2">
          <p id={`pd-${note.clientEntryId}`}>{t('journal.pending.discardConfirm')}</p>
          <div className="flex gap-2">
            <Button variant="secondary" autoFocus onClick={() => setConfirm(false)}>{t('common.cancel')}</Button>
            <Button variant="danger" onClick={() => void removeFromDevice(note.clientEntryId)}>{t('journal.pending.discard')}</Button>
          </div>
        </div>
      ) : (
        <div className="flex gap-2">
          {!note.failed && <Button variant="secondary" onClick={onRetry}>{t('journal.pending.retry')}</Button>}
          <Button variant="ghost" onClick={() => setConfirm(true)}>{t('journal.pending.discard')}</Button>
        </div>
      )}
    </Card>
  );
}

export function PendingNotes({ userId }: { userId: string }) {
  const list = usePendingVoice(userId);
  const qc = useQueryClient();
  if (!list.length) return null;
  const retry = () =>
    void flushPending(userId, { force: true }).then((n) => {
      if (n) void qc.invalidateQueries({ queryKey: ['journal'] });
    });
  return (
    <div className="space-y-3">
      {list.map((n) => <PendingCard key={n.clientEntryId} note={n} onRetry={retry} />)}
    </div>
  );
}
