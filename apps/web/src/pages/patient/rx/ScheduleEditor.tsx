/**
 * The schedule part of a medicine: one or more parts ("then …" for a taper), each saying when, with or without
 * food, how often and for how long. Shared by the scan review and manual entry. Timing only — doses are text.
 */
import { useId, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { Button, Input, cx } from '../../../components/ui';
import {
  MEALS, SLOTS, clock12, dayLabel, endOf, fullPhase, phaseRanges, phaseTimes, reminderCount,
  type DailyTimes, type Field, type MealOffsets, type Phase, type Slot,
} from './schedule';

const selectCls = 'min-h-12 rounded-2xl border border-sand-200 bg-white px-3 dark:border-ink-700 dark:bg-ink-950';

/** A highlighted field the reader was unsure about: text and an icon, never colour alone. */
export function Flag({ on, done, onOk, label, children }: { on: boolean; done: boolean; onOk(): void; label: string; children: ReactNode }) {
  const { t } = useTranslation();
  if (!on) return <>{children}</>;
  return (
    <div className={cx('space-y-2 rounded-2xl p-3 ring-2', done ? 'ring-sage-200 dark:ring-sage-800' : 'bg-amber-50 ring-amber-300 dark:bg-amber-900/20 dark:ring-amber-700')}>
      <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
        <span className="font-medium" role={done ? undefined : 'note'}>
          <span aria-hidden>{done ? '✓ ' : '⚠️ '}</span>
          {done ? t('rx.checked', { field: label }) : t('rx.pleaseCheck', { field: label })}
        </span>
        {!done && (
          <Button type="button" variant="secondary" className="!min-h-10 !px-3 text-sm" onClick={onOk} aria-label={t('rx.thisIsRightFor', { field: label })}>
            {t('rx.thisIsRight')}
          </Button>
        )}
      </div>
      {children}
    </div>
  );
}

export interface FlagProps {
  flagged(f: Field): boolean;
  checked(f: Field): boolean;
  touch(f: Field): void;
}
export const noFlags: FlagProps = { flagged: () => false, checked: () => true, touch: () => undefined };

export function ScheduleEditor({
  phases, onChange, daily, offsets, start, flags = noFlags, idPrefix,
}: { phases: Phase[]; onChange(p: Phase[]): void; daily: DailyTimes; offsets: MealOffsets; start: string; flags?: FlagProps; idPrefix?: string }) {
  const { t } = useTranslation();
  const set = (i: number, p: Partial<Phase>, field?: Field) => {
    if (field) flags.touch(field);
    onChange(phases.map((x, j) => (j === i ? { ...fullPhase(x), ...p } : x)));
  };
  const addPhase = () => {
    // "Then …": the part before needs a length first (a week, which the patient can change).
    const prev = phases.map((p, j) => (j === phases.length - 1 && !p.duration ? { ...fullPhase(p), duration: { n: 7, unit: 'day' as const } } : p));
    onChange([...prev, fullPhase({ slots: { night: '' } })]);
  };
  return (
    <div className="space-y-3">
      {phases.map((p, i) => (
        <PhaseEditor
          key={i} index={i} count={phases.length} phase={fullPhase(p)} daily={daily} offsets={offsets} flags={flags} idPrefix={idPrefix ?? 'ph'}
          isLast={i === phases.length - 1} onSet={(x, f) => set(i, x, f)} onRemove={() => onChange(phases.filter((_, j) => j !== i))}
        />
      ))}
      {phases.length < 6 && <Button type="button" variant="ghost" onClick={addPhase}>{t('rx.addPhase')}</Button>}
      <SchedulePreview phases={phases} daily={daily} offsets={offsets} start={start} />
    </div>
  );
}

function PhaseEditor({
  index, count, phase, daily, offsets, flags, isLast, onSet, onRemove, idPrefix,
}: {
  index: number; count: number; phase: Required<Phase>; daily: DailyTimes; offsets: MealOffsets; flags: FlagProps; isLast: boolean; idPrefix: string;
  onSet(p: Partial<Phase>, f?: Field): void; onRemove(): void;
}) {
  const { t, i18n } = useTranslation();
  const uid = `${idPrefix}-${index}-${useId()}`;
  const mode = phase.asNeeded ? 'asNeeded' : phase.times.length ? 'times' : 'slots';
  const toggleSlot = (s: Slot) => {
    const slots = { ...phase.slots };
    const slotTimes = { ...phase.slotTimes };
    if (s in slots) { delete slots[s]; delete slotTimes[s]; } else slots[s] = '';
    onSet({ slots, slotTimes }, 'frequency');
  };
  return (
    <fieldset className="space-y-3 rounded-2xl border border-sand-200 p-4 dark:border-ink-700">
      <legend className="px-1 text-sm font-semibold">{count > 1 ? (index === 0 ? t('rx.phaseFirst') : t('rx.phaseThen', { n: index + 1 })) : t('rx.when')}</legend>

      <Flag on={flags.flagged('frequency')} done={flags.checked('frequency')} onOk={() => flags.touch('frequency')} label={t('rx.field.frequency')}>
        <div role="radiogroup" aria-label={t('rx.when')} className="flex flex-wrap gap-2">
          {(['slots', 'times', 'asNeeded'] as const).map((m) => (
            <label key={m} className={cx('inline-flex min-h-11 cursor-pointer items-center gap-2 rounded-full border-2 px-4 text-sm', mode === m ? 'border-sage-400 bg-sage-50 dark:bg-sage-900' : 'border-sand-200 dark:border-ink-700')}>
              <input
                type="radio" name={`${uid}-mode`} className="sr-only" checked={mode === m}
                onChange={() => onSet(m === 'asNeeded' ? { asNeeded: true, times: [], slots: {} } : m === 'times' ? { asNeeded: false, slots: {}, slotTimes: {}, times: ['08:00'] } : { asNeeded: false, times: [], slots: { morning: '' } }, 'frequency')}
              />
              {t(`rx.mode.${m}`)}
            </label>
          ))}
        </div>

        {mode === 'slots' && (
          <ul className="space-y-2">
            {SLOTS.map((s) => {
              const on = s in phase.slots;
              const auto = phaseTimes({ ...phase, slotTimes: {}, slots: { [s]: '' } }, daily, offsets)[0];
              return (
                <li key={s} className="flex flex-wrap items-center gap-2">
                  <label className="inline-flex min-h-11 min-w-32 cursor-pointer items-center gap-2">
                    <input type="checkbox" className="h-5 w-5" checked={on} onChange={() => toggleSlot(s)} />
                    {t(`rx.slot.${s}`)}
                  </label>
                  {on && (
                    <>
                      <Input
                        aria-label={t('rx.slotDose', { slot: t(`rx.slot.${s}`) })} placeholder={t('rx.slotDosePlaceholder')} maxLength={40} className="!w-36"
                        value={phase.slots[s] ?? ''} onChange={(e) => onSet({ slots: { ...phase.slots, [s]: e.target.value } }, 'dose')}
                      />
                      <Input
                        type="time" aria-label={t('rx.slotTime', { slot: t(`rx.slot.${s}`) })} className="!w-36"
                        value={phase.slotTimes[s] ?? auto} onChange={(e) => onSet({ slotTimes: { ...phase.slotTimes, [s]: e.target.value } })}
                      />
                      {phase.slotTimes[s] && (
                        <Button type="button" variant="ghost" className="!min-h-10 !px-2 text-sm" onClick={() => { const x = { ...phase.slotTimes }; delete x[s]; onSet({ slotTimes: x }); }}>
                          {t('rx.useMyTimes')}
                        </Button>
                      )}
                    </>
                  )}
                </li>
              );
            })}
          </ul>
        )}

        {mode === 'times' && (
          <div className="space-y-2">
            {phase.times.map((tm, j) => (
              <div key={j} className="flex gap-2">
                <Input type="time" required aria-label={`${t('medicine.times')} ${j + 1}`} className="!w-40" value={tm} onChange={(e) => onSet({ times: phase.times.map((v, k) => (k === j ? e.target.value : v)) }, 'frequency')} />
                {phase.times.length > 1 && <Button type="button" variant="ghost" aria-label={t('medicine.removeTime')} onClick={() => onSet({ times: phase.times.filter((_, k) => k !== j) }, 'frequency')}>✕</Button>}
              </div>
            ))}
            {phase.times.length < 6 && <Button type="button" variant="ghost" onClick={() => onSet({ times: [...phase.times, '20:00'] }, 'frequency')}>{t('medicine.addTime')}</Button>}
          </div>
        )}
        {mode === 'asNeeded' && <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.asNeededHint')}</p>}
      </Flag>

      {mode !== 'asNeeded' && (
        <>
          <Flag on={flags.flagged('meal')} done={flags.checked('meal')} onOk={() => flags.touch('meal')} label={t('rx.field.meal')}>
            <label className="flex flex-wrap items-center gap-2 text-sm">
              <span className="min-w-24 font-medium">{t('rx.field.meal')}</span>
              <select className={selectCls} value={phase.meal} onChange={(e) => onSet({ meal: e.target.value as Phase['meal'] }, 'meal')}>
                {MEALS.map((m) => <option key={m} value={m}>{t(`rx.meal.${m}`)}</option>)}
              </select>
            </label>
          </Flag>

          <Flag on={flags.flagged('weekday')} done={flags.checked('weekday')} onOk={() => flags.touch('weekday')} label={t('rx.field.weekday')}>
            <div className="flex flex-wrap items-center gap-2 text-sm">
              <label className="flex items-center gap-2">
                <span className="min-w-24 font-medium">{t('rx.repeat')}</span>
                <select
                  className={selectCls} value={phase.repeat}
                  onChange={(e) => onSet({ repeat: e.target.value as Phase['repeat'], weekday: e.target.value === 'weekly' ? (phase.weekday ?? 5) : null }, 'frequency')}
                >
                  {(['daily', 'alternate', 'weekly'] as const).map((r) => <option key={r} value={r}>{t(`rx.repeatOpt.${r}`)}</option>)}
                </select>
              </label>
              {phase.repeat === 'weekly' && (
                <select aria-label={t('rx.field.weekday')} className={selectCls} value={phase.weekday ?? ''} onChange={(e) => onSet({ weekday: Number(e.target.value) }, 'weekday')}>
                  {[0, 1, 2, 3, 4, 5, 6].map((d) => (
                    <option key={d} value={d}>{new Date(Date.UTC(2026, 11, 20 + d)).toLocaleDateString(i18n.language, { weekday: 'long', timeZone: 'UTC' })}</option>
                  ))}
                </select>
              )}
            </div>
          </Flag>
        </>
      )}

      <Flag on={flags.flagged('duration')} done={flags.checked('duration')} onOk={() => flags.touch('duration')} label={t('rx.field.duration')}>
        <div className="flex flex-wrap items-center gap-2 text-sm">
          <span className="min-w-24 font-medium">{t('rx.field.duration')}</span>
          {phase.duration ? (
            <>
              <Input
                type="number" min={1} max={366} inputMode="numeric" aria-label={t('rx.durationNumber')} className="!w-24"
                value={phase.duration.n} onChange={(e) => onSet({ duration: { ...phase.duration!, n: Math.max(1, Math.min(366, Number(e.target.value) || 1)) } }, 'duration')}
              />
              <select aria-label={t('rx.durationUnit')} className={selectCls} value={phase.duration.unit} onChange={(e) => onSet({ duration: { ...phase.duration!, unit: e.target.value as 'day' } }, 'duration')}>
                {(['day', 'week', 'month'] as const).map((u) => <option key={u} value={u}>{t(`rx.unit.${u}`)}</option>)}
              </select>
            </>
          ) : (
            <span>{t('rx.continue')}</span>
          )}
          {isLast && (
            <label className="inline-flex min-h-11 items-center gap-2">
              <input type="checkbox" className="h-5 w-5" checked={!phase.duration} onChange={(e) => onSet({ duration: e.target.checked ? null : { n: 7, unit: 'day' } }, 'duration')} />
              {t('rx.continueNoEnd')}
            </label>
          )}
        </div>
      </Flag>

      {count > 1 && <Button type="button" variant="ghost" className="!text-rose-600 dark:!text-rose-100" onClick={onRemove}>{t('rx.removePhase')}</Button>}
    </fieldset>
  );
}

/** "Starts Sun 20 Dec · 8:00 AM and 9:00 PM · for 7 days · 14 reminders" — the schedule in plain words. */
export function SchedulePreview({ phases, daily, offsets, start }: { phases: Phase[]; daily: DailyTimes; offsets: MealOffsets; start: string }) {
  const { t, i18n } = useTranslation();
  const lang = i18n.language;
  const lines = phaseRanges(phases, start).map(({ phase, start: from, end }, i) => {
    const f = fullPhase(phase);
    const times = phaseTimes(f, daily, offsets).map((x) => clock12(x, lang));
    const when = f.asNeeded ? t('rx.mode.asNeeded') : times.length ? new Intl.ListFormat(lang, { type: 'conjunction' }).format(times) : '—';
    const repeat = f.repeat === 'daily' ? '' : f.repeat === 'alternate' ? t('rx.repeatOpt.alternate') : new Date(Date.UTC(2026, 11, 20 + (f.weekday ?? 0))).toLocaleDateString(lang, { weekday: 'long', timeZone: 'UTC' });
    const length = end ? t('rx.forDays', { count: Math.round((Date.parse(end) - Date.parse(from)) / 86_400_000) + 1 }) : t('rx.continue');
    return [i === 0 ? t('rx.startsOn', { date: dayLabel(from, lang) }) : t('rx.thenFrom', { date: dayLabel(from, lang) }), when, repeat, length].filter(Boolean).join(' · ');
  });
  const count = reminderCount(phases, start, daily, offsets);
  const end = endOf(phases, start);
  return (
    <div className="rounded-2xl bg-sage-50 px-4 py-3 text-sm dark:bg-sage-900" aria-live="polite">
      {lines.map((l, i) => <p key={i}>{l}</p>)}
      <p className="mt-1 text-ink-500 dark:text-sand-200">
        {count === null ? t('rx.noEnd') : [t('rx.reminders', { count }), end && t('rx.lastDay', { date: dayLabel(end, lang) })].filter(Boolean).join(' · ')}
      </p>
    </div>
  );
}
