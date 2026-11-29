import { useEffect, useRef } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { Disclaimer, ErrorText, Spinner } from '../../components/ui';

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
    <div role="dialog" aria-modal="true" aria-labelledby="em-title" className="fixed inset-0 z-50 overflow-y-auto bg-rose-50 dark:bg-ink-950">
      <div className="mx-auto flex min-h-full max-w-lg flex-col gap-4 p-6 py-10">
        <div aria-hidden className="mx-auto grid h-16 w-16 place-items-center rounded-full bg-white text-rose-500 shadow-sm dark:bg-ink-900">
          <svg width="30" height="30" viewBox="0 0 24 24" fill="none"><path d="M12 21s-7.5-4.6-10-9.3C.5 7.8 2.8 4 6.4 4c2 0 3.5 1.1 5.6 3.4C14.1 5.1 15.6 4 17.6 4c3.6 0 5.9 3.8 4.4 7.7C19.5 16.4 12 21 12 21z" stroke="currentColor" strokeWidth="1.8" /></svg>
        </div>
        <h1 id="em-title" ref={heading} tabIndex={-1} className="text-center text-3xl font-semibold text-ink-900 outline-none dark:text-sand-50">{t('emergency.title')}</h1>
        <p className="-mt-2 text-center text-lg text-ink-500 dark:text-sand-200">{t('emergency.subtitle')}</p>

        {trusted && (
          <a href={`tel:${trusted.phone.replace(/[^+\d]/g, '')}`} className="flex min-h-16 items-center justify-between gap-3 rounded-3xl bg-rose-500 px-6 text-lg font-semibold text-white shadow hover:bg-rose-600 focus:outline-none focus-visible:ring-4 focus-visible:ring-rose-300">
            <span>📞 {t('emergency.callTrusted', { name: trusted.name })}</span><span aria-hidden>›</span>
          </a>
        )}

        <section aria-labelledby="hl" className="rounded-3xl bg-white p-5 ring-1 ring-rose-100 dark:bg-ink-900 dark:ring-ink-700">
          <h2 id="hl" className="mb-2 font-semibold">{t('emergency.helplines')}</h2>
          <ul className="divide-y divide-sand-100 dark:divide-ink-700">
            {d.emergencyNumber && (
              <li className="flex min-h-14 items-center justify-between gap-3 py-2">
                <span className="font-medium">{t('emergency.callEmergency', { number: d.emergencyNumber })}</span>
                <a href={`tel:${d.emergencyNumber}`} aria-label={t('emergency.callEmergency', { number: d.emergencyNumber })} className="inline-flex min-h-10 items-center rounded-full border-2 border-rose-500 px-4 text-sm font-semibold text-rose-600 hover:bg-rose-50 dark:text-rose-100 dark:hover:bg-rose-700/20">{t('emergency.call')}</a>
              </li>
            )}
            {d.helplines.filter((h) => h.phone.replace(/[^+\d]/g, '') !== d.emergencyNumber).map((h) => (
              <li key={h.id} className="flex min-h-14 items-center justify-between gap-3 py-2">
                <span>
                  <span className="block font-medium">{h.name}</span>
                  <span className="text-sm text-ink-500">{h.phone}{h.hours && ` · ${h.hours}`}{!h.verified && ` · ${t('emergency.unverified')}`}</span>
                </span>
                <a href={`tel:${h.phone.replace(/[^+\d]/g, '')}`} aria-label={`${t('emergency.call')} ${h.name}`} className="inline-flex min-h-10 items-center rounded-full border-2 border-rose-500 px-4 text-sm font-semibold text-rose-600 hover:bg-rose-50 dark:text-rose-100 dark:hover:bg-rose-700/20">{t('emergency.call')}</a>
              </li>
            ))}
          </ul>
        </section>

        <Link to="/app/safebox" className="flex min-h-14 items-center justify-between rounded-3xl bg-white px-6 font-semibold ring-1 ring-sand-200 hover:ring-sage-300 dark:bg-ink-900 dark:ring-ink-700">
          <span>🔒 {t('emergency.openSafebox')}</span><span aria-hidden>›</span>
        </Link>
        <p className="rounded-3xl bg-white px-5 py-4 text-ink-500 dark:bg-ink-900 dark:text-sand-200">{t('emergency.safeboxNote')}</p>
        <Disclaimer />
        <ErrorText error={ack.error} />
        <button
          type="button" onClick={() => ack.mutate()} disabled={ack.isPending}
          className="mx-auto min-h-11 rounded-xl px-4 font-medium text-ink-500 underline underline-offset-4 hover:text-ink-900 disabled:opacity-50 dark:text-sand-200"
        >
          {t('emergency.safe')}
        </button>
      </div>
    </div>
  );
}
