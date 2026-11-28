import { useEffect, useRef } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { Button, Disclaimer, ErrorText, Spinner } from '../../components/ui';

/** Full-screen Emergency Support (spec §7.8). Closable, but returns on Today until acknowledged. */
export function Emergency() {
  const { t } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const [params] = useSearchParams();
  const eventId = params.get('event') ?? undefined;
  const heading = useRef<HTMLHeadingElement>(null);

  const q = useQuery({
    queryKey: ['support', 'emergency', eventId],
    queryFn: () => call(api.GET('/support/emergency', { params: { query: { eventId } } })),
  });
  const pending = q.data?.pendingEvents ?? [];
  const ack = useMutation({
    mutationFn: async () => {
      for (const ev of pending) await call(api.POST('/support/events/{id}/ack', { params: { path: { id: ev.id } } }));
    },
    onSuccess: async () => {
      await qc.invalidateQueries({ queryKey: ['support'] });
      nav('/app', { replace: true });
    },
  });

  useEffect(() => {
    if (!q.data) return;
    heading.current?.focus();
    // The server has now logged this event as shown; drop Today's cached copy so it refetches
    // and shows the banner instead of reopening this screen.
    qc.removeQueries({ queryKey: ['support', 'emergency'], exact: true });
  }, [q.data, qc]);

  if (q.isPending) return <Spinner />;
  if (q.error) return <ErrorText error={q.error} />;
  const d = q.data;
  const trusted = d.emergencyContacts[0];

  return (
    <div role="dialog" aria-modal="true" aria-labelledby="em-title" className="fixed inset-0 z-50 overflow-y-auto bg-sand-50 dark:bg-ink-950">
      <div className="mx-auto flex min-h-full max-w-lg flex-col gap-5 p-6 py-10">
        <div aria-hidden className="mx-auto grid h-16 w-16 place-items-center rounded-full bg-rose-100 text-3xl text-rose-600 dark:bg-rose-700/30">♡</div>
        <h1 id="em-title" ref={heading} tabIndex={-1} className="text-center text-3xl font-semibold text-ink-900 outline-none dark:text-sand-50">{t('emergency.title')}</h1>
        <p className="text-center text-lg text-ink-700 dark:text-sand-200">{t('emergency.subtitle')}</p>

        {trusted && (
          <a href={`tel:${trusted.phone.replace(/[^+\d]/g, '')}`} className="flex min-h-16 items-center justify-center rounded-3xl bg-sage-600 px-6 text-xl font-semibold text-white shadow hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
            📞 {t('emergency.callTrusted', { name: trusted.name })}
          </a>
        )}
        {d.emergencyNumber && (
          <a href={`tel:${d.emergencyNumber}`} className="flex min-h-14 items-center justify-center rounded-3xl bg-rose-600 px-6 text-lg font-semibold text-white hover:bg-rose-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-rose-300">
            {t('emergency.callEmergency', { number: d.emergencyNumber })}
          </a>
        )}

        <section aria-labelledby="hl" className="rounded-3xl bg-white p-5 ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700">
          <h2 id="hl" className="mb-3 font-semibold">{t('emergency.helplines')}</h2>
          <ul className="space-y-2">
            {d.helplines.map((h) => (
              <li key={h.id}>
                <a href={`tel:${h.phone.replace(/[^+\d]/g, '')}`} className="flex min-h-12 items-center justify-between gap-3 rounded-2xl px-3 py-2 hover:bg-sand-50 dark:hover:bg-ink-950">
                  <span>
                    <span className="block font-medium">{h.name}</span>
                    <span className="text-sm text-ink-500">{h.hours}{!h.verified && ` · ${t('emergency.unverified')}`}</span>
                  </span>
                  <span className="whitespace-nowrap font-mono text-sage-700 dark:text-sage-200">{h.phone}</span>
                </a>
              </li>
            ))}
          </ul>
        </section>

        {d.openSafeBox && <p className="rounded-2xl bg-sage-50 p-4 text-sage-900 dark:bg-sage-900 dark:text-sage-50">🔒 {t('emergency.safebox')}</p>}
        <Disclaimer />
        <ErrorText error={ack.error} />
        <div className="grid gap-2 sm:grid-cols-2">
          <Button variant="secondary" onClick={() => nav('/app')}>{t('emergency.later')}</Button>
          <Button onClick={() => ack.mutate()} disabled={ack.isPending}>{t('emergency.ack')}</Button>
        </div>
      </div>
    </div>
  );
}
