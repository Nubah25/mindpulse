/**
 * Dev/demo seed. Wipes ALL data and recreates it. Refuses to run in production.
 *   npm run seed
 *
 * `--cohort-only` adds just the synthetic cohort (24 extra demo patients, so the admin analytics have
 * groups of 10+ to show) to an already-seeded database, without wiping anything. The Vercel deploy
 * runs it once on the live database.
 */
import 'dotenv/config';
import { randomUUID } from 'crypto';
import bcrypt from 'bcryptjs';
import { Prisma, PrismaClient } from '@prisma/client';
import { encrypt } from '../src/lib/crypto';
import { routineScore, scoreWeekly, weeklyTrend, phq9Band, gad7Band, monthlyVerdict, scoreBaseline, type YesSomeNo } from '../src/scoring';
import { computeDailyRisk } from '../src/risk/engine';
import { SCORING_KEY, WP_ITEMS, flagsOf, safetyFollowUpNeeded, score as scoreWp, trendOf, type Scores, type WeekRecord } from '../src/lib/weeklyProgress';
import { ensureBundledModelReport, evaluateModel } from '../src/lib/modelReports';
import { CRISIS_KEYWORDS, GAMES, HELPLINES, MEDICINES, QUESTION_SETS } from './seed-data';

const prisma = new PrismaClient();
export const DEMO_PASSWORD = 'MindPulse!2026';
/** Days of history: the old daily/weekly check-ins first (legacy), then 12 weeks of Weekly Progress. */
const DAYS = 120;
/** The daily risk index is computed for the most recent days only (enough for charts and the model). */
const RISK_DAYS = 42;
const WP_WEEKS = 12;

// Deterministic PRNG so demo charts look the same on every machine.
let seed = 299;
const rand = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
const noise = (amp: number) => (rand() * 2 - 1) * amp;
const clamp = (x: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, x));
const pick = <T>(xs: readonly T[]) => xs[Math.floor(rand() * xs.length)];
const daysAgo = (n: number, hour = 21) => {
  const d = new Date();
  d.setUTCHours(hour - 6, Math.floor(rand() * 59), 0, 0); // hour in Asia/Dhaka (UTC+6)
  d.setUTCDate(d.getUTCDate() - n);
  return d;
};
/** Today's demo activity happens "a little while ago", never later today. */
const minutesAgo = (m: number) => new Date(Date.now() - m * 60_000);
/** Spread `total` over `n` items of 0–3 (optionally forcing the last item to 0). */
function distribute(total: number, n: number, lastZero = false) {
  const items = Array(n).fill(0);
  const slots = lastZero ? n - 1 : n;
  let left = clamp(total, 0, slots * 3);
  while (left > 0) {
    const i = Math.floor(rand() * slots);
    if (items[i] < 3) { items[i]++; left--; }
  }
  return items;
}

async function wipe() {
  const tables = await prisma.$queryRaw<{ tablename: string }[]>`
    SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`;
  await prisma.$executeRawUnsafe(`TRUNCATE ${tables.map((t) => `"${t.tablename}"`).join(', ')} CASCADE`);
}

async function seedStatic() {
  const sets: Record<string, { id: string; questions: { id: string; key: string }[] }> = {};
  for (const s of QUESTION_SETS) {
    const set = await prisma.questionSet.create({
      data: {
        type: s.type, version: 1, isActive: 'isActive' in s ? s.isActive : true, scoringKey: 'scoringKey' in s ? s.scoringKey : null,
        questions: {
          create: s.questions.map((q, i) => ({
            order: i + 1, key: q.key, text: q.text, textBn: q.textBn ?? null, answerType: q.answerType,
            options: (q.options ?? Prisma.JsonNull) as Prisma.InputJsonValue, isSafetyItem: q.isSafetyItem ?? false,
          })),
        },
      },
      include: { questions: { orderBy: { order: 'asc' } } },
    });
    sets[s.type] = set;
  }
  await prisma.game.createMany({ data: GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })) });
  await prisma.medicineLibrary.createMany({ data: MEDICINES.map((m) => ({ ...m, status: 'draft' as const })) });
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.helpline.createMany({ data: HELPLINES });
  return sets;
}

interface Persona {
  email: string; fullName: string; age: number; occupation: 'student' | 'work';
  bedtime: string; wakeTime: string; sleep: number; medicines: string[];
  plays: string[]; // games this persona tends to play (seed history only — not a profile field)
  wellStart: number; wellEnd: number; // 0 = struggling … 1 = well
  baseline: [number, number]; monthly: [number, number];
  /** Days since their last Weekly Progress: more than 7 → it is due now (the demo needs Rafi and Nadia due). */
  lastWp: number;
}

const PERSONAS: Persona[] = [
  { email: 'ayesha@demo.mindpulse.dev', fullName: 'Ayesha Rahman', age: 21, occupation: 'student', bedtime: '23:30', wakeTime: '07:00', sleep: 7.5, medicines: [], plays: ['breathsync', 'lantern_drift'], wellStart: 0.35, wellEnd: 0.75, baseline: [14, 12], monthly: [8, 7], lastWp: 2 },
  { email: 'rafi@demo.mindpulse.dev', fullName: 'Rafi Hasan', age: 27, occupation: 'work', bedtime: '00:00', wakeTime: '07:00', sleep: 7, medicines: ['Vitamin D3'], plays: ['grounding_54321', 'soundscape_weaver'], wellStart: 0.6, wellEnd: 0.62, baseline: [7, 8], monthly: [8, 7], lastWp: 9 },
  { email: 'nadia@demo.mindpulse.dev', fullName: 'Nadia Karim', age: 23, occupation: 'student', bedtime: '23:00', wakeTime: '07:00', sleep: 8, medicines: ['Sertraline 50mg'], plays: ['tiny_steps_garden', 'gratitude_constellation'], wellStart: 0.72, wellEnd: 0.4, baseline: [6, 5], monthly: [12, 10], lastWp: 9 },
];

/** Synthetic cohort: same generative story, random paths (some improve, some drift down). */
export const COHORT_DOMAIN = 'cohort.mindpulse.dev';
function cohort(): Persona[] {
  const games = ['breathsync', 'lantern_drift', 'grounding_54321', 'soundscape_weaver', 'tiny_steps_garden', 'gratitude_constellation', 'thought_cloud_sorter', 'echoes_of_joy', 'perspective_lens', 'echo_dialogue'];
  return Array.from({ length: 24 }, (_, i) => {
    const wellStart = +(0.2 + rand() * 0.65).toFixed(2);
    const wellEnd = +clamp(wellStart + noise(0.35), 0.15, 0.9).toFixed(2);
    const phq = Math.round((1 - wellStart) * 16);
    return {
      email: `member${String(i + 1).padStart(2, '0')}@${COHORT_DOMAIN}`, fullName: `Cohort Member ${i + 1}`, age: 18 + Math.floor(rand() * 20),
      occupation: rand() < 0.6 ? 'student' : 'work', bedtime: '23:30', wakeTime: '07:00', sleep: pick([6.5, 7, 7.5, 8]), medicines: [],
      plays: [pick(games), pick(games)], wellStart, wellEnd, baseline: [phq, Math.round(phq * 0.8)], monthly: [Math.round((1 - wellEnd) * 16), Math.round((1 - wellEnd) * 13)],
      lastWp: Math.floor(rand() * 11),
    };
  });
}

const CHAT_LINES = ['I had a long day and just want to talk.', 'Can you help me calm down before sleeping?', 'I keep overthinking about my exams.', 'Today was actually okay.', 'How do I stop feeling so tired all the time?'];

const JOURNAL_GOOD = ['Had a calm walk after class and felt lighter.', 'Talked to my sister today, it helped a lot.', 'Finished my assignment early and rested.'];
const JOURNAL_MID = ['A normal day. Some stress about deadlines but manageable.', 'Felt tired but did most of what I planned.'];
const JOURNAL_LOW = ['I feel like nothing I do is ever enough.', 'Stayed in my room all day, I always end up like this.', 'Everything feels heavy and I could not focus at all.'];

function gameMetrics(gameId: string, w: number) {
  const s = 1 - w; // strain
  switch (gameId) {
    case 'breathsync': return { completed: rand() > s * 0.5, dropOffSecond: Math.round(60 + w * 120), holdErrorStd: +(0.2 + s * 0.6 + noise(0.05)).toFixed(3) };
    case 'thought_cloud_sorter': return { accuracyNegative: +(0.6 + w * 0.35).toFixed(2), accuracyBalanced: +(0.55 + w * 0.4).toFixed(2), rtNegativeMs: Math.round(700 + s * 600), rtBalancedMs: Math.round(800 + s * 700), negativeBiasRatio: +(0.8 + s * 0.6).toFixed(2) };
    case 'echoes_of_joy': return { mismatches: Math.round(2 + s * 6), pairsPerMinute: +(3 + w * 3).toFixed(1) };
    case 'lantern_drift': return { lanterns: 1 };
    case 'tiny_steps_garden': return { questsDone: Math.round(1 + w * 2), minutesToComplete: Math.round(60 + s * 300) };
    case 'perspective_lens': { const pre = Math.round(50 + s * 40); return { preRating: pre, postRating: Math.round(pre - 10 - w * 25), delta: -Math.round(10 + w * 25) }; }
    case 'grounding_54321': return { interTapMeanMs: Math.round(1800 + s * 2500), interTapStdMs: Math.round(400 + s * 900) };
    case 'gratitude_constellation': return { firstTagLatencyMs: Math.round(2500 + s * 7000), tagsChosen: Math.round(1 + w * 2) };
    case 'echo_dialogue': return { selfBlameShare: +(0.1 + s * 0.6).toFixed(2), decisionTimeMs: Math.round(2500 + s * 3000) };
    default: return { sessionSeconds: Math.round(120 + w * 300), bright: Math.round(w * 3), dark: Math.round(s * 3), social: Math.round(w * 2), solitary: Math.round(s * 3) };
  }
}

async function seedPersona(p: Persona, sets: Awaited<ReturnType<typeof seedStatic>>, passwordHash: string) {
  const userId = randomUUID();
  const signup = daysAgo(DAYS, 19);
  await prisma.user.create({
    data: {
      id: userId, email: p.email, passwordHash, role: 'patient', createdAt: signup,
      profile: {
        create: {
          displayName: p.fullName, age: p.age, occupation: p.occupation,
          bedtime: p.bedtime, wakeTime: p.wakeTime, usualSleepHours: p.sleep,
          timezone: 'Asia/Dhaka', country: 'BD', onboardedAt: signup,
        },
      },
      emergencyContacts: {
        create: [
          { name: 'Trusted person', phone: '+8801700000000', relation: 'Sibling' },
          { name: 'Second contact', phone: '+8801700000001', relation: 'Friend' },
        ],
      },
      currentMedicines: p.medicines.length ? { create: p.medicines.map((name) => ({ name })) } : undefined,
    },
  });

  // Sign-up screening (PHQ-4 + item 9). The persona story numbers are full PHQ-9/GAD-7 scores;
  // scale them to the 0–6 PHQ-2 / GAD-2 range for the baseline.
  const [phqStory, gadStory] = p.baseline;
  const phq2 = Math.round((phqStory / 27) * 6);
  const gad2 = Math.round((gadStory / 21) * 6);
  const b = scoreBaseline({ phq1: Math.ceil(phq2 / 2), phq2: Math.floor(phq2 / 2), gad1: Math.ceil(gad2 / 2), gad2: Math.floor(gad2 / 2), item9: 0 });
  const byKey = (k: string) => sets.baseline.questions.find((q) => q.key === k)!.id;
  await prisma.assessment.create({
    data: {
      userId, kind: 'baseline', phq9Score: b.phq2, gad7Score: b.gad2, phq9Item9: 0, severityBand: `phq4_${b.band}`, createdAt: signup,
      answers: {
        create: [
          { questionId: byKey('phq9_1'), value: Math.ceil(phq2 / 2) }, { questionId: byKey('phq9_2'), value: Math.floor(phq2 / 2) },
          { questionId: byKey('gad7_1'), value: Math.ceil(gad2 / 2) }, { questionId: byKey('gad7_2'), value: Math.floor(gad2 / 2) },
          { questionId: byKey('phq9_9'), value: 0 },
        ],
      },
    },
  });

  // One monthly full PHQ-9 + GAD-7 (verdict against the persona's starting story scores).
  const [mPhq, mGad] = p.monthly;
  const phqItems = distribute(mPhq, 9, true);
  const gadItems = distribute(mGad, 7);
  const mv = monthlyVerdict({ phq9: mPhq, gad7: mGad }, { phq9: phqStory, gad7: gadStory });
  await prisma.assessment.create({
    data: {
      userId, kind: 'monthly', phq9Score: mPhq, gad7Score: mGad, phq9Item9: 0, severityBand: `${phq9Band(mPhq)}/${gad7Band(mGad)}`,
      verdict: mv.verdict as never, createdAt: daysAgo(12),
      answers: {
        create: [
          ...phqItems.map((value, i) => ({ questionId: sets.monthly_phq9.questions[i].id, value })),
          ...gadItems.map((value, i) => ({ questionId: sets.monthly_gad7.questions[i].id, value })),
        ],
      },
    },
  });

  const checkins: Prisma.CheckinCreateManyInput[] = [];
  const answers: Prisma.CheckinAnswerCreateManyInput[] = [];
  const journal: Prisma.JournalEntryCreateManyInput[] = [];
  const sessions: Prisma.GameSessionCreateManyInput[] = [];
  let prevWeekly: number | null = null;
  // Weekly Progress days (newest = p.lastWp days ago); the old check-ins stop the week before the first one.
  const wpDays = new Set(Array.from({ length: WP_WEEKS }, (_, i) => p.lastWp + 7 * i));
  const firstWp = p.lastWp + 7 * (WP_WEEKS - 1);
  const weeks: WeekRecord[] = []; // newest first, as the scoring rules expect

  for (let d = DAYS - 1; d >= 0; d--) {
    const t = (DAYS - 1 - d) / (DAYS - 1);
    const w = clamp(p.wellStart + (p.wellEnd - p.wellStart) * t + noise(0.12), 0, 1);
    const at = d === 0 ? minutesAgo(90) : daysAgo(d);
    const legacyDay = d > firstWp + 2;
    const missed = rand() < 0.1;

    if (legacyDay && !missed) {
      const ans = {
        sleepHours: Math.round(clamp(p.sleep + noise(3 * (1 - w)), 2, 12) * 2) / 2,
        mood: clamp(Math.round(1 + w * 4 + noise(0.7)), 1, 5),
        meals: (rand() < w ? 'yes' : rand() < 0.6 ? 'some' : 'no') as YesSomeNo,
        activity: (rand() < w ? 'yes' : rand() < 0.6 ? 'some' : 'no') as YesSomeNo,
        wentOutOrTalked: rand() < 0.3 + w * 0.6,
      };
      const routine = routineScore(ans, p.sleep).total;
      const id = randomUUID();
      checkins.push({ id, userId, setId: sets.daily.id, kind: 'daily', legacy: true, submittedAt: at, createdAt: at, source: rand() < 0.7 ? 'mobile' : 'web', totalScore: routine });
      const vals = [ans.sleepHours, ans.mood, ans.meals, ans.activity, ans.wentOutOrTalked];
      sets.daily.questions.forEach((q, i) => answers.push({ checkinId: id, questionId: q.id, value: vals[i] }));
    }

    if (legacyDay && d % 7 === 0 && d !== DAYS - 1) {
      const items = distribute(Math.round(clamp((1 - w) * 13 + noise(1.5), 0, 12)), 5, true);
      const scored = scoreWeekly(items);
      const id = randomUUID();
      checkins.push({ id, userId, setId: sets.weekly.id, kind: 'weekly', legacy: true, submittedAt: at, createdAt: at, source: 'mobile', totalScore: scored.total, band: scored.band, trend: weeklyTrend(scored.total, prevWeekly) });
      sets.weekly.questions.forEach((q, i) => answers.push({ checkinId: id, questionId: q.id, value: items[i] }));
      prevWeekly = scored.total;
    }

    // Weekly Progress: five 0–3 answers from the same story, scored by the real rules (trend, flags).
    if (wpDays.has(d)) {
      const items = distribute(Math.round(clamp((1 - w) * 14 + noise(1.5), 0, 15)), 5);
      const scores = Object.fromEntries(WP_ITEMS.map((k, i) => [k, items[i]])) as Scores;
      const { total, band, coreMoodScore } = scoreWp(scores);
      const trend = trendOf(total, band, at, weeks);
      const flags = flagsOf({ submittedAt: at, scores, band, trend, coreMoodScore }, weeks);
      const id = randomUUID();
      checkins.push({
        id, userId, setId: sets.weekly_progress.id, kind: 'weekly_progress', submittedAt: at, createdAt: at, source: rand() < 0.7 ? 'mobile' : 'web',
        totalScore: total, band, trend: trend === 'first_week' || trend === 'welcome_back' ? null : trend, scoringKey: SCORING_KEY,
        scores: scores as unknown as Prisma.InputJsonValue, coreMoodScore, flags,
        safetyAnswer: safetyFollowUpNeeded(scores) ? 'no' : null,
        periodStart: new Date(at.getTime() - 7 * 86_400_000), periodEnd: at, cycleStart: at,
      });
      WP_ITEMS.forEach((k) => answers.push({ checkinId: id, questionId: sets.weekly_progress.questions.find((q) => q.key === k)!.id, value: scores[k] }));
      weeks.unshift({ submittedAt: at, scoringKey: SCORING_KEY, total, band, scores, trend: trend === 'first_week' || trend === 'welcome_back' ? null : trend, flags });
    }

    const today = d === 0 && !p.email.endsWith(COHORT_DOMAIN); // demo personas always have something today (risk label)
    if (today || rand() < 0.3) {
      const text = w > 0.65 ? pick(JOURNAL_GOOD) : w > 0.45 ? pick(JOURNAL_MID) : pick(JOURNAL_LOW);
      journal.push({
        userId, type: 'text', text: encrypt(text), createdAt: at,
        sentimentScore: +clamp(w * 2 - 1 + noise(0.2), -1, 1).toFixed(2),
        absolutistCount: w < 0.45 ? 1 + Math.floor(rand() * 2) : 0,
        firstPersonRatio: +(0.08 + (1 - w) * 0.1).toFixed(3),
      });
    }

    const nGames = today || rand() < 0.55 ? 1 : 0;
    for (let g = 0; g < nGames; g++) {
      const gameId = rand() < 0.6 ? pick(p.plays) : pick(GAMES).id;
      const hour = today ? (minutesAgo(45).getUTCHours() + 6) % 24 : rand() < 0.08 * (1 - w) ? 2 : 18 + Math.floor(rand() * 4);
      const start = today ? minutesAgo(45) : daysAgo(d, hour);
      sessions.push({
        userId, gameId, startedAt: start, endedAt: new Date(start.getTime() + (120 + rand() * 300) * 1000),
        completed: rand() < 0.75 + w * 0.2, localHour: hour, metrics: gameMetrics(gameId, w), createdAt: start,
      });
    }

  }

  // A few short chatbot conversations (for chatbot-volume analytics).
  const convs = Math.floor(rand() * 4) + (p.email.endsWith(COHORT_DOMAIN) ? 0 : 1);
  for (let c = 0; c < convs; c++) {
    const at = c === 0 && !p.email.endsWith(COHORT_DOMAIN) ? minutesAgo(20) : daysAgo(Math.floor(rand() * RISK_DAYS), 20);
    await prisma.chatConversation.create({
      data: {
        userId, source: rand() < 0.7 ? 'mobile' : 'web', startedAt: at, createdAt: at,
        messages: {
          create: [
            { role: 'user', content: encrypt(pick(CHAT_LINES)), riskLevel: 'none', createdAt: at },
            { role: 'assistant', content: encrypt('Thank you for telling me. Would a slow breathing round help right now?'), createdAt: new Date(at.getTime() + 4000) },
          ],
        },
      },
    });
  }

  await prisma.checkin.createMany({ data: checkins });
  await prisma.checkinAnswer.createMany({ data: answers });
  await prisma.journalEntry.createMany({ data: journal });
  await prisma.gameSession.createMany({ data: sessions });
  await prisma.safeboxItemMeta.createMany({
    data: [
      { userId, localItemId: 'seed-photo-1', kind: 'photo', title: 'Beach trip with friends' },
      { userId, localItemId: 'seed-note-1', kind: 'note', title: 'Note from a good day' },
    ],
  });
  // Real rules index for the recent days (no support events for the past).
  let riskDays = 0;
  for (let d = RISK_DAYS - 1; d >= 0; d--) {
    const day = new Date(Date.now() - d * 86_400_000).toLocaleDateString('en-CA', { timeZone: 'Asia/Dhaka' });
    if (await computeDailyRisk(userId, day, { createEvents: false })) riskDays++;
  }
  return { checkins: checkins.length, weeks: weeks.length, journal: journal.length, sessions: sessions.length, riskDays };
}

async function loadActiveSets() {
  const rows = await prisma.questionSet.findMany({ where: { isActive: true }, include: { questions: { orderBy: { order: 'asc' } } } });
  return Object.fromEntries(rows.map((r) => [r.type, r])) as Awaited<ReturnType<typeof seedStatic>>;
}

async function seedCohort(sets: Awaited<ReturnType<typeof seedStatic>>, passwordHash: string) {
  let n = 0;
  for (const p of cohort()) {
    await seedPersona(p, sets, passwordHash);
    n++;
  }
  console.log(`  cohort: ${n} synthetic patients (@${COHORT_DOMAIN})`);
}

async function modelReports() {
  await ensureBundledModelReport();
  const r = await evaluateModel();
  console.log(`  model reports: trained ${r.version}, evaluated on ${(r.metrics as { rows: number }).rows} labelled days`);
}

async function main() {
  if (process.argv.includes('--cohort-only')) {
    // Non-destructive: only adds the cohort if it isn't there yet.
    if (await prisma.user.count({ where: { email: { endsWith: `@${COHORT_DOMAIN}` } } })) return console.log('Cohort already present.');
    seed = 2990; // different stream from the main personas
    await seedCohort(await loadActiveSets(), await bcrypt.hash(DEMO_PASSWORD, 10));
    await modelReports();
    return;
  }
  if (process.env.NODE_ENV === 'production' && !process.argv.includes('--force')) {
    throw new Error('Refusing to wipe a production database. Pass --force if you really mean it.');
  }
  await wipe();
  const sets = await seedStatic();
  const passwordHash = await bcrypt.hash(DEMO_PASSWORD, 10);
  await prisma.user.createMany({
    data: [
      { email: 'admin@mindpulse.dev', passwordHash, role: 'admin' },
      { email: 'reviewer@mindpulse.dev', passwordHash, role: 'pharmacist_reviewer' },
    ],
  });
  for (const p of PERSONAS) {
    const r = await seedPersona(p, sets, passwordHash);
    console.log(`  ${p.email}: ${r.weeks} Weekly Progress weeks (+ earlier answers), ${r.journal} journal entries, ${r.sessions} game sessions, ${r.riskDays} risk days`);
  }
  await seedCohort(sets, passwordHash);
  await modelReports();
  console.log(`Seed complete. All demo accounts use password: ${DEMO_PASSWORD}`);
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(() => prisma.$disconnect());
