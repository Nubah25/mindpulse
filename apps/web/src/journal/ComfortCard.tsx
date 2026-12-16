import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { HelplineModal } from '../components/CompanionSupport';

const btn =
  'inline-flex min-h-12 items-center justify-center rounded-2xl px-4 font-medium focus:outline-none focus-visible:ring-4';

/**
 * Shown after a journal entry saved with a comfort or extra-support event (for a voice note: the lowest mood face).
 * Gentle, not alarming: helplines, the Safe Box, the Companion and full support, and the patient can close it.
 */
export function ComfortCard({ eventId, onClose }: { eventId: string; onClose(): void }) {
  const { t } = useTranslation();
  const [helplines, setHelplines] = useState(false);
  const heading = useRef<HTMLHeadingElement>(null);
  useEffect(() => heading.current?.focus(), []);
  return (
    <section aria-labelledby="comfort-title" className="space-y-3 rounded-3xl border border-sage-200 bg-sage-50 p-5 dark:border-sage-800 dark:bg-sage-900/40">
      <h2 id="comfort-title" ref={heading} tabIndex={-1} className="text-lg font-semibold text-sage-800 focus:outline-none dark:text-sage-100">
        {t('journal.comfort.title')}
      </h2>
      <p className="text-ink-700 dark:text-sand-200">{t('journal.comfort.body')}</p>
      <div className="grid gap-2 sm:grid-cols-2">
        <button type="button" aria-haspopup="dialog" onClick={() => setHelplines(true)}
          className={`${btn} bg-helpline-tint text-helpline-ink hover:bg-helpline-tint-hover focus-visible:ring-helpline-ink/30 dark:bg-helpline-dark-tint dark:text-helpline-dark-ink`}>
          {t('chat.supportBar.helpline')}
        </button>
        <Link to="/app/safebox"
          className={`${btn} bg-safebox-tint text-safebox-ink hover:bg-safebox-tint-hover focus-visible:ring-safebox-ink/30 dark:bg-safebox-dark-tint dark:text-safebox-dark-ink`}>
          {t('chat.supportBar.safebox')}
        </Link>
        <Link to="/app/chat"
          className={`${btn} border border-sage-300 text-sage-800 hover:bg-white focus-visible:ring-sage-200 dark:border-sage-700 dark:text-sage-100 dark:hover:bg-ink-900`}>
          {t('journal.comfort.companion')}
        </Link>
        <Link to={`/app/support?event=${encodeURIComponent(eventId)}`}
          className={`${btn} border border-rose-200 font-semibold text-rose-700 hover:bg-rose-50 focus-visible:ring-rose-200 dark:border-rose-700/40 dark:text-rose-100 dark:hover:bg-rose-700/20`}>
          {t('nav.support')}
        </Link>
      </div>
      <button type="button" onClick={onClose} className="min-h-12 px-2 text-sm text-ink-500 underline hover:text-ink-700 dark:text-sand-200">
        {t('journal.comfort.close')}
      </button>
      {helplines && <HelplineModal onClose={() => setHelplines(false)} />}
    </section>
  );
}
