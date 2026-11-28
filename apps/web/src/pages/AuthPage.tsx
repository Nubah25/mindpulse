import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../auth/AuthContext';
import { Button, Card, Disclaimer, ErrorText, Field, Input } from '../components/ui';
import { homeFor } from '../routes';

const schema = z.object({
  email: z.string().email(),
  password: z.string().min(8),
  displayName: z.string().max(60).optional(),
});
type Form = z.infer<typeof schema>;

export function AuthPage({ mode }: { mode: 'login' | 'register' }) {
  const { t } = useTranslation();
  const { signIn, signUp } = useAuth();
  const nav = useNavigate();
  const [error, setError] = useState<unknown>(null);
  const { register, handleSubmit, formState } = useForm<Form>({ resolver: zodResolver(schema) });

  const onSubmit = handleSubmit(async (v) => {
    setError(null);
    try {
      const me = mode === 'login' ? await signIn(v.email, v.password) : await signUp(v.email, v.password, v.displayName || undefined);
      nav(homeFor(me), { replace: true });
    } catch (e) {
      setError(e);
    }
  });

  return (
    <div className="mx-auto flex min-h-screen max-w-md flex-col justify-center gap-6 p-4">
      <header className="text-center">
        <div aria-hidden className="mx-auto mb-3 grid h-14 w-14 place-items-center rounded-full bg-sage-600 text-2xl text-white">◍</div>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('app.name')}</h1>
        <p className="mt-1 text-ink-500">{t('app.tagline')}</p>
      </header>
      <Card>
        <form onSubmit={onSubmit} className="space-y-4" noValidate>
          <h2 className="text-xl font-semibold">{mode === 'login' ? t('auth.signIn') : t('auth.signUp')}</h2>
          {mode === 'register' && (
            <Field label={t('auth.displayName')} htmlFor="displayName">
              <Input id="displayName" autoComplete="nickname" {...register('displayName')} />
            </Field>
          )}
          <Field label={t('auth.email')} htmlFor="email" error={formState.errors.email && 'Enter a valid email'}>
            <Input id="email" type="email" autoComplete="email" {...register('email')} />
          </Field>
          <Field label={t('auth.password')} htmlFor="password" hint={mode === 'register' ? t('auth.passwordHint') : undefined} error={formState.errors.password && t('auth.passwordHint')}>
            <Input id="password" type="password" autoComplete={mode === 'login' ? 'current-password' : 'new-password'} {...register('password')} />
          </Field>
          <ErrorText error={error} />
          <Button type="submit" block disabled={formState.isSubmitting}>
            {mode === 'login' ? t('auth.signIn') : t('auth.signUp')}
          </Button>
          <p className="text-center text-sm text-ink-500">
            {mode === 'login' ? t('auth.noAccount') : t('auth.haveAccount')}{' '}
            <Link className="font-medium text-sage-700 underline dark:text-sage-200" to={mode === 'login' ? '/register' : '/login'}>
              {mode === 'login' ? t('auth.signUp') : t('auth.signIn')}
            </Link>
          </p>
        </form>
      </Card>
      <Disclaimer />
    </div>
  );
}
