import { useState } from 'react';
import { useInfiniteQuery } from '@tanstack/react-query';
import { api, call } from '../../api/client';
import { Button, Card, ErrorText, PageTitle, Spinner } from '../../components/ui';

const select = 'min-h-11 rounded-xl border border-sand-300 bg-white px-3 dark:border-ink-700 dark:bg-ink-950';

/** Who changed what, and every look at sensitive data (spec §8, §9). Newest first, paged. */
export function AuditLog() {
  const [entityType, setEntityType] = useState('');
  const [action, setAction] = useState('');
  const q = useInfiniteQuery({
    queryKey: ['admin', 'audit', entityType, action],
    initialPageParam: undefined as string | undefined,
    queryFn: ({ pageParam }) => call(api.GET('/admin/audit-logs', { params: { query: { limit: 50, ...(entityType && { entityType }), ...(action && { action }), ...(pageParam && { before: pageParam }) } } })),
    getNextPageParam: (last) => last.nextBefore ?? undefined,
  });
  const first = q.data?.pages[0];
  const items = q.data?.pages.flatMap((p) => p.items) ?? [];
  return (
    <div className="space-y-6">
      <PageTitle subtitle="Every admin change, every reviewer approval, and every time someone opened sensitive data (a prescription file, flagged text). Patients appear only as a code.">Audit log</PageTitle>
      <div className="flex flex-wrap gap-3">
        <label className="flex items-center gap-2 text-sm">What
          <select className={select} value={entityType} onChange={(e) => setEntityType(e.target.value)}>
            <option value="">Everything</option>
            {first?.entityTypes.map((t) => <option key={t} value={t}>{t.replace(/_/g, ' ')}</option>)}
          </select>
        </label>
        <label className="flex items-center gap-2 text-sm">Action
          <select className={select} value={action} onChange={(e) => setAction(e.target.value)}>
            <option value="">Any</option>
            {first?.actions.map((a) => <option key={a} value={a}>{a.replace(/_/g, ' ')}</option>)}
          </select>
        </label>
      </div>
      <ErrorText error={q.error} />
      {q.isPending ? <Spinner /> : (
        <Card className="overflow-x-auto p-0">
          <table className="w-full text-left text-sm">
            <thead className="text-ink-500"><tr><th className="px-4 py-3 font-medium">When</th><th className="px-4 py-3 font-medium">Who</th><th className="px-4 py-3 font-medium">Action</th><th className="px-4 py-3 font-medium">On</th><th className="px-4 py-3 font-medium">Details</th></tr></thead>
            <tbody>
              {items.map((r) => (
                <tr key={r.id} className="border-t border-sand-200 align-top dark:border-ink-700">
                  <td className="whitespace-nowrap px-4 py-2 tabular-nums">{new Date(r.createdAt).toLocaleString()}</td>
                  <td className="px-4 py-2">{r.actor ?? 'system'}{r.actorRole && <span className="block text-xs text-ink-500">{r.actorRole.replace('_', ' ')}</span>}</td>
                  <td className="px-4 py-2 font-medium">{r.action.replace(/_/g, ' ')}</td>
                  <td className="px-4 py-2">{r.entityType.replace(/_/g, ' ')}{r.entityId && <span className="block font-mono text-xs text-ink-500">{r.entityId.slice(0, 8)}</span>}</td>
                  <td className="max-w-md px-4 py-2 text-xs text-ink-500"><Details d={r.details} /></td>
                </tr>
              ))}
              {items.length === 0 && <tr><td colSpan={5} className="px-4 py-6 text-center text-ink-500">Nothing recorded yet.</td></tr>}
            </tbody>
          </table>
        </Card>
      )}
      {q.hasNextPage && <Button variant="secondary" onClick={() => void q.fetchNextPage()} disabled={q.isFetchingNextPage}>{q.isFetchingNextPage ? 'Loading…' : 'Older entries'}</Button>}
    </div>
  );
}

function Details({ d }: { d: unknown }) {
  if (d == null) return null;
  const s = JSON.stringify(d);
  return <span title={s} className="line-clamp-2 break-all font-mono">{s.length > 160 ? `${s.slice(0, 160)}…` : s}</span>;
}
