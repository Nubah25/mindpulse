/**
 * One scanned prescription: "Reading…" while the server reads it, a plain message if it couldn't, the review
 * (the most important screen: the patient checks every line before anything is saved), and afterwards the
 * prescription with its medicines and photo.
 */
import { useMemo, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { ApiError, api, call, type Schemas } from '../../../api/client';
import { Button, Card, ErrorText, Field, Input, cx } from '../../../components/ui';
import { MedicineDialog, MedicineSettingsDialog, dialogCls, useModal, useTiming } from './MedicineDialog';
import { MedicineFields, emptyMed, type EditableMed } from './MedicineFields';
import { MedicineRow } from './MedicineList';
import { PhotoViewer, type Region } from './PhotoViewer';
import { SchedulePreview, type FlagProps } from './ScheduleEditor';
import { addDays, dayLabel, doseMissing, phasesReady, photoExpiresSoon, todayYmd, type Field as RxField } from './schedule';
import { useRxError } from './ScanPage';

type Scan = Schemas['PrescriptionScan'];
type Rx = Schemas['Prescription'];

export function PrescriptionPage() {
  const { id = '' } = useParams();
  const { t, i18n } = useTranslation();
  const [saved, setSaved] = useState(false);
  const [askTimes, setAskTimes] = useState(false);
  const scan = useQuery({
    queryKey: ['medicine', 'scans', id],
    queryFn: () => call(api.GET('/medicine/prescription-scans/{id}', { params: { path: { id } } })),
    // While it is being read: ask again every 2 seconds (realtime is off on serverless hosting).
    refetchInterval: (q) => (q.state.data?.status === 'processing' ? 2000 : false),
  });
  const back = <Link to="/app/medicine" className="text-sm text-sage-700 hover:underline dark:text-sage-200">← {t('medicine.title')}</Link>;
  if (scan.error) return <div className="mx-auto max-w-2xl space-y-3">{back}<ErrorText error={scan.error} /></div>;
  if (!scan.data) return <div className="mx-auto max-w-2xl" role="status">{t('common.loading')}</div>;
  const s = scan.data;
  return (
    <div className="mx-auto max-w-5xl space-y-5">
      {back}
      {photoExpiresSoon(s.photoExpiresAt) && (
        <p role="note" className="rounded-2xl bg-amber-50 px-4 py-3 text-sm dark:bg-amber-900/20">
          <span aria-hidden>⚠️ </span>{t('rx.photoExpires', { date: new Date(s.photoExpiresAt!).toLocaleDateString(i18n.language, { weekday: 'short', day: 'numeric', month: 'short' }) })}
        </p>
      )}
      {s.status === 'processing' && <Reading />}
      {s.status === 'failed' && <Failed scan={s} />}
      {s.status === 'needs_review' && <Review scan={s} onSaved={(ask) => { setSaved(true); setAskTimes(ask); }} />}
      {s.status === 'confirmed' && <Detail scan={s} saved={saved} />}
      {/* Asked once, the first time a scan is saved (kept here: the review is gone once it is saved). */}
      {askTimes && <MedicineSettingsDialog firstTime onClose={() => setAskTimes(false)} />}
    </div>
  );
}

function Reading() {
  const { t } = useTranslation();
  return (
    <Card className="mx-auto max-w-xl space-y-4 text-center">
      <div aria-hidden className="mx-auto h-12 w-12 animate-spin rounded-full border-4 border-sage-200 border-t-sage-600 motion-reduce:animate-none" />
      <h1 role="status" className="text-xl font-semibold">{t('rx.reading')}</h1>
      <p className="text-ink-500 dark:text-sand-200">{t('rx.readingHint')}</p>
      <Link to="/app/medicine" className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-100 px-5 font-medium text-sage-900 dark:bg-sage-900 dark:text-sage-100">{t('rx.readingLeave')}</Link>
    </Card>
  );
}

function Failed({ scan }: { scan: Scan }) {
  const { t, i18n } = useTranslation();
  const code = scan.errorCode ?? 'internal';
  const del = useDeleteScan(scan.id);
  return (
    <Card className="mx-auto max-w-xl space-y-4">
      <h1 className="text-xl font-semibold">{t('rx.failTitle')}</h1>
      <p role="alert">{i18n.exists(`rx.fail.${code}`) ? t(`rx.fail.${code}`) : t('rx.fail.internal')}</p>
      <div className="grid gap-2 sm:grid-cols-2">
        <Link to="/app/medicine/scan" className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-600 px-5 font-medium text-white hover:bg-sage-700">{t('rx.tryAnother')}</Link>
        <Link to="/app/medicine?add=manual" className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-100 px-5 font-medium text-sage-900 dark:bg-sage-900 dark:text-sage-100">{t('rx.enterManually')}</Link>
      </div>
      <Button variant="ghost" className="!text-rose-600 dark:!text-rose-100" onClick={() => del.mutate(undefined)} disabled={del.isPending}>{t('rx.discardScan')}</Button>
    </Card>
  );
}

function useDeleteScan(id: string) {
  const qc = useQueryClient();
  const nav = useNavigate();
  return useMutation({
    mutationFn: (stopMedicines?: boolean) =>
      call(api.DELETE('/medicine/prescription-scans/{id}', { params: { path: { id }, query: stopMedicines === undefined ? {} : { stopMedicines: String(stopMedicines) as 'true' | 'false' } } })),
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['medicine'] }); nav('/app/medicine', { replace: true }); },
  });
}

// ───────────── review ─────────────

interface CardState {
  key: string;
  draftId?: string;
  m: EditableMed;
  flags: RxField[];
  checked: RxField[];
  confirmed: boolean;
  removed: boolean;
  region: Region | null;
}

const cardReady = (c: CardState) => !!c.m.name.trim() && phasesReady(c.m.phases) && !doseMissing(c.m.doseText, c.m.phases ?? []) && c.flags.every((f) => c.checked.includes(f));

function Review({ scan, onSaved }: { scan: Scan; onSaved(askTimes: boolean): void }) {
  const { t, i18n } = useTranslation();
  const qc = useQueryClient();
  const errText = useRxError();
  const { settings, daily, offsets } = useTiming();
  const draft = scan.draft!;
  const [cards, setCards] = useState<CardState[]>(() =>
    draft.medicines.map((d) => ({
      key: d.id, draftId: d.id, flags: d.flags, checked: [], confirmed: false, removed: false, region: d.region ?? null,
      m: { name: d.name, form: d.form ?? null, strengthText: d.strengthText, doseText: d.doseText, instructionsText: d.instructionsText, phases: d.phases ?? null },
    })),
  );
  const today = todayYmd();
  const [start, setStart] = useState(today);
  const [doctor, setDoctor] = useState(draft.doctorName);
  const [prescribedOn, setPrescribedOn] = useState(draft.prescribedOn ?? '');
  const [focus, setFocus] = useState<Region | null>(null);
  const cardRefs = useRef<Record<string, HTMLElement | null>>({});

  const patch = (key: string, p: Partial<CardState>) => setCards((cs) => cs.map((c) => (c.key === key ? { ...c, ...p } : c)));
  const live = cards.filter((c) => !c.removed);
  const canSave = live.length > 0 && live.every((c) => c.confirmed);
  const recent = prescribedOn && prescribedOn <= today && prescribedOn >= addDays(today, -3) && prescribedOn !== start;

  const save = useMutation({
    mutationFn: () =>
      call(api.POST('/medicine/prescription-scans/{id}/confirm', {
        params: { path: { id: scan.id } },
        body: {
          startDate: start, doctorName: doctor.trim() || null, prescribedOn: prescribedOn || null,
          medicines: live.map((c) => ({
            ...(c.draftId && { draftId: c.draftId }), name: c.m.name.trim(), form: c.m.form, strengthText: c.m.strengthText.trim(), doseText: c.m.doseText.trim(),
            instructionsText: c.m.instructionsText.trim(), phases: c.m.phases!, confirmed: true, checked: c.checked,
          })),
        },
      })),
    onSuccess: (res) => {
      onSaved(!settings?.timesCheckedAt);
      qc.setQueryData(['medicine', 'scans', scan.id], res.scan);
      void qc.invalidateQueries({ queryKey: ['medicine'] });
    },
    onError: (e) => {
      // A highlighted field that wasn't looked at: open that card again and go to it.
      if (e instanceof ApiError && e.code === 'unchecked_fields') {
        const first = live.find((c) => !c.flags.every((f) => c.checked.includes(f)));
        if (first) { patch(first.key, { confirmed: false }); cardRefs.current[first.key]?.scrollIntoView({ behavior: 'smooth', block: 'start' }); }
      }
    },
  });

  return (
    <div className="space-y-5">
      <header>
        <h1 className="text-2xl font-semibold text-sage-800 dark:text-sage-100">{t('rx.reviewTitle')}</h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">{t('rx.reviewIntro')}</p>
        {draft.unreadableLines > 0 && <p className="mt-2 text-sm" role="note"><span aria-hidden>⚠️ </span>{t('rx.unreadable', { count: draft.unreadableLines })}</p>}
      </header>

      <div className="grid gap-5 lg:grid-cols-[minmax(0,5fr)_minmax(0,6fr)]">
        <div className="lg:sticky lg:top-4 lg:self-start">
          {scan.photosDeleted ? <p className="text-sm text-ink-500">{t('rx.photoGone')}</p> : <PhotoViewer scanId={scan.id} pages={scan.pages} focus={focus} />}
        </div>

        <div className="space-y-4">
          <Card className="space-y-3 !p-4">
            <div className="grid gap-3 sm:grid-cols-2">
              <Field label={<>{t('rx.doctor')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor="rv-doctor">
                <Input id="rv-doctor" maxLength={200} value={doctor} onChange={(e) => setDoctor(e.target.value)} />
              </Field>
              <Field label={<>{t('rx.prescribedOn')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor="rv-date" hint={draft.dateWritten ? t('rx.dateAsWritten', { date: draft.dateWritten }) : undefined}>
                <Input id="rv-date" type="date" max={today} value={prescribedOn} onChange={(e) => setPrescribedOn(e.target.value)} />
              </Field>
            </div>
            <Field label={t('rx.startDate')} htmlFor="rv-start">
              <Input id="rv-start" type="date" required value={start} onChange={(e) => setStart(e.target.value || today)} className="!w-48" />
            </Field>
            {recent && <Button variant="secondary" onClick={() => setStart(prescribedOn)}>{t('rx.startFromPrescription', { date: dayLabel(prescribedOn, i18n.language) })}</Button>}
          </Card>

          {cards.map((c, i) => (
            <section key={c.key} ref={(el) => { cardRefs.current[c.key] = el; }} aria-label={t('rx.cardLabel', { n: i + 1, name: c.m.name || t('rx.newMedicine') })}>
              <ReviewCard
                card={c} start={start} daily={daily} offsets={offsets}
                onChange={(p) => patch(c.key, p)}
                onFocusField={() => c.region && setFocus({ ...c.region })}
              />
            </section>
          ))}
          <Button variant="secondary" block onClick={() => setCards((cs) => [...cs, { key: crypto.randomUUID(), m: emptyMed(), flags: [], checked: [], confirmed: false, removed: false, region: null }])}>
            {t('rx.addMissed')}
          </Button>

          <div className="sticky bottom-0 space-y-3 rounded-t-3xl bg-white/95 p-4 shadow-[0_-8px_24px_rgba(0,0,0,0.06)] backdrop-blur dark:bg-ink-950/95">
            <p className="text-sm text-ink-700 dark:text-sand-200"><span aria-hidden>ⓘ </span>{t('rx.disclaimer')}</p>
            {save.error ? <p role="alert" className="rounded-xl bg-rose-50 px-4 py-3 text-sm text-rose-700 dark:bg-rose-700/20 dark:text-rose-100">{errText(save.error)}</p> : null}
            {!canSave && <p className="text-sm text-ink-500" id="save-why">{t('rx.saveWhy', { left: live.filter((c) => !c.confirmed).length })}</p>}
            <Button block disabled={!canSave || save.isPending} aria-describedby={canSave ? undefined : 'save-why'} onClick={() => save.mutate()}>
              {save.isPending ? t('common.saving') : t('rx.saveAndRemind')}
            </Button>
          </div>
        </div>
      </div>
    </div>
  );
}

function ReviewCard({ card, start, daily, offsets, onChange, onFocusField }: {
  card: CardState; start: string; daily: Schemas['MedicineDailyTimes']; offsets: Schemas['MedicineMealOffsets'];
  onChange(p: Partial<CardState>): void; onFocusField(): void;
}) {
  const { t } = useTranslation();
  const flags: FlagProps = useMemo(() => ({
    flagged: (f) => card.flags.includes(f),
    checked: (f) => card.checked.includes(f),
    touch: (f) => { if (card.flags.includes(f) && !card.checked.includes(f)) onChange({ checked: [...card.checked, f] }); },
  }), [card.flags, card.checked, onChange]);
  const title = [card.m.name, card.m.strengthText].filter(Boolean).join(' ') || t('rx.newMedicine');

  if (card.removed) {
    return (
      <div className="flex items-center justify-between gap-2 rounded-2xl bg-sand-100 px-4 py-3 text-sm dark:bg-ink-900">
        <span>{t('rx.removed', { name: title })}</span>
        <Button variant="ghost" className="!min-h-10" onClick={() => onChange({ removed: false })}>{t('rx.undo')}</Button>
      </div>
    );
  }
  if (card.confirmed) {
    return (
      <Card className="space-y-2 !p-4">
        <p className="font-semibold"><span aria-hidden>✓ </span>{title}</p>
        {card.m.doseText && <p className="text-sm">{card.m.doseText}{card.m.instructionsText && ` · ${card.m.instructionsText}`}</p>}
        {card.m.phases && <SchedulePreview phases={card.m.phases} daily={daily} offsets={offsets} start={start} />}
        <div className="flex gap-2">
          <Button variant="secondary" className="!min-h-11" onClick={() => onChange({ confirmed: false })}>{t('medicine.edit')}</Button>
          <Button variant="ghost" className="!min-h-11 !text-rose-600 dark:!text-rose-100" onClick={() => onChange({ removed: true, confirmed: false })}>{t('rx.remove')}</Button>
        </div>
      </Card>
    );
  }
  const left = card.flags.filter((f) => !card.checked.includes(f)).length;
  const ready = cardReady(card);
  return (
    <Card className={cx('space-y-4 !p-4', left > 0 && 'ring-2 ring-amber-200 dark:ring-amber-800')}>
      <div className="flex flex-wrap items-center justify-between gap-2">
        <h2 className="font-semibold">{title}</h2>
        {left > 0 && <span className="text-sm" role="note"><span aria-hidden>⚠️ </span>{t('rx.toCheck', { count: left })}</span>}
      </div>
      <MedicineFields
        value={card.m} onChange={(m) => onChange({ m })} daily={daily} offsets={offsets} start={start} flags={flags}
        onFocusField={onFocusField} idPrefix={`card-${card.key}`}
      />
      {!ready && <p className="text-sm text-ink-500" id={`why-${card.key}`}>{left > 0 ? t('rx.checkFirst') : doseMissing(card.m.doseText, card.m.phases ?? []) ? t('rx.needDose') : t('rx.needSchedule')}</p>}
      <div className="flex flex-wrap gap-2">
        <Button className="!min-h-11" disabled={!ready} aria-describedby={ready ? undefined : `why-${card.key}`} onClick={() => onChange({ confirmed: true })}>{t('rx.looksRight')}</Button>
        <Button variant="ghost" className="!min-h-11 !text-rose-600 dark:!text-rose-100" onClick={() => onChange({ removed: true })}>{t('rx.remove')}</Button>
      </div>
    </Card>
  );
}

// ───────────── after saving ─────────────

function Detail({ scan, saved }: { scan: Scan; saved: boolean }) {
  const { t, i18n } = useTranslation();
  const qc = useQueryClient();
  const { daily, offsets } = useTiming();
  const [editing, setEditing] = useState<Rx | null>(null);
  const [deleting, setDeleting] = useState(false);
  const rx = useQuery({ queryKey: ['medicine', 'rx'], queryFn: () => call(api.GET('/medicine/prescriptions')) });
  const meds = (rx.data ?? []).filter((r) => r.scanId === scan.id);
  const dropPhoto = useMutation({
    mutationFn: () => call(api.DELETE('/medicine/prescription-scans/{id}/images', { params: { path: { id: scan.id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine'] }),
  });
  return (
    <div className="space-y-5">
      <header>
        <h1 className="text-2xl font-semibold text-sage-800 dark:text-sage-100">{scan.doctorName ? t('rx.fromDoctor', { name: scan.doctorName }) : t('rx.prescription')}</h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">
          {[scan.prescribedOn && t('rx.writtenOn', { date: dayLabel(scan.prescribedOn, i18n.language, false) }), scan.confirmedAt && t('rx.savedOn', { date: new Date(scan.confirmedAt).toLocaleDateString(i18n.language, { day: 'numeric', month: 'short' }) })].filter(Boolean).join(' · ')}
        </p>
      </header>
      {saved && <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 font-medium text-sage-800 dark:bg-sage-900 dark:text-sage-100"><span aria-hidden>🌿 </span>{t('rx.allSet')}</p>}

      <div className="grid gap-5 lg:grid-cols-[minmax(0,5fr)_minmax(0,6fr)]">
        <div className="space-y-2">
          {scan.photosDeleted ? (
            <p className="rounded-2xl bg-sand-100 px-4 py-3 text-sm dark:bg-ink-900">{t('rx.photoDeleted')}</p>
          ) : (
            <>
              <PhotoViewer scanId={scan.id} pages={scan.pages} />
              <ErrorText error={dropPhoto.error} />
              <Button variant="ghost" className="!text-rose-600 dark:!text-rose-100" disabled={dropPhoto.isPending} onClick={() => { if (window.confirm(t('rx.deletePhotoConfirm'))) dropPhoto.mutate(); }}>{t('rx.deletePhoto')}</Button>
            </>
          )}
        </div>
        <div className="space-y-3">
          <ErrorText error={rx.error} />
          {meds.map((m) => <MedicineRow key={m.id} rx={m} daily={daily} offsets={offsets} onEdit={() => setEditing(m)} />)}
          {rx.data && meds.length === 0 && <p className="text-ink-500">{t('rx.noMedsLeft')}</p>}
          <p className="rounded-2xl bg-sand-100 px-4 py-3 text-sm text-ink-700 dark:bg-ink-900 dark:text-sand-200"><span aria-hidden>ⓘ </span>{t('rx.disclaimer')}</p>
          <Button variant="ghost" className="!text-rose-600 dark:!text-rose-100" onClick={() => setDeleting(true)}>{t('rx.deletePrescription')}</Button>
        </div>
      </div>
      {editing && <MedicineDialog initial={editing} onClose={() => setEditing(null)} />}
      {deleting && <DeleteDialog scanId={scan.id} hasMeds={meds.some((m) => m.status === 'active' || m.status === 'paused')} onClose={() => setDeleting(false)} />}
    </div>
  );
}

function DeleteDialog({ scanId, hasMeds, onClose }: { scanId: string; hasMeds: boolean; onClose(): void }) {
  const { t } = useTranslation();
  const ref = useModal();
  const [stop, setStop] = useState<boolean | null>(hasMeds ? null : false);
  const del = useDeleteScan(scanId);
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="del-title" className={dialogCls}>
      <div className="space-y-4 p-6">
        <h2 id="del-title" className="text-xl font-semibold">{t('rx.deletePrescription')}</h2>
        <p>{t('rx.deleteBody')}</p>
        {hasMeds && (
          <fieldset className="space-y-2">
            <legend className="font-medium">{t('rx.deleteMedsQuestion')}</legend>
            {[true, false].map((v) => (
              <label key={String(v)} className="flex min-h-11 items-center gap-3">
                <input type="radio" name="stopmeds" className="h-5 w-5" checked={stop === v} onChange={() => setStop(v)} />
                {v ? t('rx.deleteStopMeds') : t('rx.deleteKeepMeds')}
              </label>
            ))}
          </fieldset>
        )}
        <ErrorText error={del.error} />
        <div className="flex justify-end gap-2">
          <Button variant="ghost" onClick={() => ref.current?.close()}>{t('common.cancel')}</Button>
          <Button variant="danger" disabled={stop === null || del.isPending} onClick={() => del.mutate(stop!)}>{t('rx.deleteConfirm')}</Button>
        </div>
      </div>
    </dialog>
  );
}
