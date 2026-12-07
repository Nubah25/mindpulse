import { useRef, useState, type ReactNode } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Controller, useFieldArray, useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../auth/AuthContext';
import { Button, Card, Choice, Disclaimer, ErrorText, Field, Input } from '../components/ui';
import { uploadPrescription } from './patient/Medicine';

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;
const MAX_UPLOAD = 5 * 1024 * 1024;

const schema = z
  .object({
    fullName: z.string().trim().min(1, 'Add your full name').max(80),
    age: z.preprocess(
      (v) => (v === '' || v == null ? undefined : Number(v)),
      z
        .number({ required_error: 'Enter your age as a number', invalid_type_error: 'Enter your age as a number' })
        .int('Age must be a whole number')
        .positive('Age must be a positive number')
        .min(13, 'You must be at least 13')
        .max(120, 'Enter a real age'),
    ),
    email: z.string().trim().email('Enter a valid email address'),
    password: z.string().min(8, 'At least 8 characters'),
    occupation: z.enum(['student', 'work', 'other']).optional(),
    bedtime: z.union([z.literal(''), z.string().regex(HHMM)]).optional(),
    wakeTime: z.union([z.literal(''), z.string().regex(HHMM)]).optional(),
    contacts: z
      .array(
        z.object({
          name: z.string().trim().min(1, 'Add a name').max(80),
          relation: z.string().trim().min(1, 'Add the relationship').max(40),
          phone: z.string().trim().regex(/^\+?[0-9 ()-]{6,20}$/, 'Enter a valid phone number'),
        }),
      )
      .min(1, 'Add at least one emergency contact'),
    medications: z.array(z.object({ name: z.string().trim().max(120) })),
    acceptedDisclaimer: z.literal(true, { errorMap: () => ({ message: 'Please read and accept this to continue' }) }),
  })
  .refine((v) => !v.bedtime === !v.wakeTime, { message: 'Add both bedtime and wake-up time, or leave both empty', path: ['wakeTime'] });
type FormIn = z.input<typeof schema>;
type Form = z.output<typeof schema>;

/** The whole sign-up on one page: required details first, optional ones after, one button. */
export function SignupPage() {
  const { t, i18n } = useTranslation();
  const { signUp } = useAuth();
  const nav = useNavigate();
  const [error, setError] = useState<unknown>(null);
  const [files, setFiles] = useState<File[]>([]);
  const [fileError, setFileError] = useState<string | null>(null);
  const fileInput = useRef<HTMLInputElement>(null);

  const form = useForm<FormIn, unknown, Form>({
    resolver: zodResolver(schema),
    defaultValues: {
      fullName: '', email: '', password: '', bedtime: '', wakeTime: '',
      contacts: [{ name: '', relation: '', phone: '' }], medications: [],
      acceptedDisclaimer: false as unknown as true,
    },
  });
  const { register, control, formState: { errors, isSubmitting } } = form;
  const contacts = useFieldArray({ control, name: 'contacts' });
  const meds = useFieldArray({ control, name: 'medications' });

  const addFiles = (list: FileList | null) => {
    setFileError(null);
    const picked = Array.from(list ?? []);
    if (picked.some((f) => f.size > MAX_UPLOAD)) setFileError(t('onboarding.uploadTooBig'));
    setFiles((cur) => [...cur, ...picked.filter((f) => f.size <= MAX_UPLOAD)].slice(0, 10));
  };

  const onSubmit = form.handleSubmit(async (v) => {
    setError(null);
    try {
      const me = await signUp({
        email: v.email.trim(),
        password: v.password,
        fullName: v.fullName.trim(),
        age: v.age,
        occupation: v.occupation,
        bedtime: v.bedtime || undefined,
        wakeTime: v.wakeTime || undefined,
        emergencyContacts: v.contacts.map((c) => ({ name: c.name.trim(), relation: c.relation.trim(), phone: c.phone.trim() })),
        medications: v.medications.map((m) => m.name.trim()).filter(Boolean),
        acceptedDisclaimer: true,
        language: i18n.language === 'bn' ? 'bn' : 'en',
        timezone: Intl.DateTimeFormat().resolvedOptions().timeZone || 'Asia/Dhaka',
      });
      // Prescriptions go up with the new session; any that fail can be added again from Medicines.
      for (const f of files) await uploadPrescription(f).catch(() => undefined);
      nav(me.onboarded ? '/app' : '/onboarding', { replace: true });
    } catch (e) {
      setError(e);
    }
  });

  const optional = <span className="font-normal text-ink-500">({t('common.optional')})</span>;

  return (
    <div className="mx-auto flex min-h-screen max-w-xl flex-col justify-center gap-6 p-4 py-8">
      <header className="text-center">
        <div aria-hidden className="mx-auto mb-3 grid h-14 w-14 place-items-center rounded-full bg-sage-600 text-2xl text-white">◍</div>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('app.name')}</h1>
        <p className="mt-1 text-ink-500">{t('app.tagline')}</p>
      </header>
      <Card>
        <form onSubmit={onSubmit} className="space-y-5" noValidate>
          <h2 className="text-xl font-semibold">{t('auth.signUp')}</h2>

          <Field label={t('signup.fullName')} htmlFor="fullName" error={errors.fullName?.message}>
            <Input id="fullName" autoComplete="name" placeholder={t('onboarding.fullNamePlaceholder')} {...register('fullName')} />
          </Field>
          <Field label={t('signup.age')} htmlFor="age" error={errors.age?.message}>
            <Input id="age" type="number" inputMode="numeric" min={13} max={120} className="max-w-32" {...register('age')} />
          </Field>
          <Field label={t('auth.email')} htmlFor="email" error={errors.email?.message}>
            <Input id="email" type="email" autoComplete="email" {...register('email')} />
          </Field>
          <Field label={t('auth.password')} htmlFor="password" hint={t('auth.passwordHint')} error={errors.password?.message}>
            <Input id="password" type="password" autoComplete="new-password" {...register('password')} />
          </Field>

          <Section title={t('signup.contacts')} hint={t('signup.contactsHint')} error={errors.contacts?.root?.message ?? errors.contacts?.message}>
            {contacts.fields.map((f, i) => {
              const e = errors.contacts?.[i];
              return (
                <fieldset key={f.id} className="space-y-3 rounded-2xl bg-sand-50 p-4 dark:bg-ink-950">
                  <legend className="sr-only">{t('signup.contactN', { n: i + 1 })}</legend>
                  <div className="grid gap-3 sm:grid-cols-2">
                    <Field label={t('onboarding.contactName')} htmlFor={`c${i}name`} error={e?.name?.message}>
                      <Input id={`c${i}name`} autoComplete="off" {...register(`contacts.${i}.name`)} />
                    </Field>
                    <Field label={t('signup.relationship')} htmlFor={`c${i}rel`} error={e?.relation?.message}>
                      <Input id={`c${i}rel`} placeholder={t('signup.relationshipPlaceholder')} {...register(`contacts.${i}.relation`)} />
                    </Field>
                  </div>
                  <div className="flex items-end gap-2">
                    <div className="flex-1">
                      <Field label={t('onboarding.contactPhone')} htmlFor={`c${i}phone`} error={e?.phone?.message}>
                        <Input id={`c${i}phone`} type="tel" autoComplete="off" placeholder="+8801…" {...register(`contacts.${i}.phone`)} />
                      </Field>
                    </div>
                    {contacts.fields.length > 1 && <RemoveButton label={t('signup.removeContact', { n: i + 1 })} onClick={() => contacts.remove(i)} />}
                  </div>
                </fieldset>
              );
            })}
            {contacts.fields.length < 5 && (
              <Button type="button" variant="secondary" onClick={() => contacts.append({ name: '', relation: '', phone: '' })}>+ {t('signup.addContact')}</Button>
            )}
          </Section>

          <Controller control={control} name="occupation" render={({ field }) => (
            <fieldset>
              <legend className="mb-2 text-sm font-medium">{t('signup.profession')} {optional}</legend>
              <div role="radiogroup" className="grid grid-cols-3 gap-2">
                {(['student', 'work', 'other'] as const).map((o) => (
                  <Choice key={o} name="occupation" selected={field.value === o} onClick={() => field.onChange(field.value === o ? undefined : o)}>{t(`onboarding.occupations.${o}`)}</Choice>
                ))}
              </div>
            </fieldset>
          )} />

          <fieldset>
            <legend className="mb-2 text-sm font-medium">{t('signup.sleep')} {optional}</legend>
            <div className="grid grid-cols-2 gap-3">
              <Field label={t('signup.bedtime')} htmlFor="bedtime">
                <Input id="bedtime" type="time" {...register('bedtime')} />
              </Field>
              <Field label={t('signup.wakeTime')} htmlFor="wakeTime" error={errors.wakeTime?.message}>
                <Input id="wakeTime" type="time" {...register('wakeTime')} />
              </Field>
            </div>
          </fieldset>

          <Section title={<>{t('signup.medications')} {optional}</>}>
            {meds.fields.map((f, i) => (
              <div key={f.id} className="flex gap-2">
                <Input aria-label={t('signup.medicationN', { n: i + 1 })} placeholder={t('onboarding.medicinePlaceholder')} {...register(`medications.${i}.name`)} />
                <RemoveButton label={t('signup.removeMedication', { n: i + 1 })} onClick={() => meds.remove(i)} />
              </div>
            ))}
            {meds.fields.length < 30 && <Button type="button" variant="secondary" onClick={() => meds.append({ name: '' })}>+ {t('signup.addMedication')}</Button>}
          </Section>

          <Section title={<>{t('signup.prescriptions')} {optional}</>} hint={t('signup.prescriptionsHint')} error={fileError ?? undefined}>
            {files.map((f, i) => (
              <div key={`${f.name}-${i}`} className="flex items-center gap-3 rounded-xl bg-sage-50 px-3 py-2 dark:bg-sage-900">
                <span aria-hidden>📄</span>
                <span className="flex-1 truncate text-sm font-medium">{f.name}</span>
                <RemoveButton label={`${t('onboarding.removeFile')}: ${f.name}`} onClick={() => setFiles((x) => x.filter((_, j) => j !== i))} />
              </div>
            ))}
            <input ref={fileInput} type="file" hidden multiple accept="image/*,application/pdf" onChange={(e) => { addFiles(e.target.files); e.target.value = ''; }} />
            <Button type="button" variant="secondary" onClick={() => fileInput.current?.click()}>⇪ {t('signup.addPrescription')}</Button>
          </Section>

          <Disclaimer />
          <label className="flex min-h-12 cursor-pointer items-start gap-3 rounded-2xl p-2">
            <input type="checkbox" className="mt-1 h-5 w-5 accent-sage-600" {...register('acceptedDisclaimer')} />
            <span className="font-medium">{t('onboarding.acceptDisclaimer')}</span>
          </label>
          {errors.acceptedDisclaimer && <p role="alert" className="text-sm text-rose-600">{errors.acceptedDisclaimer.message}</p>}

          <ErrorText error={error} />
          <Button type="submit" block disabled={isSubmitting}>{isSubmitting ? t('common.saving') : t('signup.create')}</Button>
          <p className="text-center text-sm text-ink-500">
            {t('auth.haveAccount')}{' '}
            <Link className="font-medium text-sage-700 underline dark:text-sage-200" to="/login">{t('auth.signIn')}</Link>
          </p>
        </form>
      </Card>
    </div>
  );
}

function Section({ title, hint, error, children }: { title: ReactNode; hint?: ReactNode; error?: string; children: ReactNode }) {
  return (
    <section className="space-y-2">
      <h3 className="text-sm font-medium">{title}</h3>
      {hint && <p className="text-sm text-ink-500">{hint}</p>}
      {children}
      {error && <p role="alert" className="text-sm text-rose-600">{error}</p>}
    </section>
  );
}

function RemoveButton({ label, onClick }: { label: string; onClick(): void }) {
  return (
    <button type="button" onClick={onClick} aria-label={label}
      className="grid h-12 w-12 shrink-0 place-items-center rounded-xl text-ink-500 hover:bg-sand-100 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:hover:bg-ink-900">✕</button>
  );
}
