/**
 * Add or edit a medicine by hand (the same fields as checking a scanned line), and the medicine settings:
 * daily times, meal offsets, keeping photos, and scan consent.
 */
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../../api/client';
import { Button, ErrorText, Field, Input } from '../../../components/ui';
import { MedicineFields, emptyMed, type EditableMed } from './MedicineFields';
import { DEFAULT_DAILY, DEFAULT_OFFSETS, doseMissing, phasesReady, todayYmd, type DailyTimes, type MealOffsets } from './schedule';
import { useRxError } from './ScanPage';

type Rx = Schemas['Prescription'];
export const dialogCls = 'w-[min(40rem,calc(100vw-2rem))] max-h-[90vh] overflow-y-auto rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/40 dark:bg-ink-900 dark:text-sand-50';

export function useModal() {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => { ref.current?.showModal(); }, []);
  return ref;
}

/** The patient's daily times and meal offsets (defaults until loaded). */
export function useTiming() {
  const q = useQuery({ queryKey: ['medicine', 'settings'], queryFn: () => call(api.GET('/me/medicine-settings')) });
  return { settings: q.data, daily: q.data?.dailyTimes ?? DEFAULT_DAILY, offsets: q.data?.mealOffsets ?? DEFAULT_OFFSETS, error: q.error };
}

const fromRx = (r: Rx): EditableMed => ({
  name: r.name, form: r.form ?? null, strengthText: r.strengthText ?? '', doseText: r.doseText, instructionsText: r.instructionsText ?? '', phases: r.phases ?? null,
});

export function MedicineDialog({ initial, prefillName, onClose }: { initial?: Rx; prefillName?: string; onClose(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const ref = useModal();
  const errText = useRxError();
  const { daily, offsets } = useTiming();
  const [m, setM] = useState<EditableMed>(initial ? fromRx(initial) : emptyMed(prefillName));
  const [start, setStart] = useState(initial?.startDate ?? todayYmd());
  const ready = !!m.name.trim() && phasesReady(m.phases) && !doseMissing(m.doseText, m.phases ?? []);

  const save = useMutation({
    mutationFn: () => {
      const body = {
        name: m.name.trim(), doseText: m.doseText.trim(), form: m.form, strengthText: m.strengthText.trim() || null, instructionsText: m.instructionsText.trim() || null,
        phases: m.phases!, startDate: start, note: initial?.note ?? null, prescribedByNote: initial?.prescribedByNote ?? null,
      };
      return initial
        ? call(api.PUT('/medicine/prescriptions/{id}', { params: { path: { id: initial.id } }, body }))
        : call(api.POST('/medicine/prescriptions', { body }));
    },
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['medicine'] }); ref.current?.close(); },
  });
  const submit = (e: FormEvent) => { e.preventDefault(); if (ready) save.mutate(); };
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="med-title" className={dialogCls}>
      <form onSubmit={submit} className="space-y-4 p-6">
        <h2 id="med-title" className="text-xl font-semibold">{initial ? initial.name : t('medicine.addTitle')}</h2>
        <MedicineFields value={m} onChange={setM} daily={daily} offsets={offsets} start={start} idPrefix="med" />
        <Field label={t('rx.startDate')} htmlFor="med-start">
          <Input id="med-start" type="date" required value={start} onChange={(e) => setStart(e.target.value)} className="!w-48" />
        </Field>
        {!ready && m.name.trim() && doseMissing(m.doseText, m.phases ?? []) && <p className="text-sm" role="note"><span aria-hidden>⚠️ </span>{t('rx.needDose')}</p>}
        {initial && <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.editKeepsHistory')}</p>}
        <p className="text-sm text-ink-500">{t('medicine.warning')}</p>
        {save.error ? <p role="alert" className="rounded-xl bg-rose-50 px-4 py-3 text-sm text-rose-700 dark:bg-rose-700/20 dark:text-rose-100">{errText(save.error)}</p> : null}
        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variant="ghost" onClick={() => ref.current?.close()}>{t('common.cancel')}</Button>
          <Button type="submit" disabled={!ready || save.isPending}>{save.isPending ? t('common.saving') : t('medicine.save')}</Button>
        </div>
      </form>
    </dialog>
  );
}

/** Daily times, meal offsets, photos and consent. `firstTime`: asked once, the first time a scan is saved. */
export function MedicineSettingsDialog({ firstTime, onClose }: { firstTime?: boolean; onClose(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const ref = useModal();
  const { settings, error } = useTiming();
  const [daily, setDaily] = useState<DailyTimes | null>(null);
  const [offsets, setOffsets] = useState<MealOffsets | null>(null);
  const [keep, setKeep] = useState<boolean | null>(null);
  useEffect(() => {
    if (!settings) return;
    setDaily((d) => d ?? settings.dailyTimes);
    setOffsets((o) => o ?? settings.mealOffsets);
    setKeep((k) => k ?? settings.keepPrescriptionPhotos);
  }, [settings]);

  const save = useMutation({
    mutationFn: (body: Schemas['MedicineSettingsInput']) => call(api.PUT('/me/medicine-settings', { body })),
    onSuccess: (s) => { qc.setQueryData(['medicine', 'settings'], s); void qc.invalidateQueries({ queryKey: ['medicine'] }); },
  });
  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!daily || !offsets || keep === null) return;
    await save.mutateAsync({ dailyTimes: daily, mealOffsets: offsets, keepPrescriptionPhotos: keep, ...(firstTime && { timesChecked: true }) });
    ref.current?.close();
  };
  const slots = ['wake', 'breakfast', 'lunch', 'dinner', 'bedtime'] as const;
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="mset-title" className={dialogCls}>
      <form onSubmit={submit} className="space-y-5 p-6">
        <h2 id="mset-title" className="text-xl font-semibold">{firstTime ? t('rx.checkTimesTitle') : t('rx.settingsTitle')}</h2>
        <ErrorText error={error} />
        {firstTime && <p className="text-ink-700 dark:text-sand-200">{t('rx.checkTimesBody')}</p>}
        {daily && offsets && keep !== null && (
          <>
            <fieldset className="space-y-2">
              <legend className="font-semibold">{t('rx.dailyTimes')}</legend>
              <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.dailyTimesHint')}</p>
              <div className="grid gap-2 sm:grid-cols-2">
                {slots.map((s) => (
                  <label key={s} className="flex items-center justify-between gap-3 text-sm">
                    <span>{t(`rx.daily.${s}`)}</span>
                    <Input type="time" required className="!w-36" value={daily[s]} onChange={(e) => setDaily({ ...daily, [s]: e.target.value })} />
                  </label>
                ))}
              </div>
            </fieldset>
            <fieldset className="space-y-2">
              <legend className="font-semibold">{t('rx.mealOffsets')}</legend>
              <label className="flex items-center justify-between gap-3 text-sm">
                <span>{t('rx.offsetBefore')}</span>
                <Input type="number" min={0} max={120} required className="!w-28" value={offsets.before} onChange={(e) => setOffsets({ ...offsets, before: Math.max(0, Math.min(120, Number(e.target.value) || 0)) })} />
              </label>
              <label className="flex items-center justify-between gap-3 text-sm">
                <span>{t('rx.offsetAfter')}</span>
                <Input type="number" min={0} max={120} required className="!w-28" value={offsets.after} onChange={(e) => setOffsets({ ...offsets, after: Math.max(0, Math.min(120, Number(e.target.value) || 0)) })} />
              </label>
              <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.timingOnly')}</p>
            </fieldset>
            {!firstTime && (
              <fieldset className="space-y-3">
                <legend className="font-semibold">{t('rx.photosAndConsent')}</legend>
                <label className="flex min-h-11 items-center gap-3 text-sm">
                  <input type="checkbox" className="h-5 w-5" checked={keep} onChange={(e) => setKeep(e.target.checked)} />
                  {t('rx.keepPhotos')}
                </label>
                <ConsentRow at={settings?.scanConsentAt ?? null} onChange={(v) => save.mutate({ scanConsent: v })} busy={save.isPending} />
              </fieldset>
            )}
          </>
        )}
        <ErrorText error={save.error} />
        <div className="flex justify-end gap-2">
          {!firstTime && <Button type="button" variant="ghost" onClick={() => ref.current?.close()}>{t('common.cancel')}</Button>}
          <Button type="submit" disabled={save.isPending || !daily}>{firstTime ? t('rx.timesRight') : t('common.save')}</Button>
        </div>
      </form>
    </dialog>
  );
}

export function ConsentRow({ at, onChange, busy }: { at: string | null; onChange(v: boolean): void; busy: boolean }) {
  const { t, i18n } = useTranslation();
  return at ? (
    <div className="flex flex-wrap items-center justify-between gap-2 text-sm">
      <span>{t('rx.consentGiven', { date: new Date(at).toLocaleDateString(i18n.language, { day: 'numeric', month: 'long', year: 'numeric' }) })}</span>
      <Button type="button" variant="ghost" className="!text-rose-600 dark:!text-rose-100" disabled={busy} onClick={() => { if (window.confirm(t('rx.withdrawConfirm'))) onChange(false); }}>{t('rx.withdraw')}</Button>
    </div>
  ) : (
    <p className="text-sm text-ink-500 dark:text-sand-200">{t('rx.consentNone')}</p>
  );
}
