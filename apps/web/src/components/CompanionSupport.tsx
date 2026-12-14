/**
 * The Companion's support bar ("Talk to a Helpline" · "Open My Safe Box"): an always-visible safety shortcut at the
 * top of the chat, part of the layout (never floating over the conversation). The helpline modal lists the
 * admin-configured helplines with Call links and the person's trusted contact. It is a shortcut, not a replacement:
 * the crisis flow inside the chat is unchanged.
 */
import { useEffect, useRef, type KeyboardEvent } from 'react';
import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../api/client';
import { cx } from './ui';

type Helpline = { id: string; name: string; phone: string; hours: string };
type Contact = { id: string; name: string; phone: string };

/** Last list that loaded, so the modal is never empty offline. */
const CACHE_KEY = 'mp.helplines';
/** If nothing has ever loaded: Bangladesh's national emergency number. */
const DEFAULT_HELPLINES: Helpline[] = [{ id: 'default-999', name: 'National Emergency Service', phone: '999', hours: '24/7' }];

const tel = (phone: string) => `tel:${phone.replace(/[^+\d]/g, '')}`;

function PhoneIcon() {
  return (
    <svg aria-hidden width="18" height="18" viewBox="0 0 24 24" fill="none" className="shrink-0">
      <path d="M6.6 3h3l1.5 4.5-2.1 1.3a12 12 0 006.2 6.2l1.3-2.1L21 14.4v3A2.6 2.6 0 0118.4 20 15.4 15.4 0 014 5.6 2.6 2.6 0 016.6 3z" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
    </svg>
  );
}
function LockIcon() {
  return (
    <svg aria-hidden width="18" height="18" viewBox="0 0 24 24" fill="none" className="shrink-0">
      <rect x="4.5" y="10.5" width="15" height="10" rx="2.5" stroke="currentColor" strokeWidth="1.8" />
      <path d="M8 10.5V8a4 4 0 018 0v2.5" stroke="currentColor" strokeWidth="1.8" />
    </svg>
  );
}

const pill = 'flex min-h-12 min-w-0 items-center justify-center gap-2 rounded-2xl px-3 text-[0.95rem] font-medium transition active:scale-[0.98] focus:outline-none focus-visible:ring-4';

/** Two equal pills under the Companion header. Short labels below 400 px; the accessible name is always the full label. */
export function SupportBar({ onHelpline }: { onHelpline(): void }) {
  const { t } = useTranslation();
  const label = (full: string, short: string) => (
    <>
      <span className="truncate max-[399px]:hidden">{full}</span>
      <span className="truncate min-[400px]:hidden">{short}</span>
    </>
  );
  return (
    <div className="grid grid-cols-2 gap-2.5 border-b border-sand-200 pb-3 dark:border-ink-700">
      <button type="button" onClick={onHelpline} aria-label={t('chat.supportBar.helpline')} aria-haspopup="dialog"
        className={cx(pill, 'bg-helpline-tint text-helpline-ink hover:bg-helpline-tint-hover focus-visible:ring-helpline-ink/30 dark:bg-helpline-dark-tint dark:text-helpline-dark-ink dark:hover:bg-helpline-dark-tint-hover')}>
        <PhoneIcon />
        {label(t('chat.supportBar.helpline'), t('chat.supportBar.helplineShort'))}
      </button>
      <Link to="/app/safebox" aria-label={t('chat.supportBar.safebox')}
        className={cx(pill, 'bg-safebox-tint text-safebox-ink hover:bg-safebox-tint-hover focus-visible:ring-safebox-ink/30 dark:bg-safebox-dark-tint dark:text-safebox-dark-ink dark:hover:bg-safebox-dark-tint-hover')}>
        <LockIcon />
        {label(t('chat.supportBar.safebox'), t('chat.supportBar.safeboxShort'))}
      </Link>
    </div>
  );
}

/** Helplines (from the admin crisis settings) with Call links, the trusted contact, and a way to full support. */
export function HelplineModal({ onClose }: { onClose(): void }) {
  const { t } = useTranslation();
  const ref = useRef<HTMLDialogElement>(null);
  const q = useQuery({ queryKey: ['support', 'emergency'], queryFn: () => call(api.GET('/support/emergency', { params: { query: {} } })) });

  useEffect(() => {
    if (ref.current && !ref.current.open) ref.current.showModal?.();
  }, []);
  useEffect(() => {
    if (q.data?.helplines?.length) {
      try { localStorage.setItem(CACHE_KEY, JSON.stringify(q.data.helplines)); } catch { /* ignore */ }
    }
  }, [q.data]);

  let saved: Helpline[] = [];
  try { saved = JSON.parse(localStorage.getItem(CACHE_KEY) ?? '[]') as Helpline[]; } catch { /* ignore */ }
  const helplines: Helpline[] = q.data?.helplines?.length ? q.data.helplines : saved.length ? saved : DEFAULT_HELPLINES;
  const contact: Contact | undefined = q.data?.emergencyContacts?.[0];
  const close = () => { ref.current?.close?.(); onClose(); };
  // Keep Tab inside the modal (the browser would otherwise move on to its own toolbar after the last button).
  const trap = (e: KeyboardEvent<HTMLDialogElement>) => {
    if (e.key !== 'Tab' || !ref.current) return;
    const items = [...ref.current.querySelectorAll<HTMLElement>('a[href], button:not([disabled])')];
    if (!items.length) return;
    const first = items[0], last = items[items.length - 1];
    if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last.focus(); }
    else if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first.focus(); }
  };

  return (
    <dialog ref={ref} aria-labelledby="helpline-title" aria-describedby="helpline-body" onCancel={(e) => { e.preventDefault(); close(); }} onKeyDown={trap}
      onClick={(e) => { if (e.target === ref.current) close(); }}
      className="w-[min(30rem,calc(100%-2rem))] rounded-3xl bg-white p-0 text-ink-900 shadow-2xl backdrop:bg-ink-950/50 dark:bg-ink-900 dark:text-sand-100">
      <div className="max-h-[85vh] overflow-y-auto p-6">
        <div className="flex items-start justify-between gap-3">
          <h2 id="helpline-title" className="text-xl font-semibold">{t('chat.helplines.title')}</h2>
          <button type="button" onClick={close} aria-label={t('chat.helplines.close')}
            className="grid h-11 w-11 shrink-0 place-items-center rounded-full text-ink-500 hover:bg-sand-100 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-950">
            <svg aria-hidden width="18" height="18" viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18" stroke="currentColor" strokeWidth="2" strokeLinecap="round" /></svg>
          </button>
        </div>
        <p id="helpline-body" className="mt-1 text-ink-700 dark:text-sand-200">{t('chat.helplines.body')}</p>
        {q.isError && <p role="status" className="mt-2 text-sm text-ink-500">{t('chat.helplines.offline')}</p>}
        <ul className="mt-4 space-y-2">
          {helplines.map((h) => (
            <li key={h.id} className="flex items-center gap-3 rounded-2xl bg-helpline-tint/60 p-3 dark:bg-helpline-dark-tint/60">
              <div className="min-w-0 flex-1">
                <p className="font-medium">{h.name}</p>
                <p className="text-sm text-ink-700 dark:text-sand-200"><span className="font-mono">{h.phone}</span> · {h.hours}</p>
              </div>
              <a href={tel(h.phone)} aria-label={t('chat.helplines.callAria', { name: h.name })}
                className="inline-flex min-h-11 shrink-0 items-center gap-1.5 rounded-xl bg-sage-600 px-4 font-medium text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
                <PhoneIcon />{t('chat.helplines.call')}
              </a>
            </li>
          ))}
        </ul>
        <div className="mt-4 grid gap-2">
          {contact && (
            <a href={tel(contact.phone)} className="inline-flex min-h-12 items-center justify-center rounded-2xl bg-sage-600 px-4 py-2 text-center font-medium text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
              {t('emergency.callTrusted', { name: contact.name })}
            </a>
          )}
          <Link to="/app/support" onClick={close}
            className="inline-flex min-h-12 items-center justify-center rounded-2xl px-4 font-medium text-sage-800 ring-1 ring-sage-300 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300 dark:text-sage-100 dark:ring-sage-700 dark:hover:bg-ink-950">
            {t('chat.helplines.openSupport')}
          </Link>
        </div>
      </div>
    </dialog>
  );
}
