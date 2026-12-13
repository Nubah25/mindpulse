/**
 * Monthly assessments (spec §7.7): the full PHQ-9 + GAD-7 every 30 days.
 * - Due 30 days after the last assessment (the sign-up screening counts as the first).
 * - Verdict compares with the previous *monthly* PHQ-9/GAD-7 — the sign-up screening is the shorter
 *   PHQ-4, so the first monthly one sets the starting point and has no verdict yet.
 * - Item 9 > 0 opens Emergency Support; "worsening" offers extra support. Patients get the soft
 *   verdict only, never raw scores.
 */
import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { gad7Band, monthlyEscalation, monthlyVerdict, phq9Band, scoreGad7, scorePhq9 } from '../scoring';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { activeQuestionSet } from './onboarding';

export const assessmentsRouter = Router();
assessmentsRouter.use('/assessments', requireAuth, requireRole('patient'));

export const MONTHLY_INTERVAL_DAYS = 30;
const DAY = 86_400_000;

const questionDto = (q: { id: string; key: string; order: number; text: string; textBn: string | null; answerType: string; options: unknown; isSafetyItem: boolean }) => ({
  id: q.id, key: q.key, order: q.order, text: q.text, textBn: q.textBn, answerType: q.answerType, options: q.options, isSafetyItem: q.isSafetyItem,
});
const setDto = (s: Awaited<ReturnType<typeof activeQuestionSet>>) => ({ id: s.id, type: s.type, version: s.version, questions: s.questions.map(questionDto) });

/**
 * Monthly due date: 30 days after the last assessment. A worrying Weekly Progress result can bring it forward
 * (phq9DueEarlyAt); that only counts until the next assessment is done.
 */
export function monthlyDueAt(lastAt: Date | null, earlyAt: Date | null | undefined, now = new Date()): Date {
  const regular = lastAt ? new Date(lastAt.getTime() + MONTHLY_INTERVAL_DAYS * DAY) : now;
  return earlyAt && (!lastAt || earlyAt > lastAt) && earlyAt < regular ? earlyAt : regular;
}

export async function dueInfo(userId: string) {
  const [last, profile] = await Promise.all([
    prisma.assessment.findFirst({ where: { userId }, orderBy: { createdAt: 'desc' }, select: { createdAt: true } }),
    prisma.patientProfile.findUnique({ where: { userId }, select: { phq9DueEarlyAt: true } }),
  ]);
  const nextDueAt = monthlyDueAt(last?.createdAt ?? null, profile?.phq9DueEarlyAt);
  return { due: nextDueAt.getTime() <= Date.now(), nextDueAt, lastAt: last?.createdAt ?? null };
}

assessmentsRouter.get(
  '/assessments/due',
  asyncHandler(async (req, res) => {
    const [info, phq9, gad7] = await Promise.all([dueInfo(req.user!.id), activeQuestionSet('monthly_phq9'), activeQuestionSet('monthly_gad7')]);
    res.json({ ...info, phq9: setDto(phq9), gad7: setDto(gad7) });
  }),
);

assessmentsRouter.get(
  '/assessments',
  asyncHandler(async (req, res) => {
    const rows = await prisma.assessment.findMany({
      where: { userId: req.user!.id },
      orderBy: { createdAt: 'desc' },
      take: 24,
      select: { id: true, kind: true, createdAt: true, verdict: true },
    });
    res.json(rows);
  }),
);

const answer = z.object({ questionId: z.string().uuid(), value: z.number().int().min(0).max(3) });
const submitSchema = z.object({
  source: z.enum(['mobile', 'web']).default('web'),
  phq9: z.object({ setId: z.string().uuid(), answers: z.array(answer).length(9) }),
  gad7: z.object({ setId: z.string().uuid(), answers: z.array(answer).length(7) }),
});

assessmentsRouter.post(
  '/assessments',
  asyncHandler(async (req, res) => {
    const body = submitSchema.parse(req.body);
    const userId = req.user!.id;
    const [phqSet, gadSet] = await Promise.all([activeQuestionSet('monthly_phq9'), activeQuestionSet('monthly_gad7')]);
    if (phqSet.id !== body.phq9.setId || gadSet.id !== body.gad7.setId) {
      throw new HttpError(409, 'The questions changed — please reload and try again', 'stale_question_set');
    }
    const inOrder = (set: typeof phqSet, answers: z.infer<typeof answer>[]) => {
      const byId = new Map(answers.map((a) => [a.questionId, a.value]));
      if (set.questions.some((q) => !byId.has(q.id))) throw new HttpError(400, 'Please answer every question', 'incomplete_assessment');
      return set.questions.map((q) => byId.get(q.id)!);
    };
    const phq = scorePhq9(inOrder(phqSet, body.phq9.answers));
    const gad = scoreGad7(inOrder(gadSet, body.gad7.answers));

    const info = await dueInfo(userId);
    // A few days' grace so someone who opens it slightly early isn't turned away; never twice a week.
    if (info.lastAt && Date.now() - info.lastAt.getTime() < (MONTHLY_INTERVAL_DAYS - 3) * DAY) {
      throw new HttpError(409, 'Your monthly check-in isn’t due yet', 'not_due');
    }
    const prev = await prisma.assessment.findFirst({ where: { userId, kind: 'monthly' }, orderBy: { createdAt: 'desc' }, select: { phq9Score: true, gad7Score: true } });
    const v = monthlyVerdict({ phq9: phq.total, gad7: gad.total }, prev ? { phq9: prev.phq9Score, gad7: prev.gad7Score } : null);
    const escalation = monthlyEscalation(phq.item9, v.verdict);

    let supportEvent: SupportEventDto | null = null;
    const a = await prisma.$transaction(async (tx) => {
      const created = await tx.assessment.create({
        data: {
          userId, kind: 'monthly', phq9Score: phq.total, gad7Score: gad.total, phq9Item9: phq.item9,
          severityBand: `${phq9Band(phq.total)}/${gad7Band(gad.total)}`, verdict: v.verdict, source: body.source,
          answers: { create: [...body.phq9.answers, ...body.gad7.answers].map((x) => ({ questionId: x.questionId, value: x.value })) },
        },
      });
      if (escalation) supportEvent = await createSupportEvent(tx, userId, escalation, { assessmentId: created.id });
      return created;
    });
    pushSupportBackup(userId, supportEvent);
    res.status(201).json({ assessment: { id: a.id, kind: a.kind, createdAt: a.createdAt, verdict: a.verdict }, supportEvent });
  }),
);
