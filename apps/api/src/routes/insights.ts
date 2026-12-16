/**
 * Admin insight & oversight (spec §8 admin area, Phase 6), admin role only:
 *   GET  /admin/analytics                 anonymised aggregates; any figure resting on < 10 people is hidden
 *   GET  /admin/moderation                flagged content, text never included
 *   POST /admin/moderation/:id/reveal     show one flagged item's text — needs a reason, audit-logged
 *   POST /admin/moderation/:id/resolve    mark reviewed / dismissed
 *   GET  /admin/model-reports             training + evaluation reports for the risk model
 *   POST /admin/model-reports/evaluate    re-evaluate the model on this database now
 *   GET  /admin/audit-logs                who changed or opened what
 *   GET  /admin/question-sets             every version of every set
 *   POST /admin/question-sets/:id/versions  new version with edited wording; past answers keep the old one
 *
 * No route here returns a single patient's journal, chat, or answers; patients appear only as a
 * short pseudonym (a hash), never by name or email.
 */
import { Router } from 'express';
import { z } from 'zod';
import { Prisma, type QuestionSetType } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { audit } from '../lib/audit';
import { decrypt, sha256 } from '../lib/crypto';
import { addDays, ymd } from '../lib/time';
import { ensureBundledModelReport, evaluateModel } from '../lib/modelReports';
import { bundledModel } from '../risk/ml';
import { MODEL_VERSION as RULES_VERSION } from '../risk/rules';

const scoreMlEnabled = () => !!bundledModel && process.env.RISK_MODEL !== 'rules' && process.env.RISK_MODEL !== 'rules-v1';
import { musicAnalytics } from './music';

export const insightsRouter = Router();
insightsRouter.use('/admin', requireAuth, requireRole('admin'));

export const MIN_GROUP = 10;
const uuid = z.string().uuid();
/** Null whenever fewer than MIN_GROUP people are behind the number. */
const k = <T>(people: number, value: T): T | null => (people >= MIN_GROUP ? value : null);
const pseudonym = (userId: string | null) => (userId ? `P-${sha256(userId).slice(0, 6).toUpperCase()}` : null);

// ───────────── Analytics ─────────────

insightsRouter.get(
  '/admin/analytics',
  asyncHandler(async (req, res) => {
    const { days } = z.object({ days: z.coerce.number().int().refine((d) => [7, 30, 90].includes(d)).default(30) }).parse(req.query);
    const to = new Date();
    const from = addDays(to, -days);
    const patient = { role: 'patient' as const, status: 'active' as const, deletedAt: null };

    const [patients, active, wpRows, risk, games, chat, weeks, music, wpBands] = await Promise.all([
      prisma.user.count({ where: { ...patient, profile: { onboardedAt: { not: null } } } }),
      prisma.$queryRaw<{ n: bigint }[]>`
        SELECT COUNT(DISTINCT u)::bigint AS n FROM (
          SELECT user_id AS u FROM checkins WHERE submitted_at >= ${from}
          UNION SELECT user_id FROM journal_entries WHERE created_at >= ${from} AND deleted_at IS NULL
          UNION SELECT user_id FROM game_sessions WHERE started_at >= ${from}
          UNION SELECT c.user_id FROM chat_messages m JOIN chat_conversations c ON c.id = m.conversation_id
                WHERE m.role = 'user' AND m.created_at >= ${from}
        ) a`,
      // Weekly Progress done vs the weeks each onboarded patient was due in the period (the first is due a
      // week after onboarding, then weekly).
      prisma.$queryRaw<{ users: bigint; done: bigint; possible: number }[]>`
        SELECT COUNT(*) FILTER (WHERE due_weeks > 0)::bigint AS users,
               COALESCE(SUM(LEAST(done, due_weeks)), 0)::bigint AS done,
               COALESCE(SUM(due_weeks), 0)::float AS possible
        FROM (
          SELECT p.user_id,
                 CASE WHEN p.onboarded_at + interval '7 days' > ${to}::timestamptz THEN 0
                      ELSE FLOOR(EXTRACT(EPOCH FROM (${to}::timestamptz - GREATEST(p.onboarded_at + interval '7 days', ${from}::timestamptz))) / 604800) + 1
                 END AS due_weeks,
                 (SELECT COUNT(*) FROM checkins c
                   WHERE c.user_id = p.user_id AND c.kind = 'weekly_progress' AND NOT c.legacy AND c.submitted_at >= ${from}) AS done
          FROM patient_profiles p
          JOIN users u ON u.id = p.user_id AND u.role = 'patient' AND u.status = 'active' AND u.deleted_at IS NULL
          WHERE p.onboarded_at IS NOT NULL AND p.onboarded_at < ${to}
        ) x`,
      // Each person's most recent band in the period.
      prisma.$queryRaw<{ band: string; n: bigint }[]>`
        SELECT band::text, COUNT(*)::bigint AS n FROM (
          SELECT DISTINCT ON (user_id) user_id, band FROM daily_risk_index
          WHERE date >= ${ymd(from)}::date ORDER BY user_id, date DESC
        ) latest GROUP BY band`,
      prisma.$queryRaw<{ game_id: string; title: string; sessions: bigint; players: bigint; completed: bigint; delta_users: bigint; delta_avg: number | null }[]>`
        SELECT g.id AS game_id, g.title, COUNT(s.id)::bigint AS sessions, COUNT(DISTINCT s.user_id)::bigint AS players,
               COUNT(s.id) FILTER (WHERE s.completed)::bigint AS completed,
               COUNT(DISTINCT s.user_id) FILTER (WHERE s.metrics ? 'frustrationDelta')::bigint AS delta_users,
               (AVG((s.metrics->>'frustrationDelta')::numeric) FILTER (WHERE s.metrics ? 'frustrationDelta'))::float8 AS delta_avg
        FROM games g LEFT JOIN game_sessions s ON s.game_id = g.id AND s.started_at >= ${from}
        GROUP BY g.id, g.title ORDER BY sessions DESC, g.title`,
      prisma.$queryRaw<{ messages: bigint; conversations: bigint; users: bigint; flagged: bigint }[]>`
        SELECT COUNT(*)::bigint AS messages, COUNT(DISTINCT m.conversation_id)::bigint AS conversations,
               COUNT(DISTINCT c.user_id)::bigint AS users, COUNT(*) FILTER (WHERE m.crisis_flag)::bigint AS flagged
        FROM chat_messages m JOIN chat_conversations c ON c.id = m.conversation_id
        WHERE m.role = 'user' AND m.created_at >= ${from}`,
      prisma.$queryRaw<{ week: Date; users: bigint; answers: bigint }[]>`
        SELECT date_trunc('week', submitted_at) AS week, COUNT(DISTINCT user_id)::bigint AS users, COUNT(*)::bigint AS answers
        FROM checkins WHERE kind = 'weekly_progress' AND NOT legacy AND submitted_at >= ${from}
        GROUP BY 1 ORDER BY 1`,
      musicAnalytics(from),
      // Each person's latest Weekly Progress band in the period (never a diagnosis; aggregates only).
      prisma.$queryRaw<{ band: string; n: bigint }[]>`
        SELECT band, COUNT(*)::bigint AS n FROM (
          SELECT DISTINCT ON (user_id) user_id, band FROM checkins
          WHERE kind = 'weekly_progress' AND NOT legacy AND submitted_at >= ${from} ORDER BY user_id, submitted_at DESC
        ) latest GROUP BY band`,
    ]);

    const n = (x: bigint | number | undefined) => Number(x ?? 0);
    const activeUsers = n(active[0]?.n);
    const c = wpRows[0];
    const wpCounts = Object.fromEntries(wpBands.map((r) => [r.band, n(r.n)]));
    const wpTotal = Object.values(wpCounts).reduce((s, x) => s + x, 0);
    const bandCounts = Object.fromEntries(risk.map((r) => [r.band, n(r.n)]));
    const bandTotal = Object.values(bandCounts).reduce((s, x) => s + x, 0);
    const ch = chat[0];
    const musicSessions = music.rows.reduce((s, r) => s + n(r.sessions), 0);

    res.json({
      period: { days, from: from.toISOString(), to: to.toISOString() },
      minGroupSize: MIN_GROUP,
      patients: k(patients, patients),
      activeUsers: k(activeUsers, activeUsers),
      // Share (0–1) of due Weekly Progress weeks that were answered.
      weeklyCompletion: k(n(c?.users), c && c.possible > 0 ? Math.min(1, Math.round((n(c.done) / c.possible) * 1000) / 1000) : 0),
      weeklyBands: k(wpTotal, {
        low: k(wpCounts.low ?? 0, wpCounts.low ?? 0),
        moderate: k(wpCounts.moderate ?? 0, wpCounts.moderate ?? 0),
        high: k(wpCounts.high ?? 0, wpCounts.high ?? 0),
        total: wpTotal,
      }),
      riskBands: k(bandTotal, {
        low: k(bandCounts.low ?? 0, bandCounts.low ?? 0),
        moderate: k(bandCounts.moderate ?? 0, bandCounts.moderate ?? 0),
        high: k(bandCounts.high ?? 0, bandCounts.high ?? 0),
        total: bandTotal,
      }),
      games: games.map((g) => ({
        gameId: g.game_id,
        title: g.title,
        players: k(n(g.players), n(g.players)),
        sessions: k(n(g.players), n(g.sessions)),
        completionRate: k(n(g.players), n(g.sessions) ? Math.round((n(g.completed) / n(g.sessions)) * 1000) / 1000 : 0),
        // Fresh Slash Release: how much "how frustrated or tense" changed after a round (after − before, on 1–5).
        ...(g.game_id === 'fresh_slash' ? { avgFrustrationDelta: k(n(g.delta_users), g.delta_avg == null ? null : Math.round(g.delta_avg * 100) / 100) } : {}),
      })),
      chatbot: k(n(ch?.users), { messages: n(ch?.messages), conversations: n(ch?.conversations), users: n(ch?.users), flagged: n(ch?.flagged) }),
      // Music: which moods people listen for, how often the "after" mood was better, how often the bundled fallback served.
      music: k(music.users, {
        sessions: musicSessions,
        moods: music.rows.map((r) => ({ mood: r.mood, sessions: k(n(r.users), n(r.sessions)) })),
        improvedRate: k(music.answeredUsers, music.answeredCount ? Math.round((music.improvedCount / music.answeredCount) * 1000) / 1000 : 0),
        fallbackRate: musicSessions ? Math.round((music.rows.reduce((s, r) => s + n(r.fallback), 0) / musicSessions) * 1000) / 1000 : 0,
      }),
      weeks: weeks.map((w) => ({ weekStart: ymd(w.week), activeUsers: k(n(w.users), n(w.users)), weeklyProgress: k(n(w.users), n(w.answers)) })),
    });
  }),
);

// ───────────── Moderation ─────────────

const flagDto = (f: { id: string; userId: string | null; sourceType: string; reason: string; status: string; createdAt: Date; updatedAt: Date; reviewedBy: string | null }) => ({
  id: f.id,
  subject: pseudonym(f.userId),
  sourceType: f.sourceType as 'journal' | 'chat' | 'game',
  reason: f.reason,
  status: f.status as 'open' | 'reviewed' | 'dismissed',
  createdAt: f.createdAt,
  resolvedAt: f.status === 'open' ? null : f.updatedAt,
});

insightsRouter.get(
  '/admin/moderation',
  asyncHandler(async (req, res) => {
    const { status } = z.object({ status: z.enum(['open', 'reviewed', 'dismissed']).default('open') }).parse(req.query);
    const rows = await prisma.moderationFlag.findMany({ where: { status }, orderBy: { createdAt: status === 'open' ? 'asc' : 'desc' }, take: 200 });
    res.json(rows.map(flagDto));
  }),
);

async function flaggedText(sourceType: string, sourceId: string) {
  switch (sourceType) {
    case 'journal': {
      const e = await prisma.journalEntry.findUnique({ where: { id: sourceId }, select: { type: true, text: true, deletedAt: true } });
      // Voice notes are private recordings: staff never see them or anything about them.
      return e && !e.deletedAt && e.type === 'text' ? decrypt(e.text) : null;
    }
    case 'chat': {
      const m = await prisma.chatMessage.findUnique({ where: { id: sourceId }, select: { content: true } });
      return m ? decrypt(m.content) : null;
    }
    case 'game': {
      const s = await prisma.gameSession.findUnique({ where: { id: sourceId }, select: { freeText: true } });
      return s ? decrypt(s.freeText) : null;
    }
    default:
      return null;
  }
}

insightsRouter.post(
  '/admin/moderation/:id/reveal',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const { reason } = z.object({ reason: z.string().trim().min(5).max(300) }).parse(req.body);
    const flag = await prisma.moderationFlag.findUnique({ where: { id } });
    if (!flag) throw new HttpError(404, 'Not found', 'not_found');
    const text = await flaggedText(flag.sourceType, flag.sourceId);
    await audit(req, 'reveal', 'moderation_flag', id, { sourceType: flag.sourceType, reason, found: text !== null });
    res.json({ id, text });
  }),
);

insightsRouter.post(
  '/admin/moderation/:id/resolve',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const { status, note } = z.object({ status: z.enum(['reviewed', 'dismissed']), note: z.string().trim().max(300).optional() }).parse(req.body);
    const flag = await prisma.moderationFlag.findUnique({ where: { id } });
    if (!flag) throw new HttpError(404, 'Not found', 'not_found');
    if (flag.status !== 'open') throw new HttpError(409, 'Already resolved', 'already_resolved');
    const row = await prisma.moderationFlag.update({ where: { id }, data: { status, reviewedBy: req.user!.id } });
    await audit(req, status === 'reviewed' ? 'review' : 'dismiss', 'moderation_flag', id, { note });
    res.json(flagDto(row));
  }),
);

// ───────────── Model reports ─────────────

const reportDto = (r: { id: string; modelName: string; version: string; trainedAt: Date; metrics: Prisma.JsonValue; createdAt: Date }) => ({
  id: r.id, modelName: r.modelName, version: r.version, trainedAt: r.trainedAt, metrics: r.metrics, createdAt: r.createdAt,
});

insightsRouter.get(
  '/admin/model-reports',
  asyncHandler(async (_req, res) => {
    await ensureBundledModelReport();
    const [rows, usage] = await Promise.all([
      prisma.modelReport.findMany({ orderBy: { createdAt: 'desc' }, take: 50 }),
      prisma.dailyRiskIndex.groupBy({ by: ['modelVersion'], _count: true, where: { date: { gte: addDays(new Date(), -30) } } }),
    ]);
    res.json({
      // The ML model in use, or the transparent rules when it's switched off (RISK_MODEL=rules) or unavailable.
      active: scoreMlEnabled() ? bundledModel!.version : RULES_VERSION,
      rules: RULES_VERSION,
      usage: usage.map((u) => ({ modelVersion: u.modelVersion, days: u._count })),
      reports: rows.map(reportDto),
    });
  }),
);

insightsRouter.post(
  '/admin/model-reports/evaluate',
  asyncHandler(async (req, res) => {
    const row = await evaluateModel();
    await audit(req, 'evaluate', 'model_report', row.id);
    res.status(201).json(reportDto(row));
  }),
);

// ───────────── Audit log ─────────────

insightsRouter.get(
  '/admin/audit-logs',
  asyncHandler(async (req, res) => {
    const q = z
      .object({
        entityType: z.string().max(60).optional(),
        action: z.string().max(60).optional(),
        before: z.string().datetime().optional(),
        limit: z.coerce.number().int().min(1).max(200).default(50),
      })
      .parse(req.query);
    const rows = await prisma.auditLog.findMany({
      where: {
        ...(q.entityType && { entityType: q.entityType }),
        ...(q.action && { action: q.action }),
        ...(q.before && { createdAt: { lt: new Date(q.before) } }),
      },
      orderBy: { createdAt: 'desc' },
      take: q.limit + 1,
      include: { actor: { select: { email: true, role: true } } },
    });
    const page = rows.slice(0, q.limit);
    const [types, actions] = await Promise.all([
      prisma.auditLog.findMany({ distinct: ['entityType'], select: { entityType: true }, orderBy: { entityType: 'asc' } }),
      prisma.auditLog.findMany({ distinct: ['action'], select: { action: true }, orderBy: { action: 'asc' } }),
    ]);
    res.json({
      items: page.map((r) => ({
        id: r.id,
        createdAt: r.createdAt,
        // Staff are named; a patient acting on their own data shows only as a pseudonym.
        actor: r.actor ? (r.actor.role === 'patient' ? pseudonym(r.actorId) : r.actor.email) : null,
        actorRole: r.actor?.role ?? null,
        action: r.action,
        entityType: r.entityType,
        entityId: r.entityId,
        details: r.details,
      })),
      nextBefore: rows.length > q.limit ? page.at(-1)!.createdAt.toISOString() : null,
      entityTypes: types.map((t) => t.entityType),
      actions: actions.map((a) => a.action),
    });
  }),
);

// ───────────── Question sets (versioned) ─────────────

const setInclude = { questions: { orderBy: { order: 'asc' as const } }, _count: { select: { checkins: true } } };

insightsRouter.get(
  '/admin/question-sets',
  asyncHandler(async (_req, res) => {
    const sets = await prisma.questionSet.findMany({ include: setInclude, orderBy: [{ type: 'asc' }, { version: 'desc' }] });
    const answered = await prisma.assessmentAnswer.groupBy({ by: ['questionId'], _count: true });
    const answeredByQ = new Map(answered.map((a) => [a.questionId, a._count]));
    res.json(
      sets.map((s) => ({
        id: s.id,
        type: s.type,
        version: s.version,
        isActive: s.isActive,
        // Locked scoring for this family of versions (e.g. wp-v1); old daily/weekly sets are legacy.
        scoringKey: s.scoringKey,
        legacy: s.type === 'daily' || s.type === 'weekly',
        createdAt: s.createdAt,
        // How many submissions use this version (check-ins, or assessments for PHQ-9/GAD-7 sets).
        uses: s._count.checkins + Math.max(0, ...s.questions.map((q) => answeredByQ.get(q.id) ?? 0)),
        questions: s.questions.map((q) => ({
          id: q.id, key: q.key, order: q.order, text: q.text, textBn: q.textBn, answerType: q.answerType, options: q.options, isSafetyItem: q.isSafetyItem,
        })),
      })),
    );
  }),
);

const optionEdit = z.object({ value: z.union([z.number(), z.string(), z.boolean()]), label: z.string().trim().min(1).max(120), labelBn: z.string().trim().max(120).optional() });
const versionBody = z.object({
  questions: z.array(
    z.object({
      key: z.string(),
      text: z.string().trim().min(3).max(300),
      textBn: z.string().trim().max(300).nullable().optional(),
      options: z.array(optionEdit).optional(),
    }),
  ),
});

/**
 * Wording edits only. Keys, answer types, option values, order and safety items are fixed because
 * the scoring rules and crisis triggers depend on them; that keeps old and new answers comparable.
 */
insightsRouter.post(
  '/admin/question-sets/:id/versions',
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const body = versionBody.parse(req.body);
    const base = await prisma.questionSet.findUnique({ where: { id }, include: { questions: { orderBy: { order: 'asc' } } } });
    if (!base) throw new HttpError(404, 'Not found', 'not_found');
    if (!base.isActive) throw new HttpError(409, 'Edit the active version', 'not_active');
    const edits = new Map(body.questions.map((q) => [q.key, q]));
    if (edits.size !== base.questions.length || base.questions.some((q) => !edits.has(q.key))) {
      throw new HttpError(422, 'Send every question of the set, matched by key; questions cannot be added or removed', 'questions_mismatch');
    }
    const questions = base.questions.map((q) => {
      const e = edits.get(q.key)!;
      let options = q.options as Prisma.JsonArray | null;
      if (e.options) {
        const old = (options ?? []) as { value: unknown }[];
        if (e.options.length !== old.length || e.options.some((o, i) => o.value !== old[i].value)) {
          throw new HttpError(422, `Options for "${q.key}" must keep the same values in the same order`, 'options_mismatch');
        }
        options = e.options as Prisma.JsonArray;
      }
      return { key: q.key, order: q.order, text: e.text, textBn: e.textBn === undefined ? q.textBn : e.textBn, answerType: q.answerType, options: options ?? Prisma.JsonNull, isSafetyItem: q.isSafetyItem };
    });
    const unchanged = questions.every((q, i) => q.text === base.questions[i].text && q.textBn === base.questions[i].textBn && JSON.stringify(q.options === Prisma.JsonNull ? null : q.options) === JSON.stringify(base.questions[i].options));
    if (unchanged) throw new HttpError(422, 'Nothing changed', 'unchanged');

    const created = await prisma.$transaction(async (tx) => {
      const latest = await tx.questionSet.findFirst({ where: { type: base.type as QuestionSetType }, orderBy: { version: 'desc' } });
      await tx.questionSet.updateMany({ where: { type: base.type, isActive: true }, data: { isActive: false } });
      return tx.questionSet.create({
        // Wording edits keep the scoring key (e.g. wp-v1): keys, order and option scores can't change, so weeks stay comparable.
        data: { type: base.type, version: (latest?.version ?? base.version) + 1, isActive: true, scoringKey: base.scoringKey, questions: { create: questions } },
        include: setInclude,
      });
    });
    await audit(req, 'new_version', 'question_set', created.id, {
      type: created.type,
      from: base.version,
      to: created.version,
      changed: questions.filter((q, i) => q.text !== base.questions[i].text || q.textBn !== base.questions[i].textBn).map((q) => q.key),
    });
    res.status(201).json({ id: created.id, type: created.type, version: created.version, isActive: true });
  }),
);
