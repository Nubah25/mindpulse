import { useEffect, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, authFetch, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, cx } from '../../components/ui';
import { MedicineDialog, MedicineSettingsDialog, dialogCls as rxDialogCls, useModal as useRxModal, useTiming } from './rx/MedicineDialog';
import { MedicineRow } from './rx/MedicineList';
import { clock12, dayLabel, photoExpiresSoon } from './rx/schedule';

type Dose = Schemas['Dose'];
type Rx = Schemas['Prescription'];

/** Opens one of the patient's older uploads in a new tab (fetched with their session; never cached). */
async function openUpload(id: string) {
  const tab = window.open('', '_blank'); // opened now, while the click still counts, so it isn't blocked
  const res = await authFetch(`/medicine/uploads/${id}/file`);
  if (!res.ok) { tab?.close(); throw new Error('not_found'); }
  const url = URL.createObjectURL(await res.blob());
  if (tab) tab.location.href = url; else window.location.href = url;
  setTimeout(() => URL.revokeObjectURL(url), 60_000);
}

export function Medicine() {
  const { t, i18n } = useTranslation();
  const { me } = useAuth();
  const qc = useQueryClient();
  const [editing, setEditing] = useState<{ rx?: Rx; name?: string } | null>(null);
  const [wrong, setWrong] = useState(false);
  const [adding, setAdding] = useState(false);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [params, setParams] = useSearchParams();
  const { daily, offsets } = useTiming();
  // "Enter manually instead" (from the consent or a failed scan) opens the form straight away.
  useEffect(() => {
    if (params.get('add') !== 'manual') return;
    setEditing({});
    setParams((p) => { p.delete('add'); return p; }, { replace: true });
  }, [params, setParams]);

  const today = useQuery({ queryKey: ['medicine', 'today'], queryFn: () => call(api.GET('/medicine/today')) });
  const adherence = useQuery({ queryKey: ['medicine', 'adherence'], queryFn: () => call(api.GET('/medicine/adherence')) });
  const rx = useQuery({ queryKey: ['medicine', 'rx'], queryFn: () => call(api.GET('/medicine/prescriptions')) });
  const suggestions = useQuery({ queryKey: ['medicine', 'suggestions'], queryFn: () => call(api.GET('/medicine/suggestions')) });
  const uploads = useQuery({ queryKey: ['medicine', 'uploads'], queryFn: () => call(api.GET('/medicine/uploads')) });
  const scans = useQuery({
    queryKey: ['medicine', 'scans'],
    queryFn: () => call(api.GET('/medicine/prescription-scans')),
    refetchInterval: (q) => (q.state.data?.some((s) => s.status === 'processing') ? 3000 : false),
  });

  const respond = useMutation({
    mutationFn: ({ id, status }: { id: string; status: 'taken' | 'skipped' | 'pending' }) =>
      call(api.POST('/medicine/reminders/{id}', { params: { path: { id } }, body: { status, source: 'web' } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine'] }),
  });
  const dismiss = useMutation({
    mutationFn: (id: string) => call(api.POST('/medicine/suggestions/{id}/dismiss', { params: { path: { id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine', 'suggestions'] }),
  });
  const dropUpload = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/medicine/uploads/{id}', { params: { path: { id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine', 'uploads'] }),
  });
  const viewUpload = useMutation({ mutationFn: openUpload });

  // Medicines from onboarding that don't have a reminder yet.
  const scheduled = new Set((rx.data ?? []).map((r) => r.name.trim().toLowerCase()));
  const unscheduled = (me?.currentMedicines ?? []).filter((m): m is { name: string } => !!m.name && !scheduled.has(m.name.trim().toLowerCase()));
  const doses = today.data?.doses ?? [];

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <header>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('medicine.title')}</h1>
        <p className="mt-1 text-ink-500 dark:text-sand-200">{t('medicine.subtitle')}</p>
      </header>

      <section aria-labelledby="today" className="space-y-3">
        <h2 id="today" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.today')}</h2>
        <ErrorText error={today.error ?? respond.error} />
        {today.data && doses.length === 0 && <p className="text-ink-500">{t('medicine.noDoses')}</p>}
        {doses.map((d) => (
          <DoseCard
            key={d.id} dose={d} lang={i18n.language} busy={respond.isPending}
            onAnswer={(status) => respond.mutate({ id: d.id, status: d.status === status ? 'pending' : status })}
            onEdit={() => { const r = rx.data?.find((x) => x.id === d.prescriptionId); if (r) setEditing({ rx: r }); }}
          />
        ))}
      </section>

      {unscheduled.length > 0 && (
        <section aria-labelledby="unsched" className="space-y-2">
          <h2 id="unsched" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.noReminder')}</h2>
          {unscheduled.map((m) => (
            <Card key={m.name} className="flex items-center justify-between gap-3 !p-4">
              <span className="flex items-center gap-3"><span aria-hidden className="grid h-10 w-10 place-items-center rounded-xl bg-sage-50 dark:bg-sage-900">💊</span><span className="font-semibold">{m.name}</span></span>
              <Button variant="secondary" onClick={() => setEditing({ name: m.name })}>{t('medicine.setReminder')}</Button>
            </Card>
          ))}
        </section>
      )}

      <section aria-labelledby="myrx" className="space-y-2">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 id="myrx" className="font-semibold text-ink-500 dark:text-sand-200">{t('rx.myPrescriptions')}</h2>
          <Button onClick={() => setAdding(true)}>{t('rx.addPrescription')}</Button>
        </div>
        <ErrorText error={scans.error} />
        {scans.data && scans.data.length === 0 && (rx.data?.length ?? 0) === 0 && <p className="text-ink-500 dark:text-sand-200">{t('rx.empty')}</p>}
        {scans.data?.map((s) => <ScanCard key={s.id} scan={s} lang={i18n.language} />)}
      </section>

      {(rx.data?.length ?? 0) > 0 && (
        <section aria-labelledby="mymeds" className="space-y-2">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <h2 id="mymeds" className="font-semibold text-ink-500 dark:text-sand-200">{t('rx.myMedicines')}</h2>
            <Button variant="ghost" onClick={() => setSettingsOpen(true)}>⚙ {t('rx.settingsTitle')}</Button>
          </div>
          {[...rx.data!].sort((a, b) => ORDER.indexOf(a.status ?? 'active') - ORDER.indexOf(b.status ?? 'active')).map((r) => (
            <MedicineRow key={r.id} rx={r} daily={daily} offsets={offsets} onEdit={() => setEditing({ rx: r })} />
          ))}
        </section>
      )}

      <section aria-labelledby="week" className="space-y-2">
        <h2 id="week" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.week')}</h2>
        <Card className="!p-5">{adherence.data ? <Week a={adherence.data} lang={i18n.language} /> : <ErrorText error={adherence.error} />}</Card>
      </section>

      {(suggestions.data?.length ?? 0) > 0 && (
        <section aria-labelledby="sugg" className="space-y-2">
          <h2 id="sugg" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.suggestions')}</h2>
          {suggestions.data!.map((s) => (
            <Card key={s.id} className="!p-4">
              <div className="flex items-start justify-between gap-3">
                <div>
                  <p className="font-semibold">{s.name} <span className="text-sm font-normal text-ink-500">· {s.category}</span></p>
                  <p className="mt-1 text-sm text-ink-700 dark:text-sand-200">{s.description}</p>
                  <p className="mt-1 text-sm text-ink-500">{s.disclaimer}</p>
                </div>
                <Button variant="ghost" onClick={() => dismiss.mutate(s.id)}>{t('medicine.dismiss')}</Button>
              </div>
            </Card>
          ))}
        </section>
      )}

      <p className="flex gap-3 rounded-2xl bg-rose-50 p-4 text-sm text-ink-700 dark:bg-rose-700/20 dark:text-sand-100">
        <span aria-hidden>⚠️</span>{t('medicine.warning')}
      </p>

      {/* Files uploaded before scanning: kept for the patient to open or delete. Nothing new is uploaded here. */}
      {!!uploads.data?.length && (
        <section aria-labelledby="ups" className="space-y-2">
          <h2 id="ups" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.uploads')}</h2>
          <p className="text-sm text-ink-500 dark:text-sand-200">{t('medicine.uploadsHint')}</p>
          <ErrorText error={dropUpload.error ?? viewUpload.error} />
          {uploads.data.map((u) => (
            <div key={u.id} className="space-y-1 rounded-2xl bg-sage-50 px-4 py-2.5 text-sm dark:bg-sage-900">
              <div className="flex flex-wrap items-center gap-2">
                <span aria-hidden>📄</span>
                <span className="min-w-0 flex-1 truncate font-medium">{u.filename}</span>
                <Button variant="ghost" className="!min-h-11" onClick={() => viewUpload.mutate(u.id)} aria-label={`${t('medicine.openFile')}: ${u.filename}`}>{t('medicine.openFile')}</Button>
                <Button
                  variant="ghost" className="!min-h-11 !text-rose-600 dark:!text-rose-100" disabled={dropUpload.isPending} aria-label={`${t('medicine.deleteFile')}: ${u.filename}`}
                  onClick={() => { if (window.confirm(t('medicine.deleteFileConfirm', { name: u.filename }))) dropUpload.mutate(u.id); }}
                >
                  {t('medicine.deleteFile')}
                </Button>
              </div>
              {u.reviewNote && <p className="text-sage-800 dark:text-sage-100">{t('medicine.pharmacistNote', { note: u.reviewNote })}</p>}
            </div>
          ))}
        </section>
      )}

      <div className="grid gap-3 sm:grid-cols-2">
        <Button variant="secondary" onClick={() => setWrong(true)}>{t('medicine.wrong')}</Button>
        <Button onClick={() => setEditing({})}>{t('medicine.add')}</Button>
      </div>

      {wrong && <WrongDialog onClose={() => setWrong(false)} />}
      {editing && <MedicineDialog initial={editing.rx} prefillName={editing.name} onClose={() => setEditing(null)} />}
      {adding && <AddChooser onClose={() => setAdding(false)} onManual={() => { setAdding(false); setEditing({}); }} />}
      {settingsOpen && <MedicineSettingsDialog onClose={() => setSettingsOpen(false)} />}
    </div>
  );
}

function DoseCard({ dose, lang, busy, onAnswer, onEdit }: { dose: Dose; lang: string; busy: boolean; onAnswer(s: 'taken' | 'skipped'): void; onEdit(): void }) {
  const { t } = useTranslation();
  const { t: tr } = useTranslation();
  const time = clock12(dose.time, lang);
  const meal = dose.meal && dose.meal !== 'none' ? tr(`rx.meal.${dose.meal}`) : '';
  const missed = dose.status === 'missed';
  return (
    <div className="space-y-2">
      <Card className="flex items-center gap-3 !p-4">
        <span aria-hidden className="grid h-11 w-11 place-items-center rounded-xl bg-sage-50 text-lg dark:bg-sage-900">💊</span>
        <div className="flex-1">
          <p className="font-semibold">{dose.name}{dose.doseText && ` ${dose.doseText}`}</p>
          <p className="text-sm text-ink-500 dark:text-sand-200">{[time, meal, dose.instructionsText, dose.note].filter(Boolean).join(' · ')}</p>
        </div>
        <Button variant="ghost" onClick={onEdit} className="!min-h-10 !px-3 text-sm">{t('medicine.edit')}</Button>
      </Card>
      {missed ? (
        <p className="px-2 text-sm text-rose-600 dark:text-rose-100">{t('medicine.missed')}</p>
      ) : (
        <div className="flex gap-2" role="group" aria-label={`${dose.name} ${time}`}>
          <button
            type="button" disabled={busy} aria-pressed={dose.status === 'taken'} onClick={() => onAnswer('taken')}
            className={cx('min-h-11 flex-1 rounded-full border-2 font-semibold transition disabled:opacity-60',
              dose.status === 'taken' ? 'border-sage-400 bg-sage-50 text-sage-800 dark:bg-sage-900 dark:text-sage-50' : 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900')}
          >{dose.status === 'taken' ? t('medicine.takenDone') : t('medicine.taken')}</button>
          <button
            type="button" disabled={busy} aria-pressed={dose.status === 'skipped'} onClick={() => onAnswer('skipped')}
            className={cx('min-h-11 flex-1 rounded-full border-2 font-semibold text-ink-500 transition disabled:opacity-60',
              dose.status === 'skipped' ? 'border-ink-500 bg-sand-100 dark:bg-ink-950' : 'border-sand-200 bg-white hover:border-sand-300 dark:border-ink-700 dark:bg-ink-900')}
          >{dose.status === 'skipped' ? t('medicine.skipped') : t('medicine.skip')}</button>
        </div>
      )}
    </div>
  );
}

function Week({ a, lang }: { a: Schemas['Adherence']; lang: string }) {
  const { t } = useTranslation();
  const missed = a.lastMissed;
  const missedText = missed
    ? t('medicine.missedDose', {
        day: new Date(missed.scheduledFor).toLocaleDateString(lang, { weekday: 'long' }),
        part: t(`medicine.parts.${partOfDay(missed.time)}`),
      })
    : null;
  return (
    <>
      <ol className="flex justify-between" aria-label={t('medicine.week')}>
        {a.days.map((d) => {
          const date = new Date(`${d.date}T12:00:00`);
          const label = date.toLocaleDateString(lang, { weekday: 'long' });
          const status = d.status === 'taken' ? t('medicine.taken') : d.status === 'missed' ? t('medicine.missed') : d.status === 'pending' ? t('medicine.today') : '—';
          return (
            <li key={d.date} className="flex flex-col items-center gap-1.5" title={`${label}: ${status}`}>
              <span aria-hidden className="text-xs text-ink-500">{date.toLocaleDateString(lang, { weekday: 'narrow' })}</span>
              <span
                className={cx('grid h-8 w-8 place-items-center rounded-full text-sm text-white',
                  d.status === 'taken' ? 'bg-sage-500' : d.status === 'missed' ? 'bg-rose-500' : d.status === 'pending' ? 'bg-white ring-2 ring-sage-300 dark:bg-ink-900' : 'bg-sand-200 dark:bg-ink-700')}
              >
                <span aria-hidden>{d.status === 'taken' ? '✓' : d.status === 'missed' ? '×' : ''}</span>
                <span className="sr-only">{label}: {status}</span>
              </span>
            </li>
          );
        })}
      </ol>
      <p className="mt-3 text-sm text-ink-500 dark:text-sand-200">
        {a.daysWithDoses ? [t('medicine.summary', { taken: a.daysTaken, total: a.daysWithDoses }), missedText].filter(Boolean).join(' · ') : t('medicine.summaryNone')}
      </p>
    </>
  );
}

function partOfDay(hhmm: string) {
  const h = Number(hhmm.slice(0, 2));
  return h < 12 ? 'morning' : h < 17 ? 'afternoon' : h < 21 ? 'evening' : 'night';
}

function WrongDialog({ onClose }: { onClose(): void }) {
  const { t } = useTranslation();
  const ref = useRxModal();
  const support = useQuery({ queryKey: ['support', 'emergency'], queryFn: () => call(api.GET('/support/emergency', { params: { query: {} } })) });
  const number = support.data?.emergencyNumber;
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="wrong-title" className={rxDialogCls}>
      <div className="space-y-4 p-6">
        <h2 id="wrong-title" className="text-xl font-semibold">{t('medicine.wrongTitle')}</h2>
        <p className="text-ink-700 dark:text-sand-200">{t('medicine.wrongBody')}</p>
        <div className="grid gap-2">
          {number && <a href={`tel:${number}`} className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-rose-600 px-5 font-medium text-white hover:bg-rose-700">{t('medicine.call', { number })}</a>}
          <Link to="/app/support" className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-rose-50 px-5 font-medium text-rose-700 ring-1 ring-rose-100 hover:bg-rose-100 dark:bg-rose-700/20 dark:text-rose-100">{t('medicine.getSupport')}</Link>
          <Button variant="ghost" onClick={() => ref.current?.close()}>{t('common.close')}</Button>
        </div>
      </div>
    </dialog>
  );
}

const ORDER = ['active', 'paused', 'completed', 'stopped'];

/** A scanned prescription in My prescriptions: reading, ready to check, couldn't be read, or saved. */
function ScanCard({ scan, lang }: { scan: Schemas['PrescriptionScan']; lang: string }) {
  const { t } = useTranslation();
  const badge = { processing: t('rx.badge.processing'), needs_review: t('rx.badge.needs_review'), failed: t('rx.badge.failed'), confirmed: t('rx.badge.confirmed') }[scan.status];
  return (
    <Link to={`/app/medicine/prescriptions/${scan.id}`} className="block rounded-3xl focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
      <Card className="flex items-center gap-3 !p-4 hover:bg-sage-50/60 dark:hover:bg-ink-900">
        {scan.status === 'confirmed' && !scan.photosDeleted ? <ScanThumb id={scan.id} /> : <span aria-hidden className="grid h-14 w-14 place-items-center rounded-xl bg-sand-100 text-2xl dark:bg-ink-950">📄</span>}
        <div className="flex-1">
          <p className="font-semibold">{scan.doctorName ? t('rx.fromDoctor', { name: scan.doctorName }) : t('rx.prescription')}</p>
          <p className="text-sm text-ink-500 dark:text-sand-200">{scan.prescribedOn ? dayLabel(scan.prescribedOn, lang, false) : new Date(scan.createdAt).toLocaleDateString(lang, { day: 'numeric', month: 'short' })}</p>
          {photoExpiresSoon(scan.photoExpiresAt) && (
            <p className="text-sm"><span aria-hidden>⚠️ </span>{t('rx.photoExpires', { date: new Date(scan.photoExpiresAt!).toLocaleDateString(lang, { weekday: 'short', day: 'numeric', month: 'short' }) })}</p>
          )}
        </div>
        <span className={cx('rounded-full px-3 py-1 text-sm font-medium', scan.status === 'needs_review' ? 'bg-amber-100 text-amber-900 dark:bg-amber-900/40 dark:text-amber-100' : 'bg-sage-50 dark:bg-sage-900')}>
          {scan.status === 'needs_review' && <span aria-hidden>● </span>}{badge}
        </span>
      </Card>
    </Link>
  );
}

function ScanThumb({ id }: { id: string }) {
  const { t } = useTranslation();
  const link = useQuery({
    queryKey: ['medicine', 'scan-photo', id, 1],
    queryFn: () => call(api.GET('/medicine/prescription-scans/{id}/image-url', { params: { path: { id }, query: { page: 1 } } })),
    staleTime: 8 * 60_000, gcTime: 9 * 60_000, retry: false,
  });
  if (!link.data || link.data.mimeType === 'application/pdf') return <span aria-hidden className="grid h-14 w-14 place-items-center rounded-xl bg-sand-100 text-2xl dark:bg-ink-950">📄</span>;
  return <img src={link.data.url} alt={t('rx.thumbAlt')} referrerPolicy="no-referrer" className="h-14 w-14 rounded-xl object-cover" />;
}

/** Add prescription → Scan it, or enter it yourself. */
function AddChooser({ onClose, onManual }: { onClose(): void; onManual(): void }) {
  const { t } = useTranslation();
  const ref = useRxModal();
  const nav = useNavigate();
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="add-title" className={rxDialogCls}>
      <div className="space-y-4 p-6">
        <h2 id="add-title" className="text-xl font-semibold">{t('rx.addPrescription')}</h2>
        <div className="grid gap-3">
          <button type="button" onClick={() => nav('/app/medicine/scan')} className="flex min-h-16 items-center gap-4 rounded-2xl bg-sage-50 px-5 text-left hover:bg-sage-100 dark:bg-sage-900">
            <span aria-hidden className="text-2xl">📷</span>
            <span><span className="block font-semibold">{t('rx.scanOption')}</span><span className="text-sm text-ink-500 dark:text-sand-200">{t('rx.scanOptionHint')}</span></span>
          </button>
          <button type="button" onClick={onManual} className="flex min-h-16 items-center gap-4 rounded-2xl bg-sand-100 px-5 text-left hover:bg-sand-200 dark:bg-ink-950">
            <span aria-hidden className="text-2xl">✍️</span>
            <span><span className="block font-semibold">{t('rx.manualOption')}</span><span className="text-sm text-ink-500 dark:text-sand-200">{t('rx.manualOptionHint')}</span></span>
          </button>
        </div>
        <div className="flex justify-end"><Button variant="ghost" onClick={() => ref.current?.close()}>{t('common.cancel')}</Button></div>
      </div>
    </dialog>
  );
}
