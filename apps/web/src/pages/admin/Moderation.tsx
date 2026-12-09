import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Field, Input, PageTitle, cx } from '../../components/ui';

type Flag = Schemas['ModerationFlag'];
type Status = Flag['status'];
const SOURCE: Record<Flag['sourceType'], string> = { journal: 'Journal entry', chat: 'Chat message', game: 'Game reflection' };

/**
 * Moderation queue (spec §8): text is hidden by default. Showing it needs a reason and is written to
 * the audit log. The person already got Emergency Support when the flag was raised.
 */
export function Moderation() {
  const qc = useQueryClient();
  const [status, setStatus] = useState<Status>('open');
  const list = useQuery({ queryKey: ['admin', 'moderation', status], queryFn: () => call(api.GET('/admin/moderation', { params: { query: { status } } })) });
  const resolve = useMutation({
    mutationFn: ({ id, to }: { id: string; to: 'reviewed' | 'dismissed' }) => call(api.POST('/admin/moderation/{id}/resolve', { params: { path: { id } }, body: { status: to } })),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['admin', 'moderation'] }),
  });
  return (
    <div className="space-y-6">
      <PageTitle subtitle="Content the crisis check flagged. The text stays hidden unless you give a reason to see it; every look is recorded in the audit log. People appear only as a code, never by name.">Moderation</PageTitle>
      <div role="tablist" aria-label="Status" className="flex gap-2">
        {(['open', 'reviewed', 'dismissed'] as const).map((s) => (
          <button key={s} role="tab" aria-selected={status === s} onClick={() => setStatus(s)}
            className={cx('min-h-10 rounded-full px-4 text-sm font-medium capitalize', status === s ? 'bg-sage-600 text-white' : 'bg-white ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700')}>
            {s}
          </button>
        ))}
      </div>
      <ErrorText error={list.error ?? resolve.error} />
      {list.data?.length === 0 && <p className="text-ink-500">{status === 'open' ? 'Nothing waiting.' : 'Nothing here yet.'}</p>}
      <div className="grid gap-4 lg:grid-cols-2">
        {list.data?.map((f) => <FlagCard key={f.id} f={f} busy={resolve.isPending} onResolve={(to) => resolve.mutate({ id: f.id, to })} />)}
      </div>
    </div>
  );
}

function FlagCard({ f, busy, onResolve }: { f: Flag; busy: boolean; onResolve(to: 'reviewed' | 'dismissed'): void }) {
  const [asking, setAsking] = useState(false);
  const [reason, setReason] = useState('');
  const reveal = useMutation({ mutationFn: () => call(api.POST('/admin/moderation/{id}/reveal', { params: { path: { id: f.id } }, body: { reason } })) });
  const text = reveal.data?.text;
  return (
    <Card className="space-y-3">
      <div className="flex items-start justify-between gap-3">
        <div>
          <h2 className="font-semibold">{SOURCE[f.sourceType]}</h2>
          <p className="text-sm text-ink-500">{f.subject} · {new Date(f.createdAt).toLocaleString()} · reason: {f.reason}</p>
        </div>
        <span className={cx('rounded-full px-3 py-1 text-xs font-semibold capitalize', f.status === 'open' ? 'bg-amber-100 text-amber-900' : 'bg-sage-100 text-sage-900')}>{f.status}</span>
      </div>

      {reveal.isSuccess ? (
        <blockquote className="rounded-2xl bg-sand-100 px-4 py-3 dark:bg-ink-950">{text ?? <span className="text-ink-500">The person has since deleted this.</span>}</blockquote>
      ) : asking ? (
        <form className="space-y-2" onSubmit={(e) => { e.preventDefault(); reveal.mutate(); }}>
          <Field label="Why do you need to see this text?" htmlFor={`r-${f.id}`} hint="Recorded in the audit log with your name.">
            <Input id={`r-${f.id}`} value={reason} minLength={5} maxLength={300} onChange={(e) => setReason(e.target.value)} />
          </Field>
          <div className="flex gap-2">
            <Button type="submit" disabled={reveal.isPending || reason.trim().length < 5}>Show text</Button>
            <Button type="button" variant="ghost" onClick={() => setAsking(false)}>Cancel</Button>
          </div>
          <ErrorText error={reveal.error} />
        </form>
      ) : (
        <p className="rounded-2xl bg-sand-100 px-4 py-3 text-ink-500 dark:bg-ink-950">Text hidden. <button className="font-medium text-sage-700 underline dark:text-sage-200" onClick={() => setAsking(true)}>Show…</button></p>
      )}

      {f.status === 'open' ? (
        <div className="flex flex-wrap gap-2 border-t border-sand-200 pt-3 dark:border-ink-700">
          <Button disabled={busy} onClick={() => onResolve('reviewed')}>Mark reviewed</Button>
          <Button variant="secondary" disabled={busy} onClick={() => onResolve('dismissed')}>Dismiss (false alarm)</Button>
        </div>
      ) : f.resolvedAt && <p className="text-xs text-ink-500">Resolved {new Date(f.resolvedAt).toLocaleString()}</p>}
    </Card>
  );
}
