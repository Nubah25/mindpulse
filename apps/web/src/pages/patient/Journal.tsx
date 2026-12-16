import { useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useInfiniteQuery, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Segmented, cx } from '../../components/ui';
import { VoiceRecorder } from '../../journal/VoiceRecorder';
import { PendingNotes } from '../../journal/PendingNotes';
import { JournalAudioProvider } from '../../journal/JournalAudio';
import { VoiceCard, VoiceEntry } from '../../journal/VoicePlayer';
import { ComfortCard } from '../../journal/ComfortCard';

type Mode = 'write' | 'voice';
type Filter = 'all' | 'text' | 'voice';
const PAGE = 20;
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
/** The Journal page; its player stops when the patient leaves it. */
export function Journal() {
  return (
    <JournalAudioProvider>
      <JournalPage />
    </JournalAudioProvider>
  );
}

function JournalPage() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const { me } = useAuth();
  const [mode, setMode] = useState<Mode>('write');
  const [text, setText] = useState('');
  const [saved, setSaved] = useState(false);
  /** A comfort/extra-support event from the last save: a gentle support card, not a redirect. */
  const [comfort, setComfort] = useState<string | null>(null);

  const [filter, setFilter] = useState<Filter>('all');
  const [params, setParams] = useSearchParams();
  const openId = params.get('entry');
  const entries = useInfiniteQuery({
    queryKey: ['journal', filter],
    initialPageParam: undefined as string | undefined,
    queryFn: ({ pageParam }) => call(api.GET('/journal', { params: { query: { limit: PAGE, type: filter, ...(pageParam ? { cursor: pageParam } : {}) } } })),
    getNextPageParam: (last) => (last.length === PAGE ? last[last.length - 1].id : undefined),
  });
  const list = entries.data?.pages.flat() ?? [];
  const opened = useQuery({
    queryKey: ['journal', 'entry', openId],
    enabled: !!openId,
    queryFn: () => call(api.GET('/journal/{id}', { params: { path: { id: openId! } } })),
  });
  const open = (id: string | null) => setParams(id ? { entry: id } : {}, { replace: false });

  const afterSave = (supportEvent?: { id: string; level: string } | null) => {
    void qc.invalidateQueries({ queryKey: ['journal'] });
    void qc.invalidateQueries({ queryKey: ['risk'] });
    if (supportEvent?.level === 'emergency') return nav(`/app/support?event=${supportEvent.id}`);
    if (supportEvent) {
      void qc.invalidateQueries({ queryKey: ['support'] });
      setComfort(supportEvent.id);
    }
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

  if (openId) {
    const e = list.find((x) => x.id === openId) ?? opened.data;
    return (
      <div className="mx-auto max-w-2xl space-y-5">
        <h1 className="sr-only">{t('journal.title')}</h1>
        {e ? <VoiceEntry entry={e} when={when(e.recordedAt ?? e.createdAt, i18n.language, t('journal.yesterday'))} onClose={() => open(null)} /> : <ErrorText error={opened.error} />}
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('journal.title')}</h1>
      <Segmented
        label={t('journal.newEntry')}
        value={mode}
        onChange={(m) => { setMode(m); setSaved(false); setComfort(null); }}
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

      {comfort && <ComfortCard eventId={comfort} onClose={() => setComfort(null)} />}

      <section aria-labelledby="past" className="space-y-3">
        <h2 id="past" className="font-semibold text-ink-500 dark:text-sand-200">{t('journal.past')}</h2>
        <Segmented
          label={t('journal.filters.label')}
          value={filter}
          onChange={(v) => setFilter(v as Filter)}
          options={[{ value: 'all', label: t('journal.filters.all') }, { value: 'text', label: t('journal.filters.written') }, { value: 'voice', label: t('journal.filters.voice') }]}
        />
        {me && filter !== 'text' && <PendingNotes userId={me.id} />}
        {entries.isSuccess && list.length === 0 && (
          <p className="text-ink-500">{filter === 'voice' ? t('journal.voiceEmpty') : filter === 'text' ? t('journal.writtenEmpty') : t('journal.empty')}</p>
        )}
        <ErrorText error={entries.error} />
        {groups(list, i18n.language, t('journal.today'), t('journal.yesterday')).map(([day, items]) => (
          <div key={day} className="space-y-3">
            <h3 className="pt-2 text-sm font-semibold uppercase tracking-wide text-ink-500 dark:text-sand-200">{day}</h3>
            {items.map((e) =>
              e.type === 'voice' ? (
                <VoiceCard key={e.id} entry={e} when={time(e.recordedAt ?? e.createdAt, i18n.language)} onOpen={() => open(e.id)} />
              ) : (
                <Card key={e.id} className="!p-4">
                  <div className="mb-1.5 flex items-center justify-between gap-2">
                    <span className="font-semibold">{time(e.createdAt, i18n.language)}</span>
                    <span className="flex items-center gap-1">
                      <span className={cx('rounded-full px-2.5 py-0.5 text-xs font-semibold', MOOD_STYLE[e.mood])}>{t(`journal.moods.${e.mood}`)}</span>
                      <button
                        type="button" onClick={() => remove.mutate(e.id)} aria-label={t('journal.deleteEntry')}
                        className="grid h-12 w-12 place-items-center rounded-full text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-950"
                      >✕</button>
                    </span>
                  </div>
                  <p className="line-clamp-2 text-ink-500 dark:text-sand-200">“{e.text}”</p>
                </Card>
              ),
            )}
          </div>
        ))}
        {entries.hasNextPage && (
          <Button block variant="secondary" disabled={entries.isFetchingNextPage} onClick={() => void entries.fetchNextPage()}>
            {entries.isFetchingNextPage ? t('common.loading') : t('journal.showMore')}
          </Button>
        )}
      </section>
    </div>
  );
}

function time(iso: string, lang: string) {
  return new Date(iso).toLocaleTimeString(lang, { hour: 'numeric', minute: '2-digit' });
}

/** Entries grouped by day, newest first: "Today", "Yesterday", or the date. */
function groups<T extends { createdAt: string; recordedAt?: string | null }>(list: T[], lang: string, today: string, yesterday: string): [string, T[]][] {
  const out = new Map<string, T[]>();
  const now = new Date();
  for (const e of list) {
    const d = new Date(e.recordedAt ?? e.createdAt);
    const days = Math.round((new Date(now.toDateString()).getTime() - new Date(d.toDateString()).getTime()) / 86_400_000);
    const label = days === 0 ? today : days === 1 ? yesterday : d.toLocaleDateString(lang, { weekday: 'long', day: 'numeric', month: 'long', ...(d.getFullYear() !== now.getFullYear() ? { year: 'numeric' } : {}) });
    out.set(label, [...(out.get(label) ?? []), e]);
  }
  return [...out.entries()];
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
