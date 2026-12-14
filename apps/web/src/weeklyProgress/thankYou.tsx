/**
 * The Weekly Progress Thank You card (web), shown once after every saved week. Warm words chosen for the
 * week's band, a small flower, and two ways on — both to the Weekly Progress page. Support is offered as a
 * quiet link after "Yes" / "I'd rather not say", and opens only if the person taps it.
 */
import { useEffect, useRef, type CSSProperties } from 'react';
import { useTranslation } from 'react-i18next';

/** How many messages each set has (strings: weeklyProgress.thankYou.messages.<set>.<n>). Same as the phone. */
export const THANK_YOU_COUNTS = { low: 3, moderate: 2, high: 2 } as const;
type MessageSet = keyof typeof THANK_YOU_COUNTS;
/** Where the last message is remembered, so next week's is different. */
export const THANK_YOU_STORAGE_KEY = 'mp.wp.lastThankYou';

export interface ThankYouPick {
  set: MessageSet;
  index: number;
  /** "You're doing a little better than last week…" — an Improving trend, never with a "Yes". */
  improving: boolean;
  /** "If you'd like to talk to someone…" with the quiet Get support link ("Yes" / "I'd rather not say"). */
  supportLine: boolean;
}
export const pickKey = (p: ThankYouPick) => `${p.set}.${p.index}`;

/** The set follows the band; "Yes" / "I'd rather not say" always use the hard-time set. Never last time's message. */
export function pickThankYou(o: { band?: string | null; trend?: string | null; safety?: string | null; lastKey?: string | null; random?: () => number }): ThankYouPick {
  const sensitive = o.safety === 'yes' || o.safety === 'declined';
  const set: MessageSet = sensitive ? 'high' : o.band && o.band in THANK_YOU_COUNTS ? (o.band as MessageSet) : 'moderate';
  const n: number = THANK_YOU_COUNTS[set];
  const choices = Array.from({ length: n }, (_, i) => i).filter((i) => n === 1 || `${set}.${i}` !== o.lastKey);
  const index = choices[Math.floor((o.random ?? Math.random)() * choices.length)];
  return { set, index, improving: o.trend === 'improving' && o.safety !== 'yes', supportLine: sensitive };
}

/** Picks this week's message and remembers it (localStorage) so it isn't repeated next week. */
export function pickAndRemember(o: { band?: string | null; trend?: string | null; safety?: string | null }): ThankYouPick {
  let lastKey: string | null = null;
  try {
    lastKey = localStorage.getItem(THANK_YOU_STORAGE_KEY);
  } catch { /* private mode: just pick */ }
  const pick = pickThankYou({ ...o, lastKey });
  try {
    localStorage.setItem(THANK_YOU_STORAGE_KEY, pickKey(pick));
  } catch { /* ignore */ }
  return pick;
}

export type ThankYouExit = 'progress' | 'support';

const PETALS = ['#f4b6c2', '#f7d08a', '#b9a7e0', '#9cc5b5'];

/**
 * The card itself: a native modal <dialog> (focus moves in and stays in; Esc closes), lavender → peach,
 * scaling 0.9 → 1 with a fade and a short petal burst; reduced motion keeps only a fade.
 * Every way out — See my progress, Close, Esc, a click outside — calls onExit('progress').
 */
export function ThankYouModal({ pick, onExit }: { pick: ThankYouPick; onExit(e: ThankYouExit): void }) {
  const { t } = useTranslation();
  const ref = useRef<HTMLDialogElement>(null);
  const primary = useRef<HTMLButtonElement>(null);
  const done = useRef(false);
  const exit = (e: ThankYouExit) => {
    if (done.current) return;
    done.current = true;
    ref.current?.close?.();
    onExit(e);
  };
  useEffect(() => {
    const d = ref.current;
    if (d && !d.open) d.showModal?.();
    primary.current?.focus();
  }, []);
  const base = `weeklyProgress.thankYou.messages.${pick.set}.${pick.index}`;

  return (
    <dialog
      ref={ref}
      aria-labelledby="wp-thanks-title"
      aria-describedby="wp-thanks-body"
      onCancel={(e) => { e.preventDefault(); exit('progress'); }}
      onClick={(e) => { if (e.target === ref.current) exit('progress'); }} // a click on the backdrop
      className="w-[min(26rem,calc(100%-2rem))] overflow-visible bg-transparent p-0 backdrop:bg-ink-950/50"
    >
      <div className="ty-card relative animate-ty-in rounded-3xl bg-gradient-to-br from-[#eee8f8] to-[#ffebdd] p-6 text-center text-ink-900 shadow-2xl motion-reduce:animate-ty-fade">
        <div aria-hidden className="relative mx-auto h-24 w-24">
          {Array.from({ length: 14 }, (_, i) => {
            const a = (i / 14) * 2 * Math.PI + 0.3;
            const d = 56 + (i % 3) * 16;
            const style = { '--dx': `${Math.cos(a) * d}px`, '--dy': `${Math.sin(a) * d}px`, backgroundColor: PETALS[i % PETALS.length] } as CSSProperties;
            return <span key={i} style={style} className="absolute left-1/2 top-1/2 -ml-1 -mt-1 h-2 w-2 animate-ty-petal rounded-full opacity-0 motion-reduce:hidden" />;
          })}
          <svg viewBox="0 0 80 80" className="h-24 w-24">
            <defs>
              <radialGradient id="ty-sun"><stop offset="0%" stopColor="#fff3d6" /><stop offset="100%" stopColor="#fff3d6" stopOpacity="0" /></radialGradient>
            </defs>
            <circle cx="40" cy="40" r="40" fill="url(#ty-sun)" />
            {Array.from({ length: 6 }, (_, i) => {
              const a = (i * Math.PI) / 3;
              return <circle key={i} cx={40 + Math.cos(a) * 13} cy={40 + Math.sin(a) * 13} r="9" fill="#f4b6c2" />;
            })}
            <circle cx="40" cy="40" r="9" fill="#f7c35f" />
          </svg>
        </div>
        <h2 id="wp-thanks-title" className="mt-3 text-xl font-semibold">{t(`${base}.title`)}</h2>
        <div id="wp-thanks-body">
          <p className="mt-2">{t(`${base}.body`)}</p>
          {pick.improving && <p className="mt-3 font-semibold">{t('weeklyProgress.thankYou.improving')}</p>}
          {pick.supportLine && <p className="mt-4 text-[0.95rem]">{t('weeklyProgress.thankYou.supportLine')}</p>}
        </div>
        {pick.supportLine && (
          <button type="button" onClick={() => exit('support')}
            className="mt-1 inline-flex min-h-12 items-center rounded-xl px-3 font-medium text-sage-800 underline underline-offset-4 hover:bg-white/50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
            {t('weeklyProgress.thankYou.getSupport')}
          </button>
        )}
        <div className="mt-5 grid gap-1">
          <button ref={primary} type="button" onClick={() => exit('progress')}
            className="min-h-12 rounded-2xl bg-sage-600 px-5 font-medium text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
            {t('weeklyProgress.thankYou.seeProgress')}
          </button>
          <button type="button" onClick={() => exit('progress')}
            className="min-h-12 rounded-2xl px-5 font-medium text-sage-800 hover:bg-white/50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">
            {t('weeklyProgress.thankYou.close')}
          </button>
        </div>
      </div>
    </dialog>
  );
}
