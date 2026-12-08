import { useEffect, useRef, useState, type FormEvent } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, authFetch, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Field, Input, cx } from '../../components/ui';

type Dose = Schemas['Dose'];
type Rx = Schemas['Prescription'];

const MAX_UPLOAD = 5 * 1024 * 1024;

/** Upload a prescription photo/PDF for a pharmacist (raw body; shared with onboarding). */
export async function uploadPrescription(file: File) {
  const res = await authFetch('/medicine/uploads', {
    method: 'POST',
    headers: { 'content-type': file.type || 'application/octet-stream', 'x-filename': encodeURIComponent(file.name) },
    body: file,
  });
  if (!res.ok) {
    const b = await res.json().catch(() => ({}));
    throw new Error(b?.error?.message ?? 'Upload failed');
  }
  return (await res.json()) as Schemas['PrescriptionUpload'];
}

export function Medicine() {
  const { t, i18n } = useTranslation();
  const { me } = useAuth();
  const qc = useQueryClient();
  const [editing, setEditing] = useState<Partial<Rx> | null>(null);
  const [wrong, setWrong] = useState(false);

  const today = useQuery({ queryKey: ['medicine', 'today'], queryFn: () => call(api.GET('/medicine/today')) });
  const adherence = useQuery({ queryKey: ['medicine', 'adherence'], queryFn: () => call(api.GET('/medicine/adherence')) });
  const rx = useQuery({ queryKey: ['medicine', 'rx'], queryFn: () => call(api.GET('/medicine/prescriptions')) });
  const suggestions = useQuery({ queryKey: ['medicine', 'suggestions'], queryFn: () => call(api.GET('/medicine/suggestions')) });
  const uploads = useQuery({ queryKey: ['medicine', 'uploads'], queryFn: () => call(api.GET('/medicine/uploads')) });

  const respond = useMutation({
    mutationFn: ({ id, status }: { id: string; status: 'taken' | 'skipped' | 'pending' }) =>
      call(api.POST('/medicine/reminders/{id}', { params: { path: { id } }, body: { status, source: 'web' } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine'] }),
  });
  const dismiss = useMutation({
    mutationFn: (id: string) => call(api.POST('/medicine/suggestions/{id}/dismiss', { params: { path: { id } } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine', 'suggestions'] }),
  });
  const upload = useMutation({
    mutationFn: (f: File) => {
      if (f.size > MAX_UPLOAD) throw new Error(t('onboarding.uploadTooBig'));
      return uploadPrescription(f);
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['medicine', 'uploads'] }),
  });

  // Medicines from onboarding that don't have a reminder yet.
  const scheduled = new Set((rx.data ?? []).map((r) => r.name.trim().toLowerCase()));
  const unscheduled = (me?.currentMedicines ?? []).filter((m): m is { name: string } => !!m.name && !scheduled.has(m.name.trim().toLowerCase()));
  const doses = today.data?.doses ?? [];
  const fileInput = useRef<HTMLInputElement>(null);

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
            onEdit={() => setEditing(rx.data?.find((r) => r.id === d.prescriptionId) ?? null)}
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

      <section aria-labelledby="ups" className="space-y-2">
        <div className="flex items-center justify-between gap-2">
          <h2 id="ups" className="font-semibold text-ink-500 dark:text-sand-200">{t('medicine.uploads')}</h2>
          <Button variant="ghost" onClick={() => fileInput.current?.click()} disabled={upload.isPending}>⇪ {t('medicine.upload')}</Button>
          <input ref={fileInput} type="file" hidden accept="image/*,application/pdf" onChange={(e) => { const f = e.target.files?.[0]; if (f) upload.mutate(f); e.target.value = ''; }} />
        </div>
        <ErrorText error={upload.error} />
        {uploads.data?.map((u) => (
          <div key={u.id} className="flex items-center gap-3 rounded-2xl bg-sage-50 px-4 py-2.5 text-sm dark:bg-sage-900">
            <span aria-hidden>📄</span>
            <span className="flex-1 truncate font-medium">{u.filename}</span>
            <span className="text-ink-500 dark:text-sand-200">{u.reviewedAt ? t('medicine.reviewed') : t('medicine.waiting')}</span>
          </div>
        ))}
        {uploads.data?.filter((u) => u.reviewNote).map((u) => (
          <p key={`${u.id}-note`} className="px-4 text-sm text-sage-800 dark:text-sage-100">{u.filename}: {t('medicine.pharmacistNote', { note: u.reviewNote })}</p>
        ))}
      </section>

      <div className="grid gap-3 sm:grid-cols-2">
        <Button variant="secondary" onClick={() => setWrong(true)}>{t('medicine.wrong')}</Button>
        <Button onClick={() => setEditing({})}>{t('medicine.add')}</Button>
      </div>

      {wrong && <WrongDialog onClose={() => setWrong(false)} />}
      {editing && <RxDialog initial={editing} onClose={() => setEditing(null)} />}
    </div>
  );
}

function DoseCard({ dose, lang, busy, onAnswer, onEdit }: { dose: Dose; lang: string; busy: boolean; onAnswer(s: 'taken' | 'skipped'): void; onEdit(): void }) {
  const { t } = useTranslation();
  const time = clock(dose.time, lang);
  const missed = dose.status === 'missed';
  return (
    <div className="space-y-2">
      <Card className="flex items-center gap-3 !p-4">
        <span aria-hidden className="grid h-11 w-11 place-items-center rounded-xl bg-sage-50 text-lg dark:bg-sage-900">💊</span>
        <div className="flex-1">
          <p className="font-semibold">{dose.name}{dose.doseText && ` ${dose.doseText}`}</p>
          <p className="text-sm text-ink-500 dark:text-sand-200">{dose.note ? `${dose.note} · ${time}` : time}</p>
        </div>
        <Button variant="ghost" onClick={onEdit} className="!min-h-10 !px-3 text-sm">{t('medicine.edit')}</Button>
      </Card>
      {missed ? (
        <p className="px-2 text-sm text-rose-600">{t('medicine.missed')}</p>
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

function clock(hhmm: string, lang: string) {
  const [h, m] = hhmm.split(':').map(Number);
  return new Date(2000, 0, 1, h, m).toLocaleTimeString(lang, { hour: 'numeric', minute: '2-digit' });
}

function useModal() {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => { ref.current?.showModal(); }, []);
  return ref;
}
const dialogCls = 'w-[min(32rem,calc(100vw-2rem))] rounded-3xl bg-white p-0 text-ink-900 backdrop:bg-ink-900/40 dark:bg-ink-900 dark:text-sand-50';

function RxDialog({ initial, onClose }: { initial: Partial<Rx>; onClose(): void }) {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const ref = useModal();
  const [name, setName] = useState(initial.name ?? '');
  const [note, setNote] = useState(initial.note ?? '');
  const [times, setTimes] = useState<string[]>(initial.times?.length ? initial.times : ['08:00']);

  const save = useMutation({
    mutationFn: () => {
      const body = { name: name.trim(), note: note.trim() || null, times: times.filter(Boolean) };
      return initial.id
        ? call(api.PUT('/medicine/prescriptions/{id}', { params: { path: { id: initial.id } }, body }))
        : call(api.POST('/medicine/prescriptions', { body }));
    },
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['medicine'] }); ref.current?.close(); },
  });
  const remove = useMutation({
    mutationFn: () => call(api.DELETE('/medicine/prescriptions/{id}', { params: { path: { id: initial.id! } } })),
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['medicine'] }); ref.current?.close(); },
  });

  const submit = (e: FormEvent) => { e.preventDefault(); if (name.trim() && times.some(Boolean)) save.mutate(); };
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="rx-title" className={dialogCls}>
      <form onSubmit={submit} className="space-y-4 p-6">
        <h2 id="rx-title" className="text-xl font-semibold">{initial.id ? initial.name : t('medicine.addTitle')}</h2>
        <Field label={t('medicine.name')} htmlFor="rx-name">
          <Input id="rx-name" required maxLength={120} value={name} onChange={(e) => setName(e.target.value)} placeholder={t('medicine.namePlaceholder')} />
        </Field>
        <Field label={<>{t('medicine.when')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor="rx-when">
          <Input id="rx-when" maxLength={80} value={note} onChange={(e) => setNote(e.target.value)} placeholder={t('medicine.whenPlaceholder')} />
        </Field>
        <fieldset className="space-y-2">
          <legend className="text-sm font-medium">{t('medicine.times')}</legend>
          {times.map((tm, i) => (
            <div key={i} className="flex gap-2">
              <Input type="time" required aria-label={`${t('medicine.times')} ${i + 1}`} className="max-w-40" value={tm} onChange={(e) => setTimes((x) => x.map((v, j) => (j === i ? e.target.value : v)))} />
              {times.length > 1 && <Button type="button" variant="ghost" aria-label={t('medicine.removeTime')} onClick={() => setTimes((x) => x.filter((_, j) => j !== i))}>✕</Button>}
            </div>
          ))}
          {times.length < 6 && <Button type="button" variant="ghost" onClick={() => setTimes((x) => [...x, '20:00'])}>{t('medicine.addTime')}</Button>}
        </fieldset>
        <p className="text-sm text-ink-500">{t('medicine.warning')}</p>
        <ErrorText error={save.error ?? remove.error} />
        <div className="flex flex-wrap justify-between gap-2 pt-2">
          {initial.id ? <Button type="button" variant="ghost" className="!text-rose-600" onClick={() => { if (window.confirm(`${t('medicine.stopTaking')}?`)) remove.mutate(); }}>{t('medicine.stopTaking')}</Button> : <span />}
          <div className="flex gap-2">
            <Button type="button" variant="ghost" onClick={() => ref.current?.close()}>{t('common.cancel')}</Button>
            <Button type="submit" disabled={save.isPending}>{save.isPending ? t('common.saving') : t('medicine.save')}</Button>
          </div>
        </div>
      </form>
    </dialog>
  );
}

function WrongDialog({ onClose }: { onClose(): void }) {
  const { t } = useTranslation();
  const ref = useModal();
  const support = useQuery({ queryKey: ['support', 'emergency'], queryFn: () => call(api.GET('/support/emergency', { params: { query: {} } })) });
  const number = support.data?.emergencyNumber;
  return (
    <dialog ref={ref} onClose={onClose} aria-labelledby="wrong-title" className={dialogCls}>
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
