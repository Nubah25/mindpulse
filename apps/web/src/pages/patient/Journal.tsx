import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Segmented, cx } from '../../components/ui';
import { FACES, VoiceRecorder } from '../../journal/VoiceRecorder';
import { PendingNotes } from '../../journal/PendingNotes';
import { clock, noteWhen } from '../../journal/voice';

type Mode = 'write' | 'voice';
type Entry = Schemas['JournalEntry'];

const MOOD_STYLE: Record<Entry['mood'], string> = {
  low: 'bg-rose-50 text-rose-700 dark:bg-rose-700/20 dark:text-rose-100',
  okay: 'bg-sand-100 text-ink-700 dark:bg-ink-950 dark:text-sand-200',
  calm: 'bg-sage-50 text-sage-800 dark:bg-sage-900 dark:text-sage-100',
};

/**
 * The journal: write, or record a voice note. A voice note is the patient's own recording, kept so they can listen
 * again; it is never turned into text. Written entries pass the crisis check as before.
 */
export function Journal() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const { me } = useAuth();
  const [mode, setMode] = useState<Mode>('write');
  const [text, setText] = useState('');
  const [saved, setSaved] = useState(false);

  const entries = useQuery({ queryKey: ['journal'], queryFn: () => call(api.GET('/journal', { params: { query: { limit: 20 } } })) });

  const afterSave = (supportEvent?: { id: string; level: string } | null) => {
    void qc.invalidateQueries({ queryKey: ['journal'] });
    void qc.invalidateQueries({ queryKey: ['risk'] });
    if (supportEvent?.level === 'emergency') return nav(`/app/support?event=${supportEvent.id}`);
    if (supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
  };

  const save = useMutation({
    mutationFn: () => call(api.POST('/journal/text', { body: { text: text.trim(), source: 'web' } })),
    onSuccess: (res) => {
      afterSave(res.supportEvent);
      if (res.supportEvent?.level === 'emergency') return;
      setText('');
      setSaved(true);
    },
  });

  const remove = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/journal/{id}', { params: { path: { id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['journal'] }),
  });

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('journal.title')}</h1>
      <Segmented
        label={t('journal.newEntry')}
        value={mode}
        onChange={(m) => { setMode(m); setSaved(false); }}
        options={[{ value: 'write', label: t('journal.write') }, { value: 'voice', label: t('journal.voice') }]}
      />

      {mode === 'voice' && me ? (
        <VoiceRecorder userId={me.id} onSaved={(res) => afterSave(res?.supportEvent)} onWriteInstead={() => setMode('write')} />
      ) : (
        <>
          <div>
            <label htmlFor="journal-text" className="sr-only">{t('journal.write')}</label>
            <textarea
              id="journal-text" rows={7} maxLength={8000} value={text} onChange={(e) => { setText(e.target.value); setSaved(false); }}
              placeholder={t('journal.textPlaceholder')}
              className="w-full rounded-3xl border border-sand-300 bg-white p-4 text-base focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-900 dark:focus:ring-sage-900"
            />
          </div>
          <ErrorText error={save.error} />
          {saved && <p role="status" className="text-sage-700 dark:text-sage-200">{t('journal.saved')}</p>}
          <Button block variant="secondary" disabled={!text.trim() || save.isPending} onClick={() => save.mutate()}>
            {save.isPending ? t('common.saving') : t('journal.save')}
          </Button>
        </>
      )}

      <section aria-labelledby="past" className="space-y-3">
        <h2 id="past" className="font-semibold text-ink-500 dark:text-sand-200">{t('journal.past')}</h2>
        {me && <PendingNotes userId={me.id} />}
        {entries.data?.length === 0 && <p className="text-ink-500">{t('journal.empty')}</p>}
        <ErrorText error={entries.error} />
        {entries.data?.map((e) => {
          const voice = e.type === 'voice';
          const title = voice ? e.title || t('journal.review.defaultTitle', { when: noteWhen(new Date(e.recordedAt ?? e.createdAt), i18n.language) }) : null;
          return (
            <Card key={e.id} className="!p-4">
              <div className="mb-1.5 flex items-center justify-between gap-2">
                <span className="font-semibold">
                  {voice && <span aria-hidden>🎙️ </span>}
                  {voice ? title : when(e.createdAt, i18n.language, t('journal.yesterday'))}
                </span>
                <span className="flex items-center gap-1">
                  {voice && e.durationMs != null && <span className="text-sm tabular-nums text-ink-500">{clock(e.durationMs)}</span>}
                  {voice && e.feeling != null ? (
                    <span role="img" aria-label={t(`journal.faces.${e.feeling}`)} className="text-xl">{FACES[e.feeling - 1]}</span>
                  ) : !voice ? (
                    <span className={cx('rounded-full px-2.5 py-0.5 text-xs font-semibold', MOOD_STYLE[e.mood])}>{t(`journal.moods.${e.mood}`)}</span>
                  ) : null}
                  <button
                    type="button" onClick={() => remove.mutate(e.id)} aria-label={t('journal.deleteEntry')}
                    className="grid h-12 w-12 place-items-center rounded-full text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950"
                  >✕</button>
                </span>
              </div>
              {voice && <p className="text-sm text-ink-500">{when(e.recordedAt ?? e.createdAt, i18n.language, t('journal.yesterday'))}</p>}
              {voice && e.audioStatus === 'missing' && <p className="mt-1 text-sm font-medium text-ink-700 dark:text-sand-200">{t('journal.olderNoAudio')}</p>}
              {e.text && <p className="line-clamp-2 text-ink-500 dark:text-sand-200">“{e.text}”</p>}
            </Card>
          );
        })}
      </section>
    </div>
  );
}

/** "Yesterday, 9:42 PM", "Mon, 8:15 PM", or a date for older entries. */
function when(iso: string, lang: string, yesterday: string) {
  const d = new Date(iso);
  const time = d.toLocaleTimeString(lang, { hour: 'numeric', minute: '2-digit' });
  const today = new Date();
  const days = Math.round((new Date(today.toDateString()).getTime() - new Date(d.toDateString()).getTime()) / 86_400_000);
  if (days === 0) return time;
  if (days === 1) return `${yesterday}, ${time}`;
  if (days < 7) return `${d.toLocaleDateString(lang, { weekday: 'short' })}, ${time}`;
  return `${d.toLocaleDateString(lang, { day: 'numeric', month: 'short' })}, ${time}`;
}
