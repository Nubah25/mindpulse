import { useEffect, useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../auth/AuthContext';
import { AppVersion, Button, Card, Disclaimer, ErrorText, Field, Input, PasswordInput } from '../components/ui';
import { homeFor } from '../routes';
import logo from '../assets/brand/mindpulse-icon.svg';

// Plain checks instead of a form library: this page is in the first download for every visitor,
// and zod + react-hook-form would more than double it. (The server validates again anyway.)
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** Sign in. (Creating an account is the separate sign-up page: SignupPage.) */
export function AuthPage() {
  // Shown once, right after "Delete my data".
  const [deleted] = useState(() => sessionStorage.getItem('mp.accountDeleted') === '1');
  useEffect(() => sessionStorage.removeItem('mp.accountDeleted'), []);
  const { t } = useTranslation();
  const { signIn } = useAuth();
  const nav = useNavigate();
  const [error, setError] = useState<unknown>(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [checked, setChecked] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const emailBad = checked && !EMAIL.test(email.trim());
  const passwordBad = checked && password.length < 8;

  const onSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setChecked(true);
    if (!EMAIL.test(email.trim()) || password.length < 8) return;
    setError(null);
    setSubmitting(true);
    try {
      const me = await signIn(email.trim().toLowerCase(), password);
      nav(homeFor(me), { replace: true });
    } catch (err) {
      setError(err);
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="mx-auto flex min-h-screen max-w-md flex-col justify-center gap-6 p-4">
      <header className="text-center">
        <img src={logo} alt="" width={56} height={56} className="mx-auto mb-3 h-14 w-14" />
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('app.name')}</h1>
        <p className="mt-1 text-ink-500">{t('app.tagline')}</p>
      </header>
      {deleted && <p role="status" className="rounded-2xl bg-sage-50 px-4 py-3 text-center text-sage-800 dark:bg-sage-900 dark:text-sage-50">{t('settings.deleted')}</p>}
      <Card>
        <form onSubmit={(e) => void onSubmit(e)} className="space-y-4" noValidate>
          <h2 className="text-xl font-semibold">{t('auth.signIn')}</h2>
          <Field label={t('auth.email')} htmlFor="email" error={emailBad ? 'Enter a valid email' : undefined}>
            <Input id="email" type="email" autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} />
          </Field>
          <Field label={t('auth.password')} htmlFor="password" error={passwordBad ? t('auth.passwordHint') : undefined}>
            <PasswordInput id="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
          </Field>
          <ErrorText error={error} />
          <Button type="submit" block disabled={submitting}>
            {t('auth.signIn')}
          </Button>
          <p className="text-center text-sm text-ink-500">
            {t('auth.noAccount')}{' '}
            <Link className="font-medium text-sage-700 underline dark:text-sage-200" to="/register">
              {t('auth.signUp')}
            </Link>
          </p>
        </form>
      </Card>
      <p className="text-center">
        <Link to="/download" className="inline-flex min-h-11 items-center gap-2 rounded-xl px-3 font-medium text-sage-700 underline dark:text-sage-200">
          <span aria-hidden>📱</span> {t('download.link')}
        </Link>
      </p>
      <Disclaimer />
      <AppVersion />
    </div>
  );
}
