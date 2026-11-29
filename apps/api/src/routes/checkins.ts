/**
 * Daily and weekly check-ins (spec §7.1). Scoring and escalation happen here on
 * the server, in the same transaction as the write, so no client can skip them:
 * weekly Q5 > 0 → emergency support event; high band / worsening → extra support.
 */
import { Router } from 'express';
import { z } from 'zod';
import type { Prisma } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { routineScore, scoreWeekly, weeklyEscalation, weeklyTrend, type YesSomeNo } from '../scoring';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { localParts } from '../lib/time';
import { recomputeTodaySafe } from '../risk/engine';
import { activeQuestionSet } from './onboarding';

export const checkinsRouter = Router();
checkinsRouter.use('/checkins', requireAuth, requireRole('patient'));

const kindSchema = z.enum(['daily', 'weekly']);
const WEEK_MS = 7 * 86_400_000;

const questionDto = (q: { id: string; key: string; order: number; text: string; textBn: string | null; answerType: string; options: unknown; isSafetyItem: boolean }) => ({
  id: q.id, key: q.key, order: q.order, text: q.text, textBn: q.textBn, answerType: q.answerType, options: q.options, isSafetyItem: q.isSafetyItem,
});

async function lastOf(userId: string, kind: 'daily' | 'weekly') {
  return prisma.checkin.findFirst({ where: { userId, kind }, orderBy: { submittedAt: 'desc' } });
}

async function isDue(userId: string, kind: 'daily' | 'weekly', tz: string) {
  const last = await lastOf(userId, kind);
  if (!last) return { due: true, last };
  if (kind === 'daily') return { due: localParts(tz, last.submittedAt).date !== localParts(tz).date, last };
  return { due: Date.now() - last.submittedAt.getTime() >= WEEK_MS - 12 * 3_600_000, last };
}

checkinsRouter.get(
  '/checkins/next',
  asyncHandler(async (req, res) => {
    const kind = kindSchema.parse(req.query.kind);
    const userId = req.user!.id;
    const profile = await prisma.patientProfile.findUnique({ where: { userId }, select: { timezone: true } });
    const [set, status] = await Promise.all([activeQuestionSet(kind), isDue(userId, kind, profile?.timezone ?? 'Asia/Dhaka')]);
    res.json({
      kind,
      due: status.due,
      lastSubmittedAt: status.last?.submittedAt ?? null,
      set: { id: set.id, type: set.type, version: set.version, questions: set.questions.map(questionDto) },
    });
  }),
);

checkinsRouter.get(
  '/checkins',
  asyncHandler(async (req, res) => {
    const { kind, days } = z
      .object({ kind: kindSchema.optional(), days: z.coerce.number().int().min(1).max(120).default(30) })
      .parse(req.query);
    const rows = await prisma.checkin.findMany({
      where: { userId: req.user!.id, ...(kind ? { kind } : {}), submittedAt: { gte: new Date(Date.now() - days * 86_400_000) } },
      orderBy: { submittedAt: 'desc' },
      select: { id: true, kind: true, submittedAt: true, totalScore: true, band: true, trend: true, source: true },
    });
    // Daily routine scores (0–100) drive the "This week" card; weekly totals stay on the server.
    res.json(rows.map((r) => ({ ...r, totalScore: r.kind === 'daily' ? r.totalScore : null })));
  }),
);

const answerValue = z.union([z.number(), z.string().max(20), z.boolean()]);
const submitSchema = z.object({
  kind: kindSchema,
  setId: z.string().uuid(),
  source: z.enum(['mobile', 'web']).default('web'),
  answers: z.array(z.object({ questionId: z.string().uuid(), value: answerValue })).min(1).max(20),
});

const ysn = z.enum(['yes', 'some', 'no']);

checkinsRouter.post(
  '/checkins',
  asyncHandler(async (req, res) => {
    const body = submitSchema.parse(req.body);
    const userId = req.user!.id;
    const set = await activeQuestionSet(body.kind);
    if (set.id !== body.setId) throw new HttpError(409, 'The questions changed — please reload and try again', 'stale_question_set');

    const byId = new Map(body.answers.map((a) => [a.questionId, a.value]));
    const missing = set.questions.filter((q) => !byId.has(q.id));
    if (missing.length) throw new HttpError(400, 'Please answer every question', 'incomplete_checkin');
    const byKey = new Map(set.questions.map((q) => [q.key, byId.get(q.id)!]));
    const profile = await prisma.patientProfile.findUnique({ where: { userId } });

    let totalScore: number;
    let band: string | null = null;
    let trend: 'improving' | 'stable' | 'worsening' | null = null;
    let escalation: ReturnType<typeof weeklyEscalation> = null;

    if (body.kind === 'daily') {
      const parsed = z
        .object({
          sleepHours: z.number().min(0).max(12),
          mood: z.number().int().min(1).max(5),
          meals: ysn,
          activity: ysn.default('some'),
          wentOutOrTalked: z.boolean(),
        })
        .safeParse({
          sleepHours: byKey.get('sleep_hours'),
          mood: byKey.get('mood'),
          meals: byKey.get('meals'),
          activity: byKey.get('activity'),
          wentOutOrTalked: byKey.get('contact'),
        });
      if (!parsed.success) throw new HttpError(400, 'Some answers are not valid', 'invalid_answers');
      totalScore = routineScore({ ...parsed.data, meals: parsed.data.meals as YesSomeNo, activity: parsed.data.activity as YesSomeNo }, profile?.usualSleepHours ?? 8).total;
    } else {
      const items = ['weekly_q1', 'weekly_q2', 'weekly_q3', 'weekly_q4', 'weekly_q5'].map((k) => byKey.get(k));
      if (items.some((v) => typeof v !== 'number' || !Number.isInteger(v) || v < 0 || v > 3)) {
        throw new HttpError(400, 'Each answer must be 0, 1, 2 or 3', 'invalid_answers');
      }
      const scored = scoreWeekly(items as number[]);
      const prev = await lastOf(userId, 'weekly');
      totalScore = scored.total;
      band = scored.band;
      trend = weeklyTrend(scored.total, prev?.totalScore);
      escalation = weeklyEscalation(scored, trend);
    }

    let supportEvent: SupportEventDto | null = null;
    const checkin = await prisma.$transaction(async (tx) => {
      const c = await tx.checkin.create({
        data: {
          userId, setId: set.id, kind: body.kind, source: body.source, totalScore, band, trend,
          answers: { create: set.questions.map((q) => ({ questionId: q.id, value: byId.get(q.id) as Prisma.InputJsonValue })) },
        },
      });
      if (escalation) supportEvent = await createSupportEvent(tx, userId, escalation, { checkinId: c.id, kind: body.kind });
      return c;
    });
    pushSupportBackup(userId, supportEvent);
    if (body.kind === 'daily') await recomputeTodaySafe(userId);

    // Raw scores stay on the server (spec §7.7): the client gets what it needs next.
    res.status(201).json({
      checkin: { id: checkin.id, kind: checkin.kind, submittedAt: checkin.submittedAt, trend: checkin.trend },
      supportEvent,
    });
  }),
);
