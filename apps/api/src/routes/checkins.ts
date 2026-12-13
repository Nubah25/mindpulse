/**
 * Old check-in endpoints (spec §7.1), kept for one release after Weekly Progress replaced them:
 *   - kind=daily  → 410 Gone (the daily check-in was removed)
 *   - kind=weekly → a temporary alias to Weekly Progress, so an app that hasn't updated still works
 *   - GET /checkins lists past records, including the legacy daily and weekly ones (kept for history)
 * Remove the aliases in the next release.
 */
import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { WP_ITEMS } from '../lib/weeklyProgress';
import { statusOf, submitWeeklyProgress } from './weeklyProgress';

export const checkinsRouter = Router();
checkinsRouter.use('/checkins', requireAuth, requireRole('patient'));

const kindSchema = z.enum(['daily', 'weekly']);
export const DAILY_GONE_MESSAGE = 'The daily check-in has been replaced by Weekly Progress: 5 quick questions once a week. Please update the app.';
const gone = () => new HttpError(410, DAILY_GONE_MESSAGE, 'gone');

async function activeWpSet() {
  const set = await prisma.questionSet.findFirst({
    where: { type: 'weekly_progress', isActive: true },
    orderBy: { version: 'desc' },
    include: { questions: { orderBy: { order: 'asc' } } },
  });
  if (!set) throw new HttpError(404, 'No active Weekly Progress question set', 'not_found');
  return set;
}

checkinsRouter.get(
  '/checkins/next',
  asyncHandler(async (req, res) => {
    const kind = kindSchema.parse(req.query.kind);
    if (kind === 'daily') throw gone();
    // Alias: the five Weekly Progress questions, in the old shape (an old app can't show the conditional follow-ups).
    const [set, status] = await Promise.all([activeWpSet(), statusOf(req.user!.id)]);
    res.json({
      kind: 'weekly',
      due: status.due,
      lastSubmittedAt: status.lastCompletedAt,
      set: {
        id: set.id, type: 'weekly', version: set.version,
        questions: set.questions.filter((q) => (WP_ITEMS as readonly string[]).includes(q.key)).map((q) => ({
          id: q.id, key: q.key, order: q.order, text: q.text, textBn: q.textBn, answerType: q.answerType, options: q.options, isSafetyItem: false,
        })),
      },
    });
  }),
);

checkinsRouter.get(
  '/checkins',
  asyncHandler(async (req, res) => {
    const { kind, days } = z
      .object({ kind: z.enum(['daily', 'weekly', 'weekly_progress']).optional(), days: z.coerce.number().int().min(1).max(366).default(30) })
      .parse(req.query);
    const rows = await prisma.checkin.findMany({
      where: { userId: req.user!.id, ...(kind ? { kind } : {}), submittedAt: { gte: new Date(Date.now() - days * 86_400_000) } },
      orderBy: { submittedAt: 'desc' },
      select: { id: true, kind: true, submittedAt: true, totalScore: true, band: true, trend: true, source: true, legacy: true },
    });
    // Legacy daily rows carried a 0–100 routine score; legacy weekly totals stay on the server.
    res.json(rows.map((r) => ({ ...r, totalScore: r.kind === 'weekly' ? null : r.totalScore })));
  }),
);

const answerValue = z.union([z.number(), z.string().max(20), z.boolean()]);
const submitSchema = z.object({
  kind: kindSchema,
  setId: z.string().uuid(),
  source: z.enum(['mobile', 'web']).default('web'),
  answers: z.array(z.object({ questionId: z.string().uuid(), value: answerValue })).min(1).max(20),
});

checkinsRouter.post(
  '/checkins',
  asyncHandler(async (req, res) => {
    const body = submitSchema.parse(req.body);
    if (body.kind === 'daily') throw gone();
    // Alias: map question ids to Weekly Progress items, then score and store exactly like POST /weekly-progress.
    const set = await prisma.questionSet.findUnique({ where: { id: body.setId }, include: { questions: true } });
    if (!set || set.type !== 'weekly_progress') throw new HttpError(409, 'The questions changed — please reload and try again', 'stale_question_set');
    const keyOf = new Map(set.questions.map((q) => [q.id, q.key]));
    const answers: Record<string, number> = {};
    for (const a of body.answers) {
      const k = keyOf.get(a.questionId);
      if (k && (WP_ITEMS as readonly string[]).includes(k)) {
        if (typeof a.value !== 'number' || !Number.isInteger(a.value) || a.value < 0 || a.value > 3) throw new HttpError(400, 'Each answer must be 0, 1, 2 or 3', 'invalid_answers');
        answers[k] = a.value;
      }
    }
    const r = await submitWeeklyProgress(req.user!.id, { setId: set.id, answers, source: body.source }, { fromLegacyClient: true });
    res.status(201).json({
      checkin: { id: r.record.id, kind: 'weekly', submittedAt: r.record.submittedAt, trend: r.record.trend === 'first_week' || r.record.trend === 'welcome_back' ? null : r.record.trend },
      supportEvent: r.supportEvent,
    });
  }),
);
