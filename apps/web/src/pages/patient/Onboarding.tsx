import { useRef, useState, type ReactNode } from 'react';
import { useNavigate } from 'react-router-dom';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { useForm, useFieldArray, Controller } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Button, Card, Choice, Disclaimer, ErrorText, Field, Input, Spinner, cx } from '../../components/ui';
import { uploadPrescription } from './Medicine';

const GOALS = ['stress', 'low_mood', 'sleep', 'worry'] as const;
const MAX_UPLOAD = 5 * 1024 * 1024;

const schema = z.object({
  displayName: z.string().trim().min(1, 'Add your name').max(60),
  age: z.coerce.number({ invalid_type_error: 'Enter your age' }).int().min(13, 'You must be at least 13').max(120),
  occupation: z.enum(['student', 'work', 'other']),
  usualSleepHours: z.coerce.number().min(0).max(14),
  supportPersonNote: z.string().max(500).optional(),
  priorDiagnosis: z.enum(['yes', 'no', 'prefer_not']),
  allergiesText: z.string().max(400).optional(),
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

const STEP_KEYS = ['about', 'medicinesStep', 'baseline', 'personal', 'consent'] as const;
const STEP_FIELDS: (keyof Form)[][] = [
  ['displayName', 'age', 'occupation', 'usualSleepHours', 'supportPersonNote', 'priorDiagnosis'],
  ['currentMedicines', 'allergiesText'],
  [],
  ['helpGoals', 'preferredGames', 'reminderTime', 'contactName', 'contactPhone', 'contactRelation'],
  ['storeVoiceAudio', 'shareWithCounselor', 'analyticsOptIn', 'acceptedDisclaimer'],
];
const BASELINE = 2;
const LAST = STEP_KEYS.length - 1;

export function Onboarding() {
  const { t, i18n } = useTranslation();
  const nav = useNavigate();
  const qc = useQueryClient();
  const { me } = useAuth();
  const [step, setStep] = useState(0);
  const [answers, setAnswers] = useState<Record<string, number>>({});
  const [qIndex, setQIndex] = useState(0);
  const [submitError, setSubmitError] = useState<unknown>(null);
  const [medDraft, setMedDraft] = useState('');
  const [rxFile, setRxFile] = useState<File | null>(null);
  const [fileError, setFileError] = useState<string | null>(null);
  const fileInput = useRef<HTMLInputElement>(null);

  const baseline = useQuery({ queryKey: ['qs', 'baseline'], queryFn: () => call(api.GET('/question-sets/{type}/active', { params: { path: { type: 'baseline' } } })) });
  const games = useQuery({ queryKey: ['games'], queryFn: () => call(api.GET('/games')) });

  const form = useForm<Form>({
    resolver: zodResolver(schema),
    defaultValues: {
      displayName: me?.profile?.displayName ?? '',
      occupation: 'student', usualSleepHours: 7, priorDiagnosis: 'prefer_not', allergiesText: '', currentMedicines: [],
      helpGoals: [], preferredGames: [], reminderTime: '21:00', storeVoiceAudio: false, shareWithCounselor: false,
      analyticsOptIn: false, acceptedDisclaimer: false as unknown as true,
    },
  });
  const { register, control, watch, setValue, formState: { errors, isSubmitting } } = form;
  const meds = useFieldArray({ control, name: 'currentMedicines' });

  if (baseline.isPending) return <Spinner />;
  if (baseline.error) return <ErrorText error={baseline.error} />;
  const questions = baseline.data.questions;
  const q = questions[Math.min(qIndex, questions.length - 1)];
  const bn = i18n.language === 'bn';
  const allAnswered = questions.every((x) => answers[x.id] !== undefined);
  // "PHQ-9 · Question 4 of 9", then "GAD-7 · Question 1 of 7".
  const phqCount = questions.filter((x) => x.key.startsWith('phq9_')).length;
  const inGad = q?.key.startsWith('gad7_');
  const scale = inGad ? { name: 'GAD-7', n: qIndex - phqCount + 1, total: questions.length - phqCount } : { name: 'PHQ-9', n: qIndex + 1, total: phqCount };
  const pct = Math.round((scale.n / scale.total) * 100);

  const next = async () => {
    if (step === BASELINE) {
      // Within the screening step, Next moves question by question first.
      if (answers[q.id] !== undefined && qIndex < questions.length - 1) return setQIndex((i) => i + 1);
      if (!allAnswered) return;
    } else if (!(await form.trigger(STEP_FIELDS[step]))) return;
    setStep((s) => s + 1);
    window.scrollTo({ top: 0 });
  };
  const back = () => (step === BASELINE && qIndex > 0 ? setQIndex((i) => i - 1) : setStep((s) => s - 1));

  const addMed = () => {
    const name = medDraft.trim();
    if (!name) return;
    if (!meds.fields.some((m) => m.name.toLowerCase() === name.toLowerCase())) meds.append({ name });
    setMedDraft('');
  };

  const pickFile = (f?: File) => {
    setFileError(null);
    if (!f) return;
    if (f.size > MAX_UPLOAD) return setFileError(t('onboarding.uploadTooBig'));
    setRxFile(f);
  };

  const submit = form.handleSubmit(async (v) => {
    setSubmitError(null);
    try {
      const res = await call(
        api.POST('/me/onboarding', {
          body: {
            source: 'web',
            about: {
              displayName: v.displayName.trim(),
              age: v.age, occupation: v.occupation, usualSleepHours: v.usualSleepHours,
              supportPersonNote: v.supportPersonNote || null, priorDiagnosis: v.priorDiagnosis,
              allergies: (v.allergiesText ?? '').split(/[,،\n]/).map((a) => a.trim()).filter((a) => a && !/^none$/i.test(a)),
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
      // The prescription goes up once the account is set up; it can be re-uploaded from Medicines if this fails.
      if (rxFile) await uploadPrescription(rxFile).catch(() => undefined);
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
  const age = watch('age');
  const sleep = watch('usualSleepHours');
  const stepper = (d: number) => setValue('age', Math.min(120, Math.max(13, (Number(age) || 20) + d)), { shouldValidate: !!errors.age });

  const titles: Record<number, [string, string?]> = {
    0: [t('onboarding.aboutTitle'), t('onboarding.aboutSubtitle')],
    1: [t('onboarding.medsTitle'), t('onboarding.medsSubtitle')],
    3: [t('onboarding.personalTitle')],
    4: [t('onboarding.consentTitle'), t('onboarding.consentIntro')],
  };

  return (
    <div className="mx-auto max-w-2xl space-y-6 p-4 py-8">
      <header>
        <ol className="grid grid-cols-5 gap-1.5" aria-label="Progress">
          {STEP_KEYS.map((k, i) => (
            <li key={k} aria-current={i === step ? 'step' : undefined}>
              <div className={`h-1.5 rounded-full ${i <= step ? 'bg-sage-600' : 'bg-sand-200 dark:bg-ink-700'}`} />
              <span className="sr-only">{t(`onboarding.steps.${k}`)}</span>
            </li>
          ))}
        </ol>
        {step === BASELINE ? (
          <div className="mt-5">
            <div className="flex items-center justify-between text-sm">
              <span className="font-semibold text-sage-700 dark:text-sage-200" aria-live="polite">{t('onboarding.baselineHeader', { scale: scale.name, n: scale.n, total: scale.total })}</span>
              <span className="text-ink-500">{pct}%</span>
            </div>
            <div className="mt-2 h-1.5 rounded-full bg-sand-200 dark:bg-ink-700"><div className="h-full rounded-full bg-sage-600 transition-all" style={{ width: `${pct}%` }} /></div>
            <span className="sr-only">{t('onboarding.baselineProgress', { n: qIndex + 1, total: questions.length })}</span>
          </div>
        ) : (
          <div className="mt-5">
            <p className="text-sm font-semibold uppercase tracking-wide text-sage-600 dark:text-sage-300">
              {t('onboarding.stepOf', { n: step + 1, total: STEP_KEYS.length, name: t(`onboarding.steps.${STEP_KEYS[step]}`) })}
            </p>
            <h1 className="mt-1 text-3xl font-semibold text-sage-800 dark:text-sage-100">{titles[step][0]}</h1>
            {titles[step][1] && <p className="mt-1 text-ink-500 dark:text-sand-200">{titles[step][1]}</p>}
          </div>
        )}
      </header>

      <form onSubmit={(e) => { e.preventDefault(); if (step === LAST) void submit(); else void next(); }} noValidate>
        <Card className="space-y-5">
          {step === 0 && (
            <>
              <Field label={t('onboarding.fullName')} htmlFor="name" error={errors.displayName?.message}>
                <Input id="name" autoComplete="name" placeholder={t('onboarding.fullNamePlaceholder')} {...register('displayName')} />
              </Field>
              <Field label={t('onboarding.age')} htmlFor="age" error={errors.age?.message}>
                <div className="flex min-h-14 items-center justify-between rounded-xl border border-sand-300 bg-white px-2 dark:border-ink-700 dark:bg-ink-900">
                  <StepperButton label={t('onboarding.decreaseAge')} onClick={() => stepper(-1)}>−</StepperButton>
                  <input id="age" type="number" inputMode="numeric" min={13} max={120} className="w-20 bg-transparent text-center text-2xl font-semibold focus:outline-none" {...register('age')} />
                  <StepperButton label={t('onboarding.increaseAge')} onClick={() => stepper(1)}>+</StepperButton>
                </div>
              </Field>
              <Controller control={control} name="occupation" render={({ field }) => (
                <fieldset><legend className="mb-2 text-sm font-medium">{t('onboarding.occupation')}</legend>
                  <div role="radiogroup" className="grid grid-cols-3 gap-2">
                    {(['student', 'work', 'other'] as const).map((o) => (
                      <Choice key={o} name="occupation" selected={field.value === o} onClick={() => field.onChange(o)}>{t(`onboarding.occupations.${o}`)}</Choice>
                    ))}
                  </div>
                </fieldset>
              )} />
              <Field label={t('onboarding.sleep')} htmlFor="sleep" error={errors.usualSleepHours?.message}>
                <div className="flex items-center gap-3">
                  <input id="sleep" type="range" min={0} max={12} step={0.5} className="h-2 flex-1 accent-sage-600" aria-valuetext={t('checkin.hours', { n: sleep })} {...register('usualSleepHours', { valueAsNumber: true })} />
                  <span className="min-w-14 rounded-xl bg-sage-50 px-2 py-1 text-center font-semibold text-sage-800 dark:bg-sage-900 dark:text-sage-50">{t('checkin.hours', { n: sleep })}</span>
                </div>
              </Field>
              <Field label={t('onboarding.supportPerson')} htmlFor="support">
                <Input id="support" placeholder={t('onboarding.supportPlaceholder')} {...register('supportPersonNote')} />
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
            </>
          )}

          {step === 1 && (
            <>
              <div className="space-y-2">
                <label htmlFor="med" className="block text-sm font-medium">{t('onboarding.medicines')} <span className="font-normal text-ink-500">({t('common.optional')})</span></label>
                <div className="flex gap-2">
                  <Input id="med" value={medDraft} maxLength={120} placeholder={t('onboarding.medicinePlaceholder')} onChange={(e) => setMedDraft(e.target.value)}
                    onKeyDown={(e) => { if (e.key === 'Enter') { e.preventDefault(); addMed(); } }} />
                  <button type="button" onClick={addMed} aria-label={t('onboarding.addMedicine')} className="grid h-12 w-12 shrink-0 place-items-center rounded-xl bg-sage-600 text-2xl font-semibold text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300">+</button>
                </div>
                {meds.fields.length > 0 && (
                  <ul className="flex flex-wrap gap-2">
                    {meds.fields.map((m, i) => (
                      <li key={m.id} className="flex items-center gap-1 rounded-full bg-sage-50 py-1 pl-3 pr-1 font-medium text-sage-800 dark:bg-sage-900 dark:text-sage-50">
                        {m.name}
                        <button type="button" onClick={() => meds.remove(i)} aria-label={`${t('onboarding.removeMedicine')}: ${m.name}`} className="grid h-8 w-8 place-items-center rounded-full hover:bg-sage-100 dark:hover:bg-sage-800">×</button>
                      </li>
                    ))}
                  </ul>
                )}
              </div>

              <section className="space-y-3 rounded-2xl bg-sand-50 p-4 dark:bg-ink-950" aria-labelledby="rx-up">
                <h2 id="rx-up" className="text-sm font-semibold">{t('onboarding.uploadTitle')}</h2>
                <p className="text-sm text-ink-500 dark:text-sand-200">{t('onboarding.uploadBody')}</p>
                <input ref={fileInput} type="file" hidden accept="image/*,application/pdf" onChange={(e) => { pickFile(e.target.files?.[0]); e.target.value = ''; }} />
                <button type="button" onClick={() => fileInput.current?.click()} className="flex min-h-20 w-full items-center justify-center gap-2 rounded-2xl border-2 border-dashed border-sage-200 bg-white font-medium text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:border-ink-700 dark:bg-ink-900 dark:text-sage-200">
                  <svg aria-hidden width="20" height="20" viewBox="0 0 24 24" fill="none"><path d="M12 16V4m0 0L7 9m5-5l5 5M5 20h14" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" /></svg>
                  {t('onboarding.uploadButton')}
                </button>
                {rxFile && (
                  <div className="flex items-center gap-3 rounded-xl bg-sage-50 px-3 py-2 dark:bg-sage-900">
                    <span aria-hidden>📄</span>
                    <span className="flex-1 truncate text-sm font-medium">{rxFile.name}</span>
                    <button type="button" onClick={() => setRxFile(null)} aria-label={t('onboarding.removeFile')} className="grid h-8 w-8 place-items-center rounded-full hover:bg-sage-100 dark:hover:bg-sage-800">×</button>
                  </div>
                )}
                {fileError && <p role="alert" className="text-sm text-rose-600">{fileError}</p>}
              </section>

              <Field label={<>{t('onboarding.allergies')} <span className="font-normal text-ink-500">({t('common.optional')})</span></>} htmlFor="allergies" hint={t('onboarding.allergyHint')}>
                <Input id="allergies" placeholder={t('onboarding.allergyPlaceholder')} {...register('allergiesText')} />
              </Field>
            </>
          )}

          {step === BASELINE && q && (
            <div className="space-y-5">
              <fieldset>
                <p className="mb-1 text-sm text-ink-500 dark:text-sand-200">{t('onboarding.baselinePrompt')}</p>
                <legend className="sr-only">{(bn && q.textBn) || q.text}</legend>
                <p aria-hidden className="mb-5 text-2xl font-semibold leading-snug">{(bn && q.textBn) || q.text}</p>
                <div role="radiogroup" className="grid gap-3">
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

          {step === 3 && (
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

          {step === LAST && (
            <>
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

          <div className={cx('flex gap-3 border-t border-sand-200 pt-5 dark:border-ink-700', step === 0 && 'block')}>
            {step > 0 && <Button type="button" variant="secondary" className="flex-1" onClick={back}>{t('common.back')}</Button>}
            {step < LAST ? (
              <Button type="submit" block={step === 0} className={step > 0 ? 'flex-[2]' : undefined} disabled={step === BASELINE && answers[q?.id ?? ''] === undefined}>
                {step === BASELINE ? t('common.next') : t('common.continue')}
              </Button>
            ) : (
              <Button type="submit" className="flex-[2]" disabled={isSubmitting}>{isSubmitting ? t('common.saving') : t('onboarding.finish')}</Button>
            )}
          </div>
        </Card>
      </form>
    </div>
  );
}

function StepperButton({ label, onClick, children }: { label: string; onClick(): void; children: ReactNode }) {
  return (
    <button type="button" aria-label={label} onClick={onClick}
      className="grid h-10 w-10 place-items-center rounded-full border border-sand-300 text-xl font-semibold text-sage-700 hover:bg-sage-50 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 dark:border-ink-700 dark:text-sage-200 dark:hover:bg-ink-950">
      {children}
    </button>
  );
}

function toggle<T>(xs: T[], x: T) {
  return xs.includes(x) ? xs.filter((y) => y !== x) : [...xs, x];
}
