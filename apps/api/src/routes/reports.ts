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
import { DISCLAIMER } from './weeklyProgress';
import type { Band } from '../lib/weeklyProgress';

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

  const profile = await prisma.patientProfile.findUnique({ where: { userId } });
  if (!profile) throw new HttpError(404, 'Profile not found', 'not_found');
  const tz = profile.timezone || 'Asia/Dhaka';

  const [weeks, legacy, risk, journal, games, doses, monthly, lastAssessment] = await Promise.all([
    // Weekly Progress: the last 12 weeks (whatever the period), newest last.
    prisma.checkin.findMany({
      where: { userId, kind: 'weekly_progress', legacy: false, submittedAt: { gte: new Date(to.getTime() - 12 * 7 * DAY) } },
      orderBy: { submittedAt: 'asc' },
      select: { submittedAt: true, totalScore: true, band: true, trend: true },
    }),
    // Earlier daily and weekly check-ins (before Weekly Progress) — kept and summarised, never dropped.
    prisma.checkin.findMany({
      where: { userId, legacy: true },
      orderBy: { submittedAt: 'asc' },
      select: { kind: true, submittedAt: true, answers: { select: { value: true, question: { select: { key: true } } } } },
    }),
    prisma.dailyRiskIndex.findMany({ where: { userId, date: { gte: new Date(from.toISOString().slice(0, 10)) } }, select: { band: true } }),
    prisma.journalEntry.findMany({ where: { userId, deletedAt: null, createdAt: { gte: from } }, select: { type: true, sentimentScore: true, mood: true } }),
    prisma.gameSession.findMany({ where: { userId, startedAt: { gte: from } }, select: { gameId: true, completed: true, game: { select: { title: true } } } }),
    prisma.medicineReminder.findMany({ where: { prescription: { userId }, scheduledFor: { gte: from, lt: to } }, select: { status: true, scheduledFor: true } }),
    prisma.assessment.findFirst({ where: { userId, kind: 'monthly' }, orderBy: { createdAt: 'desc' }, select: { createdAt: true, verdict: true } }),
    prisma.assessment.findFirst({ where: { userId }, orderBy: { createdAt: 'desc' }, select: { createdAt: true } }),
  ]);

  // Weekly Progress: latest band and trend, how many of the last 12 weeks were answered, and the totals.
  const latest = weeks.at(-1) ?? null;
  const weeklyProgress = {
    latest: latest ? { submittedAt: latest.submittedAt, band: latest.band as Band | null, trend: latest.trend } : null,
    weeksAnswered: weeks.length,
    weeks: weeks.map((w) => ({ date: localParts(tz, w.submittedAt).date, total: w.totalScore, band: w.band as Band | null })),
  };

  // Earlier answers (the old check-ins, before Weekly Progress): counts, dates, usual mood and sleep — history stays visible.
  const moods: number[] = [];
  const sleeps: number[] = [];
  for (const c of legacy) {
    if (c.kind !== 'daily') continue;
    for (const a of c.answers) {
      if (a.question.key === 'mood' && typeof a.value === 'number') moods.push(a.value);
      if (a.question.key === 'sleep_hours' && typeof a.value === 'number') sleeps.push(a.value);
    }
  }
  const moodAvg = avg(moods);
  const earlier = legacy.length
    ? {
        daily: legacy.filter((c) => c.kind === 'daily').length,
        weekly: legacy.filter((c) => c.kind === 'weekly').length,
        from: localParts(tz, legacy[0].submittedAt).date,
        to: localParts(tz, legacy.at(-1)!.submittedAt).date,
        mood: moodAvg == null ? null : MOODS[Math.min(4, Math.max(0, Math.round(moodAvg) - 1))],
        sleepHours: sleeps.length ? Math.round(avg(sleeps)! * 2) / 2 : null,
      }
    : null;

  const bands = { low: 0, moderate: 0, high: 0 };
  for (const r of risk) bands[r.band]++;

  const jm = { calm: 0, okay: 0, low: 0 };
  let voiceNotes = 0;
  for (const j of journal) {
    if (j.type === 'voice') {
      // A voice note's mood is the face the patient picked (1–5), if any; recordings are never analysed.
      voiceNotes++;
      if (j.mood != null && j.mood <= 2) jm.low++;
      else if (j.mood != null && j.mood >= 4) jm.calm++;
      else jm.okay++;
      continue;
    }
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
    weeklyProgress,
    earlier,
    dayLabels: { goodStretch: bands.low, steady: bands.moderate, tougher: bands.high },
    journal: { entries: journal.length, voiceNotes, ...jm },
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
const WEEK_TREND = { improving: 'A bit better than last week', stable: 'About the same as last week', worsening: 'A bit harder than last week' } as const;
const BAND: Record<string, string> = { low: 'Doing okay', moderate: 'Some signs to watch', high: 'Having a hard time' };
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

  section('Weekly Progress');
  const wp = r.weeklyProgress;
  if (!wp.latest) {
    doc.text('Your Weekly Progress will appear here after your first week.');
  } else {
    line('Latest week', `${BAND[wp.latest.band ?? 'low'] ?? 'Done'} (${wp.latest.submittedAt.toISOString().slice(0, 10)})`);
    line('Compared with the week before', wp.latest.trend ? WEEK_TREND[wp.latest.trend] : 'Your first week, or a fresh start after a break');
    line('Weeks answered', `${wp.weeksAnswered} of the last 12`);
    // One bar per answered week (0–15; taller = harder week), oldest first.
    const x0 = 50, y0 = doc.y + 70, w = 495 / 12;
    wp.weeks.forEach((wk, i) => {
      const h = Math.max(3, (wk.total / 15) * 60);
      doc.rect(x0 + i * w + 2, y0 - h, w - 4, h).fill(wk.band === 'high' ? '#C98B8B' : wk.band === 'moderate' ? '#D8B676' : '#8FBDB0');
    });
    doc.fillColor(MUTED).fontSize(9).text('Each answered week, oldest first — taller means a harder week', x0, y0 + 6);
    doc.x = 50;
    doc.moveDown(0.3).fillColor(MUTED).fontSize(9).text(DISCLAIMER.en);
    doc.fillColor(INK).fontSize(11);
  }

  section('How days felt');
  line('A good stretch', `${r.dayLabels.goodStretch} days`);
  line('Steady', `${r.dayLabels.steady} days`);
  line('A tougher day', `${r.dayLabels.tougher} days`);

  section('Journal, games and medicines');
  line('Journal entries', r.journal.entries ? `${r.journal.entries}${r.journal.voiceNotes ? `, ${r.journal.voiceNotes} of them voice notes` : ''} (calm ${r.journal.calm}, okay ${r.journal.okay}, low ${r.journal.low})` : 'None');
  line('Calming games', r.games.sessions ? `${r.games.sessions} sessions${r.games.favourite ? `, most often ${r.games.favourite}` : ''}` : 'None');
  line('Medicines', r.medicine ? `all doses taken on ${r.medicine.daysAllTaken} of ${r.medicine.daysWithDoses} days` : 'No reminders set');

  if (r.earlier) {
    section('Earlier answers (before Weekly Progress)');
    line('Dates', `${r.earlier.from} to ${r.earlier.to}`);
    line('Answers', String(r.earlier.daily + r.earlier.weekly));
    if (r.earlier.mood) line('Usual mood then', r.earlier.mood);
    if (r.earlier.sleepHours != null) line('Average sleep then', `${r.earlier.sleepHours} hours`);
  }

  section('Monthly check');
  line('Last result', r.monthlyCheck.lastVerdict ? TREND[r.monthlyCheck.lastVerdict] : 'No comparison yet');
  if (r.monthlyCheck.nextDueAt) line('Next one due', r.monthlyCheck.nextDueAt.toISOString().slice(0, 10));

  doc.moveDown(2).fillColor(MUTED).fontSize(9).font('Helvetica')
    .text('MindPulse supports wellbeing. It does not diagnose and does not replace a doctor. This summary uses everyday labels, not clinical scores. If you are in danger, call 999 or your emergency contact now.');
  doc.end();
}
