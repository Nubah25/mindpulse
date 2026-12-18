import { forwardRef, useState, type ButtonHTMLAttributes, type InputHTMLAttributes, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

const cx = (...c: (string | false | null | undefined)[]) => c.filter(Boolean).join(' ');

type Variant = 'primary' | 'secondary' | 'ghost' | 'danger';
const variants: Record<Variant, string> = {
  primary: 'bg-sage-600 text-white hover:bg-sage-700 focus-visible:ring-sage-400',
  secondary: 'bg-sage-100 text-sage-900 hover:bg-sage-200 dark:bg-sage-900 dark:text-sage-100 dark:hover:bg-sage-800',
  ghost: 'text-sage-700 hover:bg-sage-50 dark:text-sage-200 dark:hover:bg-ink-900',
  danger: 'bg-rose-600 text-white hover:bg-rose-700 focus-visible:ring-rose-500',
};

export const Button = forwardRef<HTMLButtonElement, ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; block?: boolean }>(
  ({ variant = 'primary', block, className, ...p }, ref) => (
    <button
      ref={ref}
      {...p}
      className={cx(
        'inline-flex min-h-12 items-center justify-center gap-2 rounded-2xl px-5 text-base font-medium transition',
        'focus:outline-none focus-visible:ring-4 disabled:cursor-not-allowed disabled:opacity-50',
        variants[variant],
        block && 'w-full',
        className,
      )}
    />
  ),
);

export const Input = forwardRef<HTMLInputElement, InputHTMLAttributes<HTMLInputElement>>(({ className, ...p }, ref) => (
  <input
    ref={ref}
    {...p}
    className={cx(
      'min-h-12 w-full rounded-xl border border-sand-300 bg-white px-4 text-base',
      'focus:border-sage-500 focus:outline-none focus:ring-4 focus:ring-sage-100',
      'dark:border-ink-700 dark:bg-ink-900 dark:focus:ring-sage-900',
      className,
    )}
  />
));

/** A password box with an eye button that shows or hides what was typed. Hidden by default. */
export const PasswordInput = forwardRef<HTMLInputElement, Omit<InputHTMLAttributes<HTMLInputElement>, 'type'>>(
  ({ className, ...p }, ref) => {
    const { t } = useTranslation();
    const [shown, setShown] = useState(false);
    const label = shown ? t('auth.hidePassword') : t('auth.showPassword');
    return (
      <div className="relative">
        <Input ref={ref} {...p} type={shown ? 'text' : 'password'} className={cx('pr-14', className)} />
        <button
          type="button"
          onClick={() => setShown((v) => !v)}
          aria-label={label}
          title={label}
          aria-controls={p.id}
          className="absolute inset-y-0 right-1 my-auto flex h-11 w-11 items-center justify-center rounded-lg text-ink-500 hover:text-ink-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-100 dark:text-sand-300 dark:hover:text-sand-100 dark:focus-visible:ring-sage-900"
        >
          <svg aria-hidden="true" viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
            <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12Z" />
            <circle cx="12" cy="12" r="3" />
            {shown && <path d="M3 3l18 18" />}
          </svg>
        </button>
      </div>
    );
  },
);

export function Field({ label, hint, error, children, htmlFor }: { label: ReactNode; hint?: ReactNode; error?: string; children: ReactNode; htmlFor?: string }) {
  return (
    <div className="space-y-1.5">
      <label htmlFor={htmlFor} className="block text-sm font-medium text-ink-700 dark:text-sand-200">
        {label}
      </label>
      {children}
      {hint && !error && <p className="text-sm text-ink-500">{hint}</p>}
      {error && (
        <p role="alert" className="text-sm text-rose-600">
          {error}
        </p>
      )}
    </div>
  );
}

export function Card({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <section className={cx('rounded-3xl bg-white p-6 shadow-sm ring-1 ring-sand-200 dark:bg-ink-900 dark:ring-ink-700', className)}>
      {children}
    </section>
  );
}

/** Large, toggleable pill — used for single and multi choice answers. */
export function Choice({ selected, onClick, children, name }: { selected: boolean; onClick(): void; children: ReactNode; name?: string }) {
  return (
    <button
      type="button"
      role={name ? 'radio' : 'checkbox'}
      aria-checked={selected}
      onClick={onClick}
      className={cx(
        'min-h-12 rounded-2xl border-2 px-4 py-2 text-left text-base transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
        selected
          ? 'border-sage-600 bg-sage-50 text-sage-900 dark:bg-sage-900 dark:text-sage-50'
          : 'border-sand-200 bg-white hover:border-sage-300 dark:border-ink-700 dark:bg-ink-900',
      )}
    >
      {children}
    </button>
  );
}

export function Disclaimer({ className }: { className?: string }) {
  const { t } = useTranslation();
  return (
    <p className={cx('rounded-2xl bg-sand-100 px-4 py-3 text-sm text-ink-700 dark:bg-ink-900 dark:text-sand-200', className)}>
      <span aria-hidden>ⓘ </span>
      {t('disclaimer')}
    </p>
  );
}

export function ErrorText({ error }: { error: unknown }) {
  const { t } = useTranslation();
  if (!error) return null;
  return (
    <p role="alert" className="rounded-xl bg-rose-50 px-4 py-3 text-sm text-rose-700 dark:bg-rose-700/20 dark:text-rose-100">
      {error instanceof Error ? error.message : t('common.error')}
    </p>
  );
}

export function Spinner() {
  const { t } = useTranslation();
  return (
    <div role="status" className="flex min-h-[40vh] items-center justify-center text-ink-500">
      {t('common.loading')}
    </div>
  );
}

/** Two or more tabs in a soft track — the Daily/Weekly and Voice/Text switches. */
export function Segmented<T extends string>({ value, onChange, options, label }: { value: T; onChange(v: T): void; options: { value: T; label: ReactNode }[]; label: string }) {
  return (
    <div role="tablist" aria-label={label} className="flex rounded-2xl bg-sage-50 p-1 dark:bg-ink-900">
      {options.map((o) => (
        <button
          key={o.value}
          type="button"
          role="tab"
          aria-selected={value === o.value}
          onClick={() => onChange(o.value)}
          className={cx(
            'min-h-11 flex-1 rounded-xl px-3 text-sm font-medium transition focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200',
            value === o.value ? 'bg-sage-600 text-white shadow-sm' : 'text-ink-500 hover:text-sage-800 dark:text-sand-200',
          )}
        >
          {o.label}
        </button>
      ))}
    </div>
  );
}

export function PageTitle({ children, subtitle }: { children: ReactNode; subtitle?: ReactNode }) {
  return (
    <header>
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{children}</h1>
      {subtitle && <p className="mt-1 text-ink-500 dark:text-sand-200">{subtitle}</p>}
    </header>
  );
}

export { cx };

/** Version + commit, so a bug report can say exactly which build it came from. */
export function AppVersion() {
  return <p className="text-center text-xs text-ink-500">MindPulse {__APP_VERSION__} · {__APP_COMMIT__}</p>;
}
