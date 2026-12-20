/**
 * One medicine's fields — name, form, strength, dose, schedule, instructions — exactly as written. The same form
 * checks a scanned line and adds a medicine by hand. Nothing here computes, converts or suggests a dose or a name.
 */
import { useTranslation } from 'react-i18next';
import { Field as FormField, Input } from '../../../components/ui';
import { Flag, ScheduleEditor, noFlags, type FlagProps } from './ScheduleEditor';
import { FORMS, fullPhase, type DailyTimes, type Field, type Form, type MealOffsets, type Phase } from './schedule';

export interface EditableMed {
  name: string;
  form: Form | null;
  strengthText: string;
  doseText: string;
  instructionsText: string;
  /** Null: the schedule couldn't be read; the patient sets it. */
  phases: Phase[] | null;
}

export const emptyMed = (name = ''): EditableMed => ({
  name, form: null, strengthText: '', doseText: '', instructionsText: '', phases: [fullPhase({ slots: { morning: '' }, duration: null })],
});

const selectCls = 'min-h-12 w-full rounded-2xl border border-sand-200 bg-white px-3 dark:border-ink-700 dark:bg-ink-950';

export function MedicineFields({
  value, onChange, daily, offsets, start, flags = noFlags, onFocusField, idPrefix,
}: {
  value: EditableMed; onChange(m: EditableMed): void; daily: DailyTimes; offsets: MealOffsets; start: string;
  flags?: FlagProps; onFocusField?(f: Field): void; idPrefix: string;
}) {
  const { t } = useTranslation();
  const set = (p: Partial<EditableMed>, f?: Field) => { if (f) flags.touch(f); onChange({ ...value, ...p }); };
  const focus = (f: Field) => () => onFocusField?.(f);
  const id = (s: string) => `${idPrefix}-${s}`;
  return (
    <div className="space-y-3">
      <Flag on={flags.flagged('name')} done={flags.checked('name')} onOk={() => flags.touch('name')} label={t('rx.field.name')}>
        <FormField label={t('rx.field.name')} htmlFor={id('name')} hint={t('rx.asWritten')}>
          <Input id={id('name')} required maxLength={120} value={value.name} onFocus={focus('name')} onChange={(e) => set({ name: e.target.value }, 'name')} />
        </FormField>
      </Flag>
      <div className="grid gap-3 sm:grid-cols-2">
        <Flag on={flags.flagged('form')} done={flags.checked('form')} onOk={() => flags.touch('form')} label={t('rx.field.form')}>
          <FormField label={t('rx.field.form')} htmlFor={id('form')}>
            <select id={id('form')} className={selectCls} value={value.form ?? ''} onFocus={focus('form')} onChange={(e) => set({ form: (e.target.value || null) as Form | null }, 'form')}>
              <option value="">{t('rx.formNone')}</option>
              {FORMS.map((f) => <option key={f} value={f}>{t(`rx.form.${f}`)}</option>)}
            </select>
          </FormField>
        </Flag>
        <Flag on={flags.flagged('strength')} done={flags.checked('strength')} onOk={() => flags.touch('strength')} label={t('rx.field.strength')}>
          <FormField label={<>{t('rx.field.strength')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor={id('strength')}>
            <Input id={id('strength')} maxLength={60} placeholder={t('rx.strengthPlaceholder')} value={value.strengthText} onFocus={focus('strength')} onChange={(e) => set({ strengthText: e.target.value }, 'strength')} />
          </FormField>
        </Flag>
      </div>
      <Flag on={flags.flagged('dose')} done={flags.checked('dose')} onOk={() => flags.touch('dose')} label={t('rx.field.dose')}>
        <FormField label={t('rx.field.dose')} htmlFor={id('dose')} hint={t('rx.doseHint')}>
          <Input id={id('dose')} maxLength={120} placeholder={t('rx.dosePlaceholder')} value={value.doseText} onFocus={focus('dose')} onChange={(e) => set({ doseText: e.target.value }, 'dose')} />
        </FormField>
      </Flag>

      {value.phases ? (
        <div onFocusCapture={focus('frequency')}>
          <ScheduleEditor phases={value.phases} onChange={(phases) => set({ phases })} daily={daily} offsets={offsets} start={start} flags={flags} idPrefix={id('sched')} />
        </div>
      ) : (
        <div className="space-y-2 rounded-2xl bg-amber-50 p-3 text-sm ring-2 ring-amber-300 dark:bg-amber-900/20 dark:ring-amber-700">
          <p role="note"><span aria-hidden>⚠️ </span>{t('rx.scheduleUnread')}</p>
          <button type="button" className="min-h-11 rounded-xl bg-white px-4 font-medium dark:bg-ink-900" onClick={() => set({ phases: [fullPhase({ slots: { morning: '' } })] }, 'frequency')}>
            {t('rx.setSchedule')}
          </button>
        </div>
      )}

      <FormField label={<>{t('rx.field.instructions')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor={id('instr')} hint={t('rx.asWritten')}>
        <Input id={id('instr')} maxLength={240} placeholder={t('rx.instructionsPlaceholder')} value={value.instructionsText} onChange={(e) => set({ instructionsText: e.target.value })} />
      </FormField>
    </div>
  );
}
