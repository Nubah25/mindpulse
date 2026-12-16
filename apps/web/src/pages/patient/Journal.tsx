import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Segmented, cx } from '../../components/ui';
import { mmss, speechSupported, useDictation } from '../../lib/speech';

type Mode = 'voice' | 'text';
type Entry = Schemas['JournalEntry'];

const MOOD_STYLE: Record<Entry['mood'], string> = {
  low: 'bg-rose-50 text-rose-700 dark:bg-rose-700/20 dark:text-rose-100',
  okay: 'bg-sand-100 text-ink-700 dark:bg-ink-950 dark:text-sand-200',
  calm: 'bg-sage-50 text-sage-800 dark:bg-sage-900 dark:text-sage-100',
};

export function Journal() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const [mode, setMode] = useState<Mode>(speechSupported() ? 'voice' : 'text');
  const [text, setText] = useState('');
  const [saved, setSaved] = useState(false);
  const dict = useDictation({ lang: i18n.language === 'bn' ? 'bn' : 'en', maxSeconds: 60 });

  const entries = useQuery({ queryKey: ['journal'], queryFn: () => call(api.GET('/journal', { params: { query: { limit: 20 } } })) });

  const save = useMutation({
    mutationFn: async () => {
      if (mode === 'voice') {
        if (dict.listening) dict.stop();
        const transcript = dict.transcript.trim();
        if (!transcript) throw new Error(t('journal.nothingHeard'));
        // Interim: the server now answers this old transcript upload with 410 update_app; the recorder replaces it.
        return call(api.POST('/journal/voice', { body: { transcript, durationSec: dict.seconds, source: 'web' } as never }));
      }
      return call(api.POST('/journal/text', { body: { text: text.trim(), source: 'web' } }));
    },
    onSuccess: (res) => {
      void qc.invalidateQueries({ queryKey: ['journal'] });
      void qc.invalidateQueries({ queryKey: ['risk'] });
      if (res.supportEvent?.level === 'emergency') return nav(`/app/support?event=${res.supportEvent.id}`);
      if (res.supportEvent) void qc.invalidateQueries({ queryKey: ['support'] });
      setText('');
      dict.reset();
      setSaved(true);
    },
  });

  const remove = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/journal/{id}', { params: { path: { id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['journal'] }),
  });

  const canSave = mode === 'voice' ? !!(dict.transcript || dict.interim) : !!text.trim();
  const micError = dict.error === 'unsupported' ? t('journal.voiceUnsupported') : dict.error === 'mic' ? t('journal.micBlocked') : null;

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('journal.title')}</h1>
      <Segmented
        label={t('journal.title')}
        value={mode}
        onChange={(m) => { if (dict.listening) dict.stop(); setMode(m); setSaved(false); }}
        options={[{ value: 'voice', label: t('journal.voice') }, { value: 'text', label: t('journal.text') }]}
      />

      {mode === 'voice' ? (
        <section className="flex flex-col items-center gap-4 py-4" aria-live="polite">
          {!speechSupported() ? (
            <p className="rounded-2xl bg-sand-100 px-4 py-3 text-ink-700 dark:bg-ink-900 dark:text-sand-200">{t('journal.voiceUnsupported')}</p>
          ) : (
            <>
              <button
                type="button"
                onClick={() => { setSaved(false); if (dict.listening) dict.stop(); else void dict.start(); }}
                aria-label={dict.listening ? t('journal.stopRecording') : t('journal.startRecording')}
                aria-pressed={dict.listening}
                className={cx(
                  'grid h-28 w-28 place-items-center rounded-full text-white shadow ring-[10px] transition focus:outline-none focus-visible:ring-sage-300',
                  dict.listening ? 'bg-rose-600 ring-rose-100 dark:ring-rose-700/30' : 'bg-sage-600 ring-sage-100 hover:bg-sage-700 dark:ring-sage-900',
                )}
              >
                {dict.listening ? (
                  <span aria-hidden className="h-8 w-8 rounded-md bg-white" />
                ) : (
                  <svg aria-hidden width="36" height="36" viewBox="0 0 24 24" fill="none"><rect x="9" y="2" width="6" height="12" rx="3" fill="currentColor" /><path d="M5 11a7 7 0 0014 0M12 18v3" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
                )}
              </button>
              <div aria-hidden className="flex h-8 items-end gap-1">
                {dict.levels.map((l, i) => <span key={i} className="w-1 rounded-full bg-sage-600 transition-[height] dark:bg-sage-300" style={{ height: `${Math.round(l * 100)}%` }} />)}
              </div>
              <p className="text-lg font-semibold tabular-nums">{mmss(dict.seconds)}</p>
              <p className="text-ink-500 dark:text-sand-200">{dict.listening ? t('journal.tapStop') : t('journal.tapStart')}</p>
              {(dict.transcript || dict.interim) && (
                <Card className="w-full !p-4">
                  <p className="mb-1 text-sm font-medium text-ink-500">{t('journal.heard')}</p>
                  <p className="whitespace-pre-wrap">{dict.transcript} <span className="text-ink-500">{dict.interim}</span></p>
                </Card>
              )}
              {micError && <p role="alert" className="text-sm text-rose-600">{micError}</p>}
              <p className="text-xs text-ink-500">{t('journal.onlyText')}</p>
            </>
          )}
        </section>
      ) : (
        <div>
          <label htmlFor="journal-text" className="sr-only">{t('journal.text')}</label>
          <textarea
            id="journal-text" rows={7} maxLength={8000} value={text} onChange={(e) => { setText(e.target.value); setSaved(false); }}
            placeholder={t('journal.textPlaceholder')}
            className="w-full rounded-3xl border border-sand-300 bg-white p-4 text-base focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100 dark:border-ink-700 dark:bg-ink-900 dark:focus:ring-sage-900"
          />
        </div>
      )}

      <ErrorText error={save.error} />
      {saved && <p role="status" className="text-sage-700 dark:text-sage-200">{t('journal.saved')}</p>}
      <Button block variant="secondary" disabled={!canSave || save.isPending} onClick={() => save.mutate()}>
        {save.isPending ? t('common.saving') : t('journal.save')}
      </Button>

      <section aria-labelledby="past" className="space-y-3">
        <h2 id="past" className="font-semibold text-ink-500 dark:text-sand-200">{t('journal.past')}</h2>
        {entries.data?.length === 0 && <p className="text-ink-500">{t('journal.empty')}</p>}
        <ErrorText error={entries.error} />
        {entries.data?.map((e) => (
          <Card key={e.id} className="!p-4">
            <div className="mb-1.5 flex items-center justify-between gap-2">
              <span className="font-semibold">{e.type === 'voice' && <span aria-hidden>🎙️ </span>}{when(e.createdAt, i18n.language, t('journal.yesterday'))}</span>
              <span className="flex items-center gap-1">
                <span className={cx('rounded-full px-2.5 py-0.5 text-xs font-semibold', MOOD_STYLE[e.mood])}>{t(`journal.moods.${e.mood}`)}</span>
                <button
                  type="button" onClick={() => remove.mutate(e.id)} aria-label={t('journal.deleteEntry')}
                  className="grid h-9 w-9 place-items-center rounded-full text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950"
                >✕</button>
              </span>
            </div>
            <p className="line-clamp-2 text-ink-500 dark:text-sand-200">“{e.text}”</p>
          </Card>
        ))}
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
