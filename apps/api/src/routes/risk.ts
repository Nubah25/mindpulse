import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { computeDailyRisk } from '../risk/engine';
import { nextStepFor, softLabelFor } from '../risk/rules';

export const riskRouter = Router();

const ymdSchema = z.string().regex(/^\d{4}-\d{2}-\d{2}$/);

/**
 * Daily index for charts. The UI shows only the soft label and next step —
 * `score` is for drawing the trend line and is never displayed as a number.
 */
riskRouter.get(
  '/risk/daily',
  requireAuth,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const profile = await prisma.patientProfile.findUnique({ where: { userId }, select: { timezone: true } });
    const today = localParts(profile?.timezone ?? 'Asia/Dhaka').date;
    const q = z.object({ from: ymdSchema.optional(), to: ymdSchema.optional() }).parse(req.query);
    const to = q.to ?? today;
    const from = q.from ?? ymd(addDays(dateOnly(to), -29));
    const rows = await prisma.dailyRiskIndex.findMany({
      where: { userId, date: { gte: dateOnly(from), lte: dateOnly(to) } },
      orderBy: { date: 'asc' },
      select: { date: true, score: true, band: true },
    });
    res.json(rows.map((r) => ({ date: ymd(r.date), score: r.score, band: r.band, label: softLabelFor(r.band) })));
  }),
);

/** Today's soft label + suggested next step (recomputed from the latest data). */
riskRouter.get(
  '/risk/today',
  requireAuth,
  asyncHandler(async (req, res) => {
    const r = await computeDailyRisk(req.user!.id);
    if (!r) return res.json({ date: null, band: null, label: null, nextStep: null, supportEvent: null });
    res.json({ date: r.date, band: r.band, label: softLabelFor(r.band), nextStep: nextStepFor(r.band), supportEvent: r.supportEvent });
  }),
);
