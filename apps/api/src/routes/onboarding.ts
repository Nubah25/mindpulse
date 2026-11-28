import { Router } from 'express';
import { z } from 'zod';
import type { QuestionSetType } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { baselineEscalation, gad7Band, phq9Band, scoreGad7, scorePhq9 } from '../scoring';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { loadProfile } from './me';
import { stripNulls } from '../lib/body';

export const onboardingRouter = Router();

/** Active questions for a set type — used by onboarding, check-ins and assessments on both clients. */
export async function activeQuestionSet(type: QuestionSetType) {
  const set = await prisma.questionSet.findFirst({
    where: { type, isActive: true },
    orderBy: { version: 'desc' },
    include: { questions: { orderBy: { order: 'asc' } } },
  });
  if (!set) throw new HttpError(404, `No active ${type} question set`, 'not_found');
  return set;
}

const SET_TYPES = ['daily', 'weekly', 'baseline', 'monthly_phq9', 'monthly_gad7', 'monthly_extra'] as const;

onboardingRouter.get(
  '/question-sets/:type/active',
  requireAuth,
  asyncHandler(async (req, res) => {
    const type = z.enum(SET_TYPES).parse(req.params.type);
    const set = await activeQuestionSet(type);
    res.json({
      id: set.id,
      type: set.type,
      version: set.version,
      questions: set.questions.map((q) => ({
        id: q.id,
        key: q.key,
        order: q.order,
        text: q.text,
        textBn: q.textBn,
        answerType: q.answerType,
        options: q.options,
        isSafetyItem: q.isSafetyItem,
      })),
    });
  }),
);

const phone = z.string().trim().regex(/^\+?[0-9 ()-]{6,20}$/, 'Enter a valid phone number');

export const onboardingSchema = z.object({
  source: z.enum(['mobile', 'web']),
  about: z.object({
    displayName: z.string().trim().min(1).max(60).optional(),
    age: z.number().int().min(13).max(120),
    occupation: z.enum(['student', 'work', 'other']),
    usualSleepHours: z.number().min(0).max(14),
    supportPersonNote: z.string().trim().max(500).optional().nullable(),
    priorDiagnosis: z.enum(['yes', 'no', 'prefer_not']),
    allergies: z.array(z.string().trim().min(1).max(80)).max(30).default([]),
    currentMedicines: z
      .array(z.object({ name: z.string().trim().min(1).max(120), notes: z.string().trim().max(300).optional() }))
      .max(30)
      .default([]),
  }),
  baseline: z.object({
    setId: z.string().uuid(),
    answers: z.array(z.object({ questionId: z.string().uuid(), value: z.number().int().min(0).max(3) })).length(16),
  }),
  personalize: z.object({
    helpGoals: z.array(z.enum(['stress', 'low_mood', 'sleep', 'worry'])).max(4),
    preferredGames: z.array(z.string().max(40)).max(10),
    reminderTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
    timezone: z.string().max(64).default('Asia/Dhaka'),
    country: z.string().length(2).default('BD'),
    language: z.enum(['en', 'bn']).default('en'),
    emergencyContact: z.object({
      name: z.string().trim().min(1).max(80),
      phone,
      relation: z.string().trim().max(40).optional(),
    }),
  }),
  consent: z.object({
    acceptedDisclaimer: z.literal(true, { errorMap: () => ({ message: 'Please read and accept the disclaimer' }) }),
    storeVoiceAudio: z.boolean().default(false),
    shareWithCounselor: z.boolean().default(false),
    analyticsOptIn: z.boolean().default(false),
  }),
});

onboardingRouter.post(
  '/me/onboarding',
  requireAuth,
  asyncHandler(async (req, res) => {
    const body = onboardingSchema.parse(stripNulls(req.body));
    const userId = req.user!.id;
    if (req.user!.role !== 'patient') throw new HttpError(403, 'Only patients complete onboarding', 'forbidden');

    const set = await activeQuestionSet('baseline');
    if (set.id !== body.baseline.setId) {
      throw new HttpError(409, 'The questions changed — please reload and try again', 'stale_question_set');
    }
    const byId = new Map(body.baseline.answers.map((a) => [a.questionId, a.value]));
    const phqQs = set.questions.filter((q) => q.key.startsWith('phq9_'));
    const gadQs = set.questions.filter((q) => q.key.startsWith('gad7_'));
    const missing = set.questions.filter((q) => !byId.has(q.id));
    if (missing.length || phqQs.length !== 9 || gadQs.length !== 7) {
      throw new HttpError(400, 'Please answer every screening question', 'incomplete_baseline');
    }
    const phq = scorePhq9(phqQs.map((q) => byId.get(q.id)!));
    const gad = scoreGad7(gadQs.map((q) => byId.get(q.id)!));
    const escalation = baselineEscalation(phq.total, phq.item9);

    let supportEvent: SupportEventDto | null = null;
    const assessment = await prisma.$transaction(async (tx) => {
      const profile = await tx.patientProfile.findUnique({ where: { userId } });
      if (profile?.onboardedAt) throw new HttpError(409, 'Onboarding is already complete', 'already_onboarded');

      const { about, personalize, consent } = body;
      const profileData = {
        age: about.age,
        occupation: about.occupation,
        usualSleepHours: about.usualSleepHours,
        supportPersonNote: about.supportPersonNote ?? null,
        priorDiagnosis: about.priorDiagnosis,
        helpGoals: personalize.helpGoals,
        preferredGames: personalize.preferredGames,
        reminderTime: personalize.reminderTime,
        timezone: personalize.timezone,
        country: personalize.country.toUpperCase(),
        language: personalize.language,
        consentStoreVoice: consent.storeVoiceAudio,
        consentShareCounsel: consent.shareWithCounselor,
        consentAnalytics: consent.analyticsOptIn,
        onboardedAt: new Date(),
      };
      await tx.patientProfile.upsert({
        where: { userId },
        create: { userId, displayName: about.displayName ?? 'Friend', ...profileData },
        update: { ...(about.displayName ? { displayName: about.displayName } : {}), ...profileData },
      });
      await tx.allergy.deleteMany({ where: { userId } });
      await tx.currentMedicine.deleteMany({ where: { userId } });
      if (about.allergies.length) await tx.allergy.createMany({ data: about.allergies.map((name) => ({ userId, name })) });
      if (about.currentMedicines.length) {
        await tx.currentMedicine.createMany({ data: about.currentMedicines.map((m) => ({ userId, name: m.name, notes: m.notes })) });
      }
      await tx.emergencyContact.create({ data: { userId, ...personalize.emergencyContact } });

      const a = await tx.assessment.create({
        data: {
          userId,
          kind: 'baseline',
          phq9Score: phq.total,
          gad7Score: gad.total,
          phq9Item9: phq.item9,
          severityBand: `${phq9Band(phq.total)}/${gad7Band(gad.total)}`,
          source: body.source,
          answers: { create: body.baseline.answers.map((x) => ({ questionId: x.questionId, value: x.value })) },
        },
      });
      if (escalation) supportEvent = await createSupportEvent(tx, userId, escalation, { assessmentId: a.id });
      return a;
    });

    pushSupportBackup(userId, supportEvent);
    // Raw scores are not returned to the patient (spec §7.7): only what the client needs next.
    res.status(201).json({
      me: await loadProfile(userId),
      assessment: { id: assessment.id, kind: assessment.kind, createdAt: assessment.createdAt },
      supportEvent,
    });
  }),
);
