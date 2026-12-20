/** A medicine in a list: what it is, when, how far along ("Day 3 of 7"), and edit / pause / stop. */
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../../api/client';
import { Button, Card, ErrorText, cx } from '../../../components/ui';
import { SchedulePreview } from './ScheduleEditor';
import { clock12, daysBetween, todayYmd, type DailyTimes, type MealOffsets } from './schedule';

type Rx = Schemas['Prescription'];

export function progressOf(r: Rx, today = todayYmd()): { day: number; of: number } | null {
  if (!r.startDate || !r.endDate || today < r.startDate || today > r.endDate) return null;
  return { day: daysBetween(r.startDate, today) + 1, of: daysBetween(r.startDate, r.endDate) + 1 };
}

export function MedicineRow({ rx, daily, offsets, onEdit }: { rx: Rx; daily: DailyTimes; offsets: MealOffsets; onEdit(): void }) {
  const { t, i18n } = useTranslation();
  const qc = useQueryClient();
  const status = useMutation({
    mutationFn: (s: 'active' | 'paused' | 'stopped') => call(api.POST('/medicine/prescriptions/{id}/status', { params: { path: { id: rx.id } }, body: { status: s } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine'] }),
  });
  const p = progressOf(rx);
  const st = rx.status ?? 'active';
  const title = [rx.name, rx.strengthText].filter(Boolean).join(' ');
  return (
    <Card className={cx('space-y-3 !p-4', st !== 'active' && 'opacity-80')}>
      <div className="flex flex-wrap items-start justify-between gap-2">
        <div>
          <p className="font-semibold">
            <span aria-hidden>💊 </span>{title}
            {rx.source === 'scan' && <span className="ml-2 rounded-full bg-sand-100 px-2 py-0.5 text-xs font-medium dark:bg-ink-950">{t('rx.fromScan')}</span>}
          </p>
          {rx.doseText && <p className="text-sm text-ink-700 dark:text-sand-200">{rx.doseText}{rx.instructionsText && ` · ${rx.instructionsText}`}</p>}
          {!rx.doseText && rx.instructionsText && <p className="text-sm text-ink-700 dark:text-sand-200">{rx.instructionsText}</p>}
        </div>
        <span className="rounded-full bg-sage-50 px-3 py-1 text-sm font-medium dark:bg-sage-900">
          {st === 'active' ? (p ? t('rx.dayOf', { day: p.day, of: p.of }) : t('rx.status.active')) : t(`rx.status.${st}`)}
        </span>
      </div>
      {st === 'active' && rx.phases && rx.startDate && <SchedulePreview phases={rx.phases} daily={daily} offsets={offsets} start={rx.startDate} />}
      {/* An older medicine (no start date): its reminder times, and its note as it was typed. */}
      {st === 'active' && !rx.startDate && rx.times.length > 0 && (
        <p className="text-sm text-ink-700 dark:text-sand-200">
          {[new Intl.ListFormat(i18n.language, { type: 'conjunction' }).format(rx.times.map((x) => clock12(x, i18n.language))), rx.note].filter(Boolean).join(' · ')}
        </p>
      )}
      <ErrorText error={status.error} />
      <div className="flex flex-wrap gap-2">
        {st !== 'stopped' && <Button variant="secondary" className="!min-h-11" onClick={onEdit}>{t('medicine.edit')}</Button>}
        {st === 'active' && <Button variant="ghost" className="!min-h-11" disabled={status.isPending} onClick={() => status.mutate('paused')}>{t('rx.pause')}</Button>}
        {st === 'paused' && <Button variant="ghost" className="!min-h-11" disabled={status.isPending} onClick={() => status.mutate('active')}>{t('rx.resume')}</Button>}
        {(st === 'active' || st === 'paused') && (
          <Button variant="ghost" className="!min-h-11 !text-rose-600 dark:!text-rose-100" disabled={status.isPending} onClick={() => { if (window.confirm(t('rx.stopConfirm', { name: rx.name }))) status.mutate('stopped'); }}>
            {t('rx.stop')}
          </Button>
        )}
      </div>
    </Card>
  );
}
