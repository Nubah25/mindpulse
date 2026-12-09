import { useState, type ReactNode } from 'react';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, authFetch, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Segmented, Spinner, cx } from '../../components/ui';

type Report = Schemas['ReportSummary'];

/** The patient's own progress (spec §7.7): soft labels and counts only, plus a PDF to share if they choose. */
export function Progress() {
  const { t, i18n } = useTranslation();
  const [period, setPeriod] = useState<'week' | 'month'>('week');
  const [downloading, setDownloading] = useState(false);
  const [dlError, setDlError] = useState<unknown>(null);
  const report = useQuery({ queryKey: ['report', period], queryFn: () => call(api.GET('/reports/summary', { params: { query: { period } } })) });

  const download = async () => {
    setDownloading(true);
    setDlError(null);
    try {
      const res = await authFetch(`/reports/export.pdf?period=${period}`);
      if (!res.ok) throw new Error(t('common.error'));
      const url = URL.createObjectURL(await res.blob());
      const a = Object.assign(document.createElement('a'), { href: url, download: `mindpulse-report-${report.data?.to ?? 'latest'}.pdf` });
      document.body.append(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 10_000);
    } catch (e) {
      setDlError(e);
    } finally {
      setDownloading(false);
    }
  };

  const fmt = (d?: string | null) => (d ? new Date(d).toLocaleDateString(i18n.language, { day: 'numeric', month: 'long' }) : '');

  return (
    <div className="mx-auto max-w-3xl space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('progress.title')}</h1>
          <p className="mt-1 text-ink-500 dark:text-sand-200">{t('progress.subtitle')}</p>
        </div>
        <Button variant="secondary" onClick={() => void download()} disabled={downloading || !report.data}>⇩ {downloading ? t('progress.downloading') : t('progress.download')}</Button>
      </header>
      <Segmented<'week' | 'month'> label={t('progress.title')} value={period} onChange={setPeriod} options={[{ value: 'week', label: t('progress.week') }, { value: 'month', label: t('progress.month') }]} />
      <ErrorText error={report.error ?? dlError} />
      {report.isPending ? <Spinner /> : report.data && <Body r={report.data} fmt={fmt} />}
      <MusicInsight />
      <p className="text-sm text-ink-500">{t('progress.share')}</p>
    </div>
  );
}

function Body({ r, fmt }: { r: Report; fmt(d?: string | null): string }) {
  const { t, i18n } = useTranslation();
  const days = r.routine.days;
  return (
    <div className="grid gap-4 md:grid-cols-2">
      <Card className="space-y-3 md:col-span-2">
        <h2 className="font-semibold">{t('progress.routine')}</h2>
        <p className="text-ink-700 dark:text-sand-200">
          {t('progress.checkins', { n: r.checkins.daily, days: r.checkins.days })} · {t(`progress.routineTrend.${r.routine.trend ?? 'none'}`)}
        </p>
        <div className="flex h-28 items-end gap-[3px]" role="img" aria-label={t('progress.chart')}>
          {days.map((d, i) => (
            <div key={d.date} className="flex h-full flex-1 flex-col justify-end" title={`${new Date(d.date).toLocaleDateString(i18n.language, { weekday: 'short', day: 'numeric' })}: ${d.routine ?? t('progress.noCheckin')}`}>
              <div className={cx('w-full rounded-t-[4px]', d.routine == null ? 'bg-sand-200 dark:bg-ink-700' : i === days.length - 1 ? 'bg-sage-600' : 'bg-sage-300')} style={{ height: d.routine == null ? '4%' : `${Math.max(6, d.routine)}%` }} />
            </div>
          ))}
        </div>
        <p className="text-xs text-ink-500">{t('progress.chart')}</p>
        <table className="sr-only">
          <caption>{t('progress.chart')}</caption>
          <tbody>{days.map((d) => <tr key={d.date}><th scope="row">{d.date}</th><td>{d.routine ?? t('progress.noCheckin')}</td></tr>)}</tbody>
        </table>
        <div className="flex flex-wrap gap-x-6 gap-y-1 text-sm text-ink-700 dark:text-sand-200">
          {r.sleepHours != null && <span>{t('progress.sleep', { n: r.sleepHours })}</span>}
          {r.mood && <span>{t('progress.mood', { mood: t(`progress.moods.${r.mood}`) })}</span>}
        </div>
      </Card>

      <Tile title={t('progress.days')}>
        <Row label={t('progress.goodStretch')} value={t('progress.daysN', { n: r.dayLabels.goodStretch })} tone="bg-sage-300" />
        <Row label={t('progress.steady')} value={t('progress.daysN', { n: r.dayLabels.steady })} tone="bg-sand-300" />
        <Row label={t('progress.tougher')} value={t('progress.daysN', { n: r.dayLabels.tougher })} tone="bg-rose-100" />
      </Tile>

      <Tile title={t('progress.monthlyCheck')}>
        <p>{r.monthlyCheck.lastVerdict ? t('progress.lastResult', { label: t(`progress.verdict.${r.monthlyCheck.lastVerdict}`) }) : t('progress.noComparison')}</p>
        {r.monthlyCheck.nextDueAt && <p className="text-sm text-ink-500">{t('progress.nextDue', { date: fmt(r.monthlyCheck.nextDueAt) })}</p>}
      </Tile>

      <Tile title={t('progress.journal')}>
        <p>{t('progress.journalN', { n: r.journal.entries })}</p>
        {r.journal.entries > 0 && <p className="text-sm text-ink-500">{t('journal.moods.calm')} {r.journal.calm} · {t('journal.moods.okay')} {r.journal.okay} · {t('journal.moods.low')} {r.journal.low}</p>}
      </Tile>

      <Tile title={t('progress.games')}>
        <p>{t('progress.gamesN', { n: r.games.sessions })}</p>
        {r.games.favourite && <p className="text-sm text-ink-500">{t('progress.favourite', { name: r.games.favourite })}</p>}
      </Tile>

      <Tile title={t('progress.medicine')}>
        <p>{r.medicine ? t('progress.medicineN', { taken: r.medicine.daysAllTaken, total: r.medicine.daysWithDoses }) : t('progress.noMedicine')}</p>
      </Tile>
    </div>
  );
}

function Tile({ title, children }: { title: string; children: ReactNode }) {
  return (
    <Card className="space-y-2">
      <h2 className="font-semibold">{title}</h2>
      {children}
    </Card>
  );
}

function Row({ label, value, tone }: { label: string; value: string; tone: string }) {
  return (
    <div className="flex items-center justify-between gap-3">
      <span className="flex items-center gap-2"><span aria-hidden className={cx('h-3 w-3 rounded-full', tone)} />{label}</span>
      <span className="font-medium">{value}</span>
    </div>
  );
}

/** "Music helped you 4 of the last 5 times you felt stressed" — only after 3+ before/after answers. */
function MusicInsight() {
  const { t } = useTranslation();
  const q = useQuery({ queryKey: ['music', 'insights'], queryFn: () => call(api.GET('/music/insights')) });
  const i = q.data?.insight;
  if (!i) return null;
  return (
    <Card className="flex items-center gap-3 !p-5">
      <span aria-hidden className="text-2xl">🎵</span>
      <p>{t('music.insight', { helped: i.helped, total: i.total, mood: t(`music.moods.${i.mood}`) })}</p>
    </Card>
  );
}
