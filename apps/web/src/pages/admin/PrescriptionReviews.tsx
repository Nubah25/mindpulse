import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, authFetch, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Field, Input, cx } from '../../components/ui';

type Review = Schemas['PrescriptionReview'];

/**
 * Pharmacist queue (spec §7.6): confirm that uploaded prescriptions match the medicines and reminder
 * times a patient set. Shows first name, age and medicines only; opening a file is audit-logged.
 */
export function PrescriptionReviews() {
  const qc = useQueryClient();
  const [tab, setTab] = useState<'pending' | 'reviewed'>('pending');
  const list = useQuery({ queryKey: ['admin', 'rx', tab], queryFn: () => call(api.GET('/admin/prescription-reviews', { params: { query: { status: tab } } })) });
  const mark = useMutation({
    mutationFn: ({ id, note }: { id: string; note: string }) => call(api.POST('/admin/prescription-reviews/{id}', { params: { path: { id } }, body: { note: note || undefined } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['admin', 'rx'] }),
  });

  return (
    <div className="space-y-6">
      <header>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">Prescriptions</h1>
        <p className="mt-1 max-w-3xl text-ink-500">Check each upload against the medicines and reminder times the patient set. Your note is shown to the patient. Opening a file is recorded in the audit log.</p>
      </header>
      <div role="tablist" aria-label="Status" className="flex gap-2">
        {(['pending', 'reviewed'] as const).map((s) => (
          <button key={s} role="tab" aria-selected={tab === s} onClick={() => setTab(s)}
            className={cx('min-h-10 rounded-full px-4 text-sm font-medium', tab === s ? 'bg-sage-600 text-white' : 'bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700')}>
            {s === 'pending' ? 'Waiting' : 'Reviewed'}
          </button>
        ))}
      </div>
      <ErrorText error={list.error ?? mark.error} />
      {list.data?.length === 0 && <p className="text-ink-500">{tab === 'pending' ? 'Nothing waiting. 🎉' : 'Nothing reviewed yet.'}</p>}
      <div className="grid gap-4 lg:grid-cols-2">
        {list.data?.map((r) => <ReviewCard key={r.id} r={r} busy={mark.isPending} onMark={(note) => mark.mutate({ id: r.id, note })} />)}
      </div>
    </div>
  );
}

function ReviewCard({ r, busy, onMark }: { r: Review; busy: boolean; onMark(note: string): void }) {
  const [note, setNote] = useState('');
  const [error, setError] = useState<unknown>(null);
  const open = async () => {
    setError(null);
    // Open a blank tab first (inside the click) so pop-up blockers allow it, then fill it.
    const tab = window.open('', '_blank');
    try {
      const res = await authFetch(`/admin/prescription-reviews/${r.id}/file`);
      if (!res.ok) throw new Error('Could not open the file');
      const url = URL.createObjectURL(await res.blob());
      if (tab) tab.location.href = url;
      setTimeout(() => URL.revokeObjectURL(url), 60_000);
    } catch (e) {
      tab?.close();
      setError(e);
    }
  };
  return (
    <Card className="space-y-3">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h2 className="text-lg font-semibold">{r.patient.firstName}{r.patient.age ? `, ${r.patient.age}` : ''}</h2>
          <p className="text-sm text-ink-500">Uploaded {new Date(r.createdAt).toLocaleString()} · {r.filename} · {Math.ceil(r.sizeBytes / 1024)} KB</p>
        </div>
        <Button variant="secondary" onClick={() => void open()}>View file</Button>
      </div>
      <div className="grid gap-3 sm:grid-cols-2">
        <div>
          <h3 className="text-sm font-semibold">Medicines they listed</h3>
          <p className="text-sm">{r.patient.medicines.length ? r.patient.medicines.join(', ') : '—'}</p>
        </div>
        <div>
          <h3 className="text-sm font-semibold">Reminders they set</h3>
          {r.patient.reminders.length ? (
            <ul className="text-sm">{r.patient.reminders.map((x, i) => <li key={i}>{x.name}{x.doseText && ` ${x.doseText}`} — {x.times.join(', ')}</li>)}</ul>
          ) : <p className="text-sm">—</p>}
        </div>
      </div>
      <ErrorText error={error} />
      {r.reviewedAt ? (
        <p className="rounded-2xl bg-sage-50 px-3 py-2 text-sm dark:bg-sage-900">Reviewed {new Date(r.reviewedAt).toLocaleDateString()}{r.reviewNote && ` — “${r.reviewNote}”`}</p>
      ) : (
        <form className="space-y-2 border-t border-sand-200 pt-3 dark:border-ink-700" onSubmit={(e) => { e.preventDefault(); onMark(note.trim()); }}>
          <Field label="Note for the patient (optional)" htmlFor={`rx-${r.id}`}>
            <Input id={`rx-${r.id}`} maxLength={500} placeholder="e.g. Dose matches. Take after breakfast." value={note} onChange={(e) => setNote(e.target.value)} />
          </Field>
          <Button type="submit" disabled={busy}>Mark reviewed</Button>
        </form>
      )}
    </Card>
  );
}
