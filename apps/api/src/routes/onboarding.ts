import { Router } from 'express';
import { z } from 'zod';
import type { QuestionSetType } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { baselineEscalation, scoreBaseline } from '../scoring';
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

const SET_TYPES = ['daily', 'weekly', 'weekly_progress', 'baseline', 'monthly_phq9', 'monthly_gad7', 'monthly_extra'] as const;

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

/** Step 2 of sign-up: the 5-question screening (PHQ-4 + PHQ-9 item 9). The profile itself was
 *  created with the account (POST /auth/register). */
export const onboardingSchema = z.object({
  source: z.enum(['mobile', 'web']),
  baseline: z.object({
    setId: z.string().uuid(),
    answers: z.array(z.object({ questionId: z.string().uuid(), value: z.number().int().min(0).max(3) })).min(1).max(20),
  }),
});

const BASELINE_KEYS = ['phq9_1', 'phq9_2', 'gad7_1', 'gad7_2', 'phq9_9'] as const;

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
    const byKey = new Map(set.questions.map((q) => [q.key, byId.get(q.id)]));
    if (set.questions.some((q) => !byId.has(q.id)) || BASELINE_KEYS.some((k) => byKey.get(k) === undefined)) {
      throw new HttpError(400, 'Please answer every screening question', 'incomplete_baseline');
    }
    const scored = scoreBaseline({
      phq1: byKey.get('phq9_1')!, phq2: byKey.get('phq9_2')!, gad1: byKey.get('gad7_1')!, gad2: byKey.get('gad7_2')!, item9: byKey.get('phq9_9')!,
    });
    const escalation = baselineEscalation(scored.total, scored.item9);

    let supportEvent: SupportEventDto | null = null;
    const assessment = await prisma.$transaction(async (tx) => {
      const profile = await tx.patientProfile.findUnique({ where: { userId } });
      if (!profile) throw new HttpError(409, 'Please create your account first', 'no_profile');
      if (profile.onboardedAt) throw new HttpError(409, 'Onboarding is already complete', 'already_onboarded');
      await tx.patientProfile.update({ where: { userId }, data: { onboardedAt: new Date() } });

      // phq9Score / gad7Score hold the PHQ-2 / GAD-2 parts for a baseline (see severityBand "phq4_*").
      const a = await tx.assessment.create({
        data: {
          userId,
          kind: 'baseline',
          phq9Score: scored.phq2,
          gad7Score: scored.gad2,
          phq9Item9: scored.item9,
          severityBand: `phq4_${scored.band}`,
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
