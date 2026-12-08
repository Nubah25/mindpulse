/**
 * The patient's own progress report (spec §7.7): last 7 or 30 days, in soft labels and simple
 * counts — never PHQ/GAD scores or the risk number. Downloadable as a PDF the patient may choose
 * to share with a doctor or counsellor.
 */
import { Router, type Response } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { localParts } from '../lib/time';
import { MONTHLY_INTERVAL_DAYS } from './assessments';

export const reportsRouter = Router();
reportsRouter.use('/reports', requireAuth, requireRole('patient'));

const DAY = 86_400_000;
const MOODS = ['very low', 'low', 'okay', 'good', 'very good'] as const;
const avg = (xs: number[]) => (xs.length ? xs.reduce((s, x) => s + x, 0) / xs.length : null);

export type Period = 'week' | 'month';

export async function buildReport(userId: string, period: Period) {
  const days = period === 'week' ? 7 : 30;
  const to = new Date();
  const from = new Date(to.getTime() - days * DAY);
  const prevFrom = new Date(from.getTime() - days * DAY);

  const profile = await prisma.patientProfile.findUnique({ where: { userId } });
  if (!profile) throw new HttpError(404, 'Profile not found', 'not_found');
  const tz = profile.timezone || 'Asia/Dhaka';

  const [daily, prevDaily, weekly, risk, journal, games, doses, monthly, lastAssessment] = await Promise.all([
    prisma.checkin.findMany({
      where: { userId, kind: 'daily', submittedAt: { gte: from } },
      orderBy: { submittedAt: 'asc' },
      include: { answers: { include: { question: { select: { key: true } } } } },
    }),
    prisma.checkin.findMany({ where: { userId, kind: 'daily', submittedAt: { gte: prevFrom, lt: from } }, select: { totalScore: true } }),
    prisma.checkin.findMany({ where: { userId, kind: 'weekly', submittedAt: { gte: from } }, orderBy: { submittedAt: 'desc' }, select: { trend: true } }),
    prisma.dailyRiskIndex.findMany({ where: { userId, date: { gte: new Date(from.toISOString().slice(0, 10)) } }, select: { band: true } }),
    prisma.journalEntry.findMany({ where: { userId, deletedAt: null, createdAt: { gte: from } }, select: { sentimentScore: true } }),
    prisma.gameSession.findMany({ where: { userId, startedAt: { gte: from } }, select: { gameId: true, completed: true, game: { select: { title: true } } } }),
    prisma.medicineReminder.findMany({ where: { prescription: { userId }, scheduledFor: { gte: from, lt: to } }, select: { status: true, scheduledFor: true } }),
    prisma.assessment.findFirst({ where: { userId, kind: 'monthly' }, orderBy: { createdAt: 'desc' }, select: { createdAt: true, verdict: true } }),
    prisma.assessment.findFirst({ where: { userId }, orderBy: { createdAt: 'desc' }, select: { createdAt: true } }),
  ]);

  // Daily check-ins: one routine score per local day (average if checked in twice).
  const byDay = new Map<string, number[]>();
  const moods: number[] = [];
  const sleeps: number[] = [];
  for (const c of daily) {
    const d = localParts(tz, c.submittedAt).date;
    byDay.set(d, [...(byDay.get(d) ?? []), c.totalScore]);
    for (const a of c.answers) {
      if (a.question.key === 'mood' && typeof a.value === 'number') moods.push(a.value);
      if (a.question.key === 'sleep_hours' && typeof a.value === 'number') sleeps.push(a.value);
    }
  }
  const routineDays = [...Array(days)].map((_, i) => {
    const d = localParts(tz, new Date(to.getTime() - (days - 1 - i) * DAY)).date;
    const v = byDay.get(d);
    return { date: d, routine: v ? Math.round(avg(v)!) : null };
  });
  const cur = avg(daily.map((c) => c.totalScore));
  const prev = avg(prevDaily.map((c) => c.totalScore));
  const routineTrend: 'improving' | 'stable' | 'worsening' | null = cur != null && prev != null && daily.length >= 2 && prevDaily.length >= 2
    ? cur - prev >= 5 ? 'improving' : cur - prev <= -5 ? 'worsening' : 'stable'
    : null;

  const moodAvg = avg(moods);
  const bands = { low: 0, moderate: 0, high: 0 };
  for (const r of risk) bands[r.band]++;

  const jm = { calm: 0, okay: 0, low: 0 };
  for (const j of journal) {
    const s = j.sentimentScore;
    if (s != null && s <= -0.2) jm.low++;
    else if (s != null && s >= 0.2) jm.calm++;
    else jm.okay++;
  }

  const playCount = new Map<string, number>();
  for (const g of games) playCount.set(g.game.title, (playCount.get(g.game.title) ?? 0) + 1);
  const favourite = [...playCount.entries()].sort((a, b) => b[1] - a[1])[0]?.[0] ?? null;

  const doseDays = new Map<string, { total: number; taken: number }>();
  for (const r of doses) {
    const d = localParts(tz, r.scheduledFor).date;
    const x = doseDays.get(d) ?? { total: 0, taken: 0 };
    x.total++;
    if (r.status === 'taken') x.taken++;
    doseDays.set(d, x);
  }
  const daysAllTaken = [...doseDays.values()].filter((x) => x.taken === x.total).length;

  const nextDue = lastAssessment ? new Date(lastAssessment.createdAt.getTime() + MONTHLY_INTERVAL_DAYS * DAY) : null;
  return {
    period,
    from: localParts(tz, from).date,
    to: localParts(tz, to).date,
    name: profile.displayName,
    checkins: { daily: daily.length, days, weekly: weekly.length, weeklyTrend: weekly[0]?.trend ?? null },
    routine: { trend: routineTrend, days: routineDays },
    mood: moodAvg == null ? null : MOODS[Math.min(4, Math.max(0, Math.round(moodAvg) - 1))],
    sleepHours: sleeps.length ? Math.round(avg(sleeps)! * 2) / 2 : null,
    dayLabels: { goodStretch: bands.low, steady: bands.moderate, tougher: bands.high },
    journal: { entries: journal.length, ...jm },
    games: { sessions: games.length, completed: games.filter((g) => g.completed).length, favourite },
    medicine: doseDays.size ? { daysWithDoses: doseDays.size, daysAllTaken } : null,
    monthlyCheck: { lastVerdict: monthly?.verdict ?? null, lastAt: monthly?.createdAt ?? null, nextDueAt: nextDue },
  };
}

const periodSchema = z.object({ period: z.enum(['week', 'month']).default('week') });

reportsRouter.get('/reports/summary', asyncHandler(async (req, res) => res.json(await buildReport(req.user!.id, periodSchema.parse(req.query).period))));
reportsRouter.get('/reports/weekly', asyncHandler(async (req, res) => res.json(await buildReport(req.user!.id, 'week'))));
reportsRouter.get('/reports/monthly', asyncHandler(async (req, res) => res.json(await buildReport(req.user!.id, 'month'))));

reportsRouter.get(
  '/reports/export.pdf',
  asyncHandler(async (req, res) => {
    const { period } = periodSchema.parse(req.query);
    const r = await buildReport(req.user!.id, period);
    await writePdf(res, r);
  }),
);

type Report = Awaited<ReturnType<typeof buildReport>>;
const TREND = { improving: 'Improving', stable: 'Steady', worsening: 'A harder stretch' } as const;
const SAGE = '#2F6F6A';
const INK = '#1D2329';
const MUTED = '#5B6670';

async function writePdf(res: Response, r: Report) {
  // Loaded only when a PDF is requested, so a problem in the PDF library can never stop the API
  // from starting (pdfkit 0.18+ pulls in an ESM-only fontkit that serverless Node can't require()).
  const { default: PDFDocument } = await import('pdfkit');
  const doc = new PDFDocument({ size: 'A4', margin: 50, info: { Title: `MindPulse progress report ${r.from} – ${r.to}`, Author: 'MindPulse' } });
  res.set({ 'Content-Type': 'application/pdf', 'Content-Disposition': `attachment; filename="mindpulse-report-${r.to}.pdf"`, 'Cache-Control': 'no-store' });
  doc.pipe(res);

  doc.fillColor(SAGE).fontSize(22).font('Helvetica-Bold').text('MindPulse progress report');
  doc.moveDown(0.2).fillColor(MUTED).fontSize(11).font('Helvetica').text(`${r.name} · ${r.period === 'week' ? 'Last 7 days' : 'Last 30 days'} (${r.from} to ${r.to})`);
  doc.moveDown(1);

  const section = (title: string) => doc.moveDown(0.6).fillColor(SAGE).fontSize(14).font('Helvetica-Bold').text(title).moveDown(0.2).fillColor(INK).fontSize(11).font('Helvetica');
  const line = (label: string, value: string) => doc.font('Helvetica-Bold').text(`${label}: `, { continued: true }).font('Helvetica').text(value);

  section('Daily routine');
  line('Check-ins', `${r.checkins.daily} of ${r.checkins.days} days`);
  line('Routine compared with the period before', r.routine.trend ? TREND[r.routine.trend] : 'Not enough check-ins yet');
  if (r.sleepHours != null) line('Average sleep', `${r.sleepHours} hours`);
  if (r.mood) line('Usual mood', r.mood);
  // Routine score per day, as bars (taller = steadier routine).
  const x0 = 50, y0 = doc.y + 70, w = (495 - 10) / r.routine.days.length;
  r.routine.days.forEach((d, i) => {
    const h = d.routine == null ? 2 : Math.max(3, (d.routine / 100) * 60);
    doc.rect(x0 + i * w + 1, y0 - h, Math.max(2, w - 2), h).fill(d.routine == null ? '#E8DFCF' : i === r.routine.days.length - 1 ? SAGE : '#8FBDB0');
  });
  doc.fillColor(MUTED).fontSize(9).text('Routine each day — taller is steadier; pale = no check-in', x0, y0 + 6);
  doc.x = 50;
  doc.moveDown(0.5).fillColor(INK).fontSize(11);

  section('How days felt');
  line('A good stretch', `${r.dayLabels.goodStretch} days`);
  line('Steady', `${r.dayLabels.steady} days`);
  line('A tougher day', `${r.dayLabels.tougher} days`);
  if (r.checkins.weekly) line('Weekly check-in', r.checkins.weeklyTrend ? TREND[r.checkins.weeklyTrend] : 'Done');

  section('Journal, games and medicines');
  line('Journal entries', r.journal.entries ? `${r.journal.entries} (calm ${r.journal.calm}, okay ${r.journal.okay}, low ${r.journal.low})` : 'None');
  line('Calming games', r.games.sessions ? `${r.games.sessions} sessions${r.games.favourite ? `, most often ${r.games.favourite}` : ''}` : 'None');
  line('Medicines', r.medicine ? `all doses taken on ${r.medicine.daysAllTaken} of ${r.medicine.daysWithDoses} days` : 'No reminders set');

  section('Monthly check');
  line('Last result', r.monthlyCheck.lastVerdict ? TREND[r.monthlyCheck.lastVerdict] : 'No comparison yet');
  if (r.monthlyCheck.nextDueAt) line('Next one due', r.monthlyCheck.nextDueAt.toISOString().slice(0, 10));

  doc.moveDown(2).fillColor(MUTED).fontSize(9).font('Helvetica')
    .text('MindPulse supports wellbeing. It does not diagnose and does not replace a doctor. This summary uses everyday labels, not clinical scores. If you are in danger, call 999 or your emergency contact now.');
  doc.end();
}
