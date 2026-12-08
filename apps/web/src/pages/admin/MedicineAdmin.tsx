import { useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, ErrorText, Field, Input, cx } from '../../components/ui';

type Item = Schemas['MedicineLibraryItem'];
type Status = Item['status'];
const STATUS: { value: Status | 'all'; label: string }[] = [
  { value: 'in_review', label: 'In review' }, { value: 'draft', label: 'Drafts' }, { value: 'approved', label: 'Approved' }, { value: 'retired', label: 'Retired' }, { value: 'all', label: 'All' },
];
const BADGE: Record<Status, string> = {
  draft: 'bg-sand-100 text-ink-700 dark:bg-ink-950 dark:text-sand-200',
  in_review: 'bg-amber-100 text-amber-900 dark:bg-amber-900/40 dark:text-amber-100',
  approved: 'bg-sage-100 text-sage-900 dark:bg-sage-900 dark:text-sage-50',
  retired: 'bg-ink-500/10 text-ink-500',
};
const split = (s: string) => s.split(',').map((x) => x.trim()).filter(Boolean);

/**
 * Medicine library (spec §7.6). Admins draft and submit; only a pharmacist reviewer approves or
 * sends back. Patients see approved, non-prescription items only.
 */
export function MedicineAdmin() {
  const { me } = useAuth();
  const isReviewer = me?.role === 'pharmacist_reviewer';
  const qc = useQueryClient();
  const [status, setStatus] = useState<Status | 'all'>(isReviewer ? 'in_review' : 'draft');
  const [editing, setEditing] = useState<Partial<Item> | null>(null);
  const list = useQuery({
    queryKey: ['admin', 'medicine', status],
    queryFn: () => call(api.GET('/admin/medicine-library', { params: { query: status === 'all' ? {} : { status } } })),
  });
  const refresh = () => qc.invalidateQueries({ queryKey: ['admin', 'medicine'] });
  const act = useMutation({
    mutationFn: async ({ id, action, note }: { id: string; action: 'submit-review' | 'approve' | 'return' | 'retire' | 'redraft'; note?: string }) => {
      const path = { params: { path: { id } } };
      switch (action) {
        case 'submit-review': return call(api.POST('/admin/medicine-library/{id}/submit-review', path));
        case 'approve': return call(api.POST('/admin/medicine-library/{id}/approve', path));
        case 'return': return call(api.POST('/admin/medicine-library/{id}/return', { ...path, body: { note: note ?? '' } }));
        case 'retire': return call(api.POST('/admin/medicine-library/{id}/retire', path));
        case 'redraft': return call(api.POST('/admin/medicine-library/{id}/redraft', path));
      }
    },
    onSuccess: () => void refresh(),
  });

  return (
    <div className="space-y-6">
      <header className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">Medicine library</h1>
          <p className="mt-1 max-w-3xl text-ink-500">
            Non-prescription options patients may be shown. {isReviewer ? 'You approve or send back what admins submit.' : 'You draft and submit; a pharmacist reviewer must approve before any patient sees an item.'}
          </p>
        </div>
        {!isReviewer && <Button onClick={() => setEditing({})}>+ New medicine</Button>}
      </header>

      <div role="tablist" aria-label="Status" className="flex flex-wrap gap-2">
        {STATUS.map((s) => (
          <button key={s.value} role="tab" aria-selected={status === s.value} onClick={() => setStatus(s.value)}
            className={cx('min-h-10 rounded-full px-4 text-sm font-medium', status === s.value ? 'bg-sage-600 text-white' : 'bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700')}>
            {s.label}
          </button>
        ))}
      </div>

      <ErrorText error={list.error ?? act.error} />
      {list.data?.length === 0 && <p className="text-ink-500">Nothing here.</p>}
      <div className="grid gap-4 lg:grid-cols-2">
        {list.data?.map((m) => (
          <MedicineCard key={m.id} m={m} isReviewer={isReviewer} busy={act.isPending} onEdit={() => setEditing(m)} onAction={(action, note) => act.mutate({ id: m.id, action, note })} />
        ))}
      </div>
      <p className="text-sm text-ink-500">Every change is recorded in the audit log.</p>
      {editing && <MedicineForm initial={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); setStatus('draft'); void refresh(); }} />}
    </div>
  );
}

function MedicineCard({ m, isReviewer, busy, onEdit, onAction }: {
  m: Item; isReviewer: boolean; busy: boolean; onEdit(): void; onAction(a: 'submit-review' | 'approve' | 'return' | 'retire' | 'redraft', note?: string): void;
}) {
  const [note, setNote] = useState('');
  const [returning, setReturning] = useState(false);
  return (
    <Card className="space-y-3">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h2 className="text-lg font-semibold">{m.name}</h2>
          <p className="text-sm text-ink-500">{m.category} · age {m.minAge}+{m.isPrescriptionOnly && ' · prescription only'}</p>
        </div>
        <span className={cx('rounded-full px-3 py-1 text-xs font-semibold', BADGE[m.status])}>{m.status.replace('_', ' ')}</span>
      </div>
      <p>{m.description}</p>
      {m.interactsWith.length > 0 && <p className="text-sm"><span className="font-medium">Interacts with:</span> {m.interactsWith.join(', ')}</p>}
      <p className="text-sm text-ink-500">{m.disclaimer}</p>
      {m.reviewNote && m.status === 'draft' && (
        <p className="rounded-2xl bg-amber-50 px-3 py-2 text-sm text-amber-900 dark:bg-amber-900/30 dark:text-amber-100"><span className="font-semibold">Sent back by reviewer:</span> {m.reviewNote}</p>
      )}
      {m.status === 'approved' && m.reviewedBy && <p className="text-xs text-ink-500">Approved by {m.reviewedBy} on {new Date(m.reviewedAt!).toLocaleDateString()}</p>}

      {returning ? (
        <form className="space-y-2" onSubmit={(e) => { e.preventDefault(); if (note.trim().length >= 3) onAction('return', note); }}>
          <Field label="What needs changing?" htmlFor={`n-${m.id}`}><Input id={`n-${m.id}`} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
          <div className="flex gap-2"><Button type="submit" disabled={busy || note.trim().length < 3}>Send back</Button><Button type="button" variant="ghost" onClick={() => setReturning(false)}>Cancel</Button></div>
        </form>
      ) : (
        <div className="flex flex-wrap gap-2 border-t border-sand-200 pt-3 dark:border-ink-700">
          {!isReviewer && m.status === 'draft' && <><Button variant="secondary" onClick={onEdit}>Edit</Button><Button disabled={busy} onClick={() => onAction('submit-review')}>Submit for review</Button></>}
          {isReviewer && m.status === 'in_review' && <><Button disabled={busy || m.isPrescriptionOnly} onClick={() => onAction('approve')}>Approve</Button><Button variant="secondary" onClick={() => setReturning(true)}>Send back…</Button></>}
          {m.status !== 'retired' && <Button variant="ghost" disabled={busy} onClick={() => { if (window.confirm(`Retire ${m.name}? Patients will stop seeing it.`)) onAction('retire'); }}>Retire</Button>}
          {!isReviewer && m.status === 'retired' && <Button variant="secondary" disabled={busy} onClick={() => onAction('redraft')}>Back to draft</Button>}
        </div>
      )}
    </Card>
  );
}

function MedicineForm({ initial, onClose, onSaved }: { initial: Partial<Item>; onClose(): void; onSaved(): void }) {
  const [f, setF] = useState({
    name: initial.name ?? '', category: initial.category ?? '', description: initial.description ?? '', minAge: initial.minAge ?? 18,
    interactsWith: (initial.interactsWith ?? []).join(', '), isPrescriptionOnly: initial.isPrescriptionOnly ?? false,
    disclaimer: initial.disclaimer ?? 'Check with a pharmacist or doctor first.',
  });
  const save = useMutation({
    mutationFn: () => {
      const body = { ...f, interactsWith: split(f.interactsWith), contraindicatedAllergies: initial.contraindicatedAllergies ?? [] };
      return initial.id
        ? call(api.PUT('/admin/medicine-library/{id}', { params: { path: { id: initial.id } }, body }))
        : call(api.POST('/admin/medicine-library', { body }));
    },
    onSuccess: onSaved,
  });
  const set = (k: keyof typeof f) => (e: { target: { value: string } }) => setF((x) => ({ ...x, [k]: e.target.value }));
  const submit = (e: FormEvent) => { e.preventDefault(); save.mutate(); };
  return (
    <div role="dialog" aria-modal="true" aria-labelledby="med-form" className="fixed inset-0 z-50 grid place-items-center bg-ink-900/40 p-4">
      <form onSubmit={submit} className="max-h-[90vh] w-full max-w-xl space-y-4 overflow-y-auto rounded-3xl bg-white p-6 dark:bg-ink-900">
        <h2 id="med-form" className="text-xl font-semibold">{initial.id ? `Edit ${initial.name}` : 'New medicine (draft)'}</h2>
        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Name" htmlFor="m-name"><Input id="m-name" required value={f.name} onChange={set('name')} /></Field>
          <Field label="Category" htmlFor="m-cat"><Input id="m-cat" required placeholder="e.g. herbal, supplement" value={f.category} onChange={set('category')} /></Field>
        </div>
        <Field label="Description patients will read" htmlFor="m-desc">
          <textarea id="m-desc" required rows={3} minLength={10} maxLength={600} value={f.description} onChange={set('description')}
            className="w-full rounded-xl border border-sand-300 bg-white p-3 dark:border-ink-700 dark:bg-ink-950" />
        </Field>
        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Minimum age" htmlFor="m-age"><Input id="m-age" type="number" min={1} max={120} value={f.minAge} onChange={(e) => setF((x) => ({ ...x, minAge: Number(e.target.value) }))} /></Field>
          <Field label="Interacts with (comma-separated)" htmlFor="m-int"><Input id="m-int" placeholder="warfarin, sedatives" value={f.interactsWith} onChange={set('interactsWith')} /></Field>
        </div>
        <Field label="Disclaimer" htmlFor="m-disc"><Input id="m-disc" value={f.disclaimer} onChange={set('disclaimer')} /></Field>
        <label className="flex items-center gap-3"><input type="checkbox" className="h-5 w-5 accent-sage-600" checked={f.isPrescriptionOnly} onChange={(e) => setF((x) => ({ ...x, isPrescriptionOnly: e.target.checked }))} /> Prescription only (never suggested to patients)</label>
        <ErrorText error={save.error} />
        <div className="flex justify-end gap-2"><Button type="button" variant="ghost" onClick={onClose}>Cancel</Button><Button type="submit" disabled={save.isPending}>Save draft</Button></div>
      </form>
    </div>
  );
}
