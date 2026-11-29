import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm, useFieldArray, Controller } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { Button, Card, Choice, Disclaimer, ErrorText, Field, Input, Spinner } from '../../components/ui';

const GOALS = ['stress', 'low_mood', 'sleep', 'worry'] as const;

const schema = z.object({
  age: z.coerce.number({ invalid_type_error: 'Enter your age' }).int().min(13, 'You must be at least 13').max(120),
  occupation: z.enum(['student', 'work', 'other']),
  usualSleepHours: z.coerce.number().min(0).max(14),
  supportPersonNote: z.string().max(500).optional(),
  priorDiagnosis: z.enum(['yes', 'no', 'prefer_not']),
  allergies: z.array(z.object({ name: z.string().max(80) })),
  currentMedicines: z.array(z.object({ name: z.string().max(120) })),
  helpGoals: z.array(z.enum(GOALS)),
  preferredGames: z.array(z.string()),
  reminderTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
  contactName: z.string().trim().min(1, 'Add a name'),
  contactPhone: z.string().trim().regex(/^\+?[0-9 ()-]{6,20}$/, 'Enter a valid phone number'),
  contactRelation: z.string().max(40).optional(),
  storeVoiceAudio: z.boolean(),
  shareWithCounselor: z.boolean(),
  analyticsOptIn: z.boolean(),
  acceptedDisclaimer: z.literal(true, { errorMap: () => ({ message: 'Please read and accept this to continue' }) }),
});
type Form = z.infer<typeof schema>;

const STEP_FIELDS: (keyof Form)[][] = [
  ['age', 'occupation', 'usualSleepHours', 'supportPersonNote', 'priorDiagnosis', 'allergies', 'currentMedicines'],
  [],
  ['helpGoals', 'preferredGames', 'reminderTime', 'contactName', 'contactPhone', 'contactRelation'],
  ['storeVoiceAudio', 'shareWithCounselor', 'analyticsOptIn', 'acceptedDisclaimer'],
];
const STEP_KEYS = ['about', 'baseline', 'personal', 'consent'] as const;

export function Onboarding() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const [step, setStep] = useState(0);
  const [answers, setAnswers] = useState<Record<string, number>>({});
  const [qIndex, setQIndex] = useState(0);
  const [submitError, setSubmitError] = useState<unknown>(null);

  const baseline = useQuery({ queryKey: ['qs', 'baseline'], queryFn: () => call(api.GET('/question-sets/{type}/active', { params: { path: { type: 'baseline' } } })) });
  const games = useQuery({ queryKey: ['games'], queryFn: () => call(api.GET('/games')) });

  const form = useForm<Form>({
    resolver: zodResolver(schema),
    defaultValues: {
      occupation: 'student', usualSleepHours: 7, priorDiagnosis: 'prefer_not', allergies: [], currentMedicines: [],
      helpGoals: [], preferredGames: [], reminderTime: '21:00', storeVoiceAudio: false, shareWithCounselor: false,
      analyticsOptIn: false, acceptedDisclaimer: false as unknown as true,
    },
  });
  const { register, control, formState: { errors, isSubmitting } } = form;
  const allergies = useFieldArray({ control, name: 'allergies' });
  const meds = useFieldArray({ control, name: 'currentMedicines' });

  if (baseline.isPending) return <Spinner />;
  if (baseline.error) return <ErrorText error={baseline.error} />;
  const questions = baseline.data.questions;
  const q = questions[Math.min(qIndex, questions.length - 1)];
  const bn = i18n.language === 'bn';
  const allAnswered = questions.every((x) => answers[x.id] !== undefined);

  const next = async () => {
    if (step === 1) {
      // Within the screening step, Next moves question by question first.
      if (answers[q.id] !== undefined && qIndex < questions.length - 1) return setQIndex((i) => i + 1);
      if (!allAnswered) return;
    } else if (!(await form.trigger(STEP_FIELDS[step]))) return;
    setStep((s) => s + 1);
    window.scrollTo({ top: 0 });
  };

  const submit = form.handleSubmit(async (v) => {
    setSubmitError(null);
    try {
      const res = await call(
        api.POST('/me/onboarding', {
          body: {
            source: 'web',
            about: {
              age: v.age, occupation: v.occupation, usualSleepHours: v.usualSleepHours,
              supportPersonNote: v.supportPersonNote || null, priorDiagnosis: v.priorDiagnosis,
              allergies: v.allergies.map((a) => a.name.trim()).filter(Boolean),
              currentMedicines: v.currentMedicines.map((m) => ({ name: m.name.trim() })).filter((m) => m.name),
            },
            baseline: { setId: baseline.data.id, answers: questions.map((x) => ({ questionId: x.id, value: answers[x.id] })) },
            personalize: {
              helpGoals: v.helpGoals, preferredGames: v.preferredGames, reminderTime: v.reminderTime,
              timezone: Intl.DateTimeFormat().resolvedOptions().timeZone || 'Asia/Dhaka',
              language: bn ? 'bn' : 'en',
              emergencyContact: { name: v.contactName, phone: v.contactPhone, relation: v.contactRelation || undefined },
            },
            consent: { acceptedDisclaimer: true, storeVoiceAudio: v.storeVoiceAudio, shareWithCounselor: v.shareWithCounselor, analyticsOptIn: v.analyticsOptIn },
          },
        }),
      );
      // Safety rule §7.1: a severe baseline or PHQ-9 item 9 > 0 opens Emergency Support before home.
      // Update the cached profile and navigate in the same tick: if the profile were refetched first,
      // the onboarding route guard would redirect to /app before we could open Emergency Support.
      const target = res.supportEvent?.level === 'emergency' ? `/app/support?event=${res.supportEvent.id}` : '/app';
      qc.setQueryData(['me'], res.me);
      nav(target, { replace: true });
    } catch (e) {
      setSubmitError(e);
    }
  });

  const options = (q?.options ?? []) as { value: number; label: string; labelBn?: string }[];

  return (
    <div className="mx-auto max-w-2xl space-y-6 p-4 py-8">
      <header>
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('onboarding.title')}</h1>
        <p className="mt-1 text-ink-500">{t('onboarding.subtitle')}</p>
        <ol className="mt-5 grid grid-cols-4 gap-2" aria-label="Progress">
          {STEP_KEYS.map((k, i) => (
            <li key={k} aria-current={i === step ? 'step' : undefined} className="space-y-1.5">
              <div className={`h-1.5 rounded-full ${i <= step ? 'bg-sage-600' : 'bg-sand-200 dark:bg-ink-700'}`} />
              <span className={`block text-xs ${i === step ? 'font-medium text-sage-800 dark:text-sage-100' : 'text-ink-500'}`}>{t(`onboarding.steps.${k}`)}</span>
            </li>
          ))}
        </ol>
      </header>

      <form onSubmit={(e) => { e.preventDefault(); if (step === 3) void submit(); else void next(); }} noValidate>
        <Card className="space-y-5">
          {step === 0 && (
            <>
              <div className="grid gap-4 sm:grid-cols-2">
                <Field label={t('onboarding.age')} htmlFor="age" error={errors.age?.message}>
                  <Input id="age" type="number" inputMode="numeric" min={13} {...register('age')} />
                </Field>
                <Field label={`${t('onboarding.sleep')} (${t('onboarding.hours')})`} htmlFor="sleep" error={errors.usualSleepHours?.message}>
                  <Input id="sleep" type="number" step={0.5} min={0} max={14} {...register('usualSleepHours')} />
                </Field>
              </div>
              <Controller control={control} name="occupation" render={({ field }) => (
                <fieldset><legend className="mb-2 text-sm font-medium">{t('onboarding.occupation')}</legend>
                  <div role="radiogroup" className="flex flex-wrap gap-2">
                    {(['student', 'work', 'other'] as const).map((o) => (
                      <Choice key={o} name="occupation" selected={field.value === o} onClick={() => field.onChange(o)}>{t(`onboarding.occupations.${o}`)}</Choice>
                    ))}
                  </div>
                </fieldset>
              )} />
              <Field label={<>{t('onboarding.supportPerson')} <span className="text-ink-500">({t('common.optional')})</span></>} htmlFor="support">
                <Input id="support" {...register('supportPersonNote')} />
              </Field>
              <Controller control={control} name="priorDiagnosis" render={({ field }) => (
                <fieldset><legend className="mb-2 text-sm font-medium">{t('onboarding.priorDiagnosis')}</legend>
                  <div role="radiogroup" className="flex flex-wrap gap-2">
                    {(['yes', 'no', 'prefer_not'] as const).map((o) => (
                      <Choice key={o} name="diagnosis" selected={field.value === o} onClick={() => field.onChange(o)}>{t(`onboarding.diagnosis.${o}`)}</Choice>
                    ))}
                  </div>
                </fieldset>
              )} />
              <ListField label={t('onboarding.allergies')} placeholder={t('onboarding.allergyPlaceholder')} items={allergies.fields} register={(i) => register(`allergies.${i}.name`)} onAdd={() => allergies.append({ name: '' })} onRemove={allergies.remove} />
              <ListField label={t('onboarding.medicines')} placeholder={t('onboarding.medicinePlaceholder')} items={meds.fields} register={(i) => register(`currentMedicines.${i}.name`)} onAdd={() => meds.append({ name: '' })} onRemove={meds.remove} />
            </>
          )}

          {step === 1 && q && (
            <div className="space-y-5">
              <p className="text-ink-700 dark:text-sand-200">{t('onboarding.baselineIntro')}</p>
              <p className="text-sm text-ink-500" aria-live="polite">{t('onboarding.baselineProgress', { n: qIndex + 1, total: questions.length })}</p>
              <fieldset>
                <legend className="mb-4 text-xl font-medium leading-snug">{(bn && q.textBn) || q.text}</legend>
                <div role="radiogroup" className="grid gap-2">
                  {options.map((o) => (
                    <Choice key={o.value} name={q.key} selected={answers[q.id] === o.value} onClick={() => {
                      setAnswers((a) => ({ ...a, [q.id]: o.value }));
                      // Advance only if still on the question just answered — double taps must not skip or overshoot.
                      const answered = qIndex;
                      if (answered < questions.length - 1) setTimeout(() => setQIndex((i) => (i === answered ? i + 1 : i)), 180);
                    }}>{(bn && o.labelBn) || o.label}</Choice>
                  ))}
                </div>
              </fieldset>
            </div>
          )}

          {step === 2 && (
            <>
              <Controller control={control} name="helpGoals" render={({ field }) => (
                <fieldset><legend className="mb-2 text-sm font-medium">{t('onboarding.goals')}</legend>
                  <div className="flex flex-wrap gap-2">
                    {GOALS.map((g) => (
                      <Choice key={g} selected={field.value.includes(g)} onClick={() => field.onChange(toggle(field.value, g))}>{t(`onboarding.goalOptions.${g}`)}</Choice>
                    ))}
                  </div>
                </fieldset>
              )} />
              <Controller control={control} name="preferredGames" render={({ field }) => (
                <fieldset><legend className="mb-2 text-sm font-medium">{t('onboarding.games')}</legend>
                  <div className="grid gap-2 sm:grid-cols-2">
                    {(games.data ?? []).map((g) => (
                      <Choice key={g.id} selected={field.value.includes(g.id)} onClick={() => field.onChange(toggle(field.value, g.id))}>{(bn && g.titleBn) || g.title}</Choice>
                    ))}
                  </div>
                </fieldset>
              )} />
              <Field label={t('onboarding.reminder')} htmlFor="reminder" error={errors.reminderTime?.message}>
                <Input id="reminder" type="time" className="max-w-40" {...register('reminderTime')} />
              </Field>
              <fieldset className="space-y-3 rounded-2xl bg-sand-50 p-4 dark:bg-ink-950">
                <legend className="px-1 text-sm font-medium">{t('onboarding.contact')}</legend>
                <div className="grid gap-3 sm:grid-cols-3">
                  <Field label={t('onboarding.contactName')} htmlFor="cname" error={errors.contactName?.message}><Input id="cname" {...register('contactName')} /></Field>
                  <Field label={t('onboarding.contactPhone')} htmlFor="cphone" error={errors.contactPhone?.message}><Input id="cphone" type="tel" autoComplete="off" {...register('contactPhone')} /></Field>
                  <Field label={t('onboarding.contactRelation')} htmlFor="crel"><Input id="crel" {...register('contactRelation')} /></Field>
                </div>
              </fieldset>
            </>
          )}

          {step === 3 && (
            <>
              <p className="text-ink-700 dark:text-sand-200">{t('onboarding.consentIntro')}</p>
              {(['storeVoiceAudio', 'shareWithCounselor', 'analyticsOptIn'] as const).map((k) => (
                <label key={k} className="flex min-h-12 cursor-pointer items-start gap-3 rounded-2xl p-2 hover:bg-sand-50 dark:hover:bg-ink-950">
                  <input type="checkbox" className="mt-1 h-5 w-5 accent-sage-600" {...register(k)} />
                  <span>{t(`onboarding.${k === 'storeVoiceAudio' ? 'consentVoice' : k === 'shareWithCounselor' ? 'consentCounselor' : 'consentAnalytics'}`)}</span>
                </label>
              ))}
              <Disclaimer />
              <label className="flex min-h-12 cursor-pointer items-start gap-3 rounded-2xl p-2">
                <input type="checkbox" className="mt-1 h-5 w-5 accent-sage-600" {...register('acceptedDisclaimer')} />
                <span className="font-medium">{t('onboarding.acceptDisclaimer')}</span>
              </label>
              {errors.acceptedDisclaimer && <p role="alert" className="text-sm text-rose-600">{errors.acceptedDisclaimer.message}</p>}
              <ErrorText error={submitError} />
            </>
          )}

          <div className="flex justify-between border-t border-sand-200 pt-5 dark:border-ink-700">
            <Button type="button" variant="secondary" disabled={step === 0} onClick={() => (step === 1 && qIndex > 0 ? setQIndex((i) => i - 1) : setStep((s) => s - 1))}>{t('common.back')}</Button>
            {step < 3 ? (
              <Button type="submit" disabled={step === 1 && answers[q?.id ?? ''] === undefined}>{t('common.next')}</Button>
            ) : (
              <Button type="submit" disabled={isSubmitting}>{isSubmitting ? t('common.saving') : t('onboarding.finish')}</Button>
            )}
          </div>
        </Card>
      </form>
    </div>
  );
}

function toggle<T>(xs: T[], x: T) {
  return xs.includes(x) ? xs.filter((y) => y !== x) : [...xs, x];
}

function ListField({ label, placeholder, items, register, onAdd, onRemove }: {
  label: string; placeholder: string; items: { id: string }[];
  register(i: number): ReturnType<ReturnType<typeof useForm>['register']>; onAdd(): void; onRemove(i: number): void;
}) {
  const { t } = useTranslation();
  return (
    <fieldset className="space-y-2">
      <legend className="text-sm font-medium">{label} <span className="text-ink-500">({t('common.optional')})</span></legend>
      {items.map((f, i) => (
        <div key={f.id} className="flex gap-2">
          <Input aria-label={`${label} ${i + 1}`} placeholder={placeholder} {...register(i)} />
          <Button type="button" variant="ghost" onClick={() => onRemove(i)} aria-label={`${t('common.remove')} ${i + 1}`}>✕</Button>
        </div>
      ))}
      <Button type="button" variant="secondary" onClick={onAdd}>+ {t('common.add')}</Button>
    </fieldset>
  );
}
