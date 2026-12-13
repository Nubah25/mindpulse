/**
 * AI companion (spec §7.4). Server-side proxy only; history lives in PostgreSQL
 * (encrypted) so it carries across devices. The crisis pipeline runs on every
 * user message BEFORE any LLM reply is generated.
 */
import { randomUUID } from 'crypto';
import { waitUntil } from '@vercel/functions';
import { Router, type Response } from 'express';
import rateLimit, { ipKeyGenerator } from 'express-rate-limit';
import { z } from 'zod';
import { Prisma, type SafeBoxKind } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { assessText, FALLBACK_MESSAGE, keywordAssessment, SAFETY_MESSAGE } from '../lib/crisisPipeline';
import { normalizeUserText } from '../lib/normalize';
import { detectLanguage, uiLang, type Lang } from '../lib/language';
import { getLlm, prepareHistory, type ChatTurn, type RiskLevel, type TurnAnalysis } from '../lib/llm';
import { companionSystem, turnLanguageHint, type CompanionContext } from '../lib/companion';
import { loadMemories, rememberFacts } from '../lib/companionMemory';
import { chatTimer, type ReplyStats } from '../lib/timing';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { localParts } from '../lib/time';
import { isLateNight } from '../scoring';
import { emergencyPayload } from './support';
import { recomputeTodaySafe } from '../risk/engine';
import { moodFromEmotions, moodFromText, wantsMusic } from '../lib/music';

export const chatRouter = Router();
chatRouter.use('/chat', requireAuth);

const chatLimiter = rateLimit({
  windowMs: 60_000,
  limit: process.env.NODE_ENV === 'test' ? 1000 : 20,
  keyGenerator: (req) => req.user?.id ?? ipKeyGenerator(req.ip ?? ''),
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: { error: { code: 'rate_limited', message: 'Let’s slow down a little — try again in a minute.' } },
});

const HISTORY_TURNS = 30; // ≈15 exchanges of context

/** Kept for callers/tests: the companion's full instruction without a per-turn analysis. */
export function systemPrompt(ctx: { name: string; band: string | null; weekly?: CompanionContext['weekly']; language: 'en' | 'bn' }) {
  return companionSystem({ ...ctx, localHour: 12, memories: [] }, null);
}

/** Assistant messages that are not real companion replies; kept out of the model's context. */
const NOT_A_REPLY = new Set(['fallback', 'safety']);
const LEGACY_CANNED = new Set([...Object.values(FALLBACK_MESSAGE), ...Object.values(SAFETY_MESSAGE)]);

const SAFEBOX_PRIORITY: SafeBoxKind[] = ['photo', 'voice', 'note', 'playlist'];

async function chatContext(userId: string) {
  // One parallel round trip instead of three sequential ones (each costs ~0.5 s from a serverless host).
  const [profile, risk, lastWeek, safeboxKinds, memories] = await Promise.all([
    prisma.patientProfile.findUnique({ where: { userId } }),
    prisma.dailyRiskIndex.findFirst({ where: { userId }, orderBy: { date: 'desc' }, select: { band: true, date: true } }),
    // Their latest Weekly Progress, if from the last 3 weeks (band, trend and pattern flags only).
    prisma.checkin.findFirst({
      where: { userId, kind: 'weekly_progress', legacy: false, submittedAt: { gte: new Date(Date.now() - 21 * 86_400_000) } },
      orderBy: { submittedAt: 'desc' },
      select: { band: true, trend: true, flags: true },
    }),
    prisma.safeboxItemMeta.findMany({ where: { userId }, select: { kind: true }, distinct: ['kind'] }),
    loadMemories(userId),
  ]);
  const local = localParts(profile?.timezone ?? 'Asia/Dhaka');
  // Only use the risk band if it is recent (today or yesterday).
  const fresh = risk && Date.now() - risk.date.getTime() < 2 * 86_400_000;
  return {
    name: profile?.displayName?.trim().split(/\s+/)[0] || 'Friend', // first name only — no email/phone/contacts ever
    band: fresh ? risk!.band : null,
    weekly: lastWeek ? { band: lastWeek.band, trend: lastWeek.trend, flags: lastWeek.flags } : null,
    language: (profile?.language ?? 'en') as 'en' | 'bn',
    localHour: local.hour,
    safeboxKinds: new Set(safeboxKinds.map((k) => k.kind)),
    memories: memories.map(({ key, fact }) => ({ key, fact })),
    replyLanguagePref: profile?.replyLanguagePref ?? 'auto',
  };
}

/** Safe Box hand-off: concern, a high daily band, or late-night distress. */
export function safeboxSuggestion(level: RiskLevel, band: string | null, localHour: number, kinds: Set<SafeBoxKind>) {
  // Any distress (concern/crisis) or a high daily band triggers it; late night only changes the trigger label.
  if (level === 'none' && band !== 'high') return null;
  return {
    kind: SAFEBOX_PRIORITY.find((k) => kinds.has(k)) ?? null, // the client picks a matching local item
    lateNight: isLateNight(localHour) && level !== 'none',
  };
}

async function ownConversation(id: string, userId: string) {
  const conv = await prisma.chatConversation.findUnique({ where: { id } });
  if (!conv || conv.userId !== userId) throw new HttpError(404, 'Conversation not found', 'not_found');
  return conv;
}

const messageDto = (m: { id: string; role: string; content: string; createdAt: Date; crisisFlag: boolean; safeboxItemShown: string | null }) => ({
  id: m.id,
  role: m.role,
  content: decrypt(m.content),
  createdAt: m.createdAt,
  crisisFlag: m.crisisFlag,
  safeboxItemShown: m.safeboxItemShown,
});

chatRouter.post(
  '/chat/conversations',
  asyncHandler(async (req, res) => {
    const { source } = z.object({ source: z.enum(['mobile', 'web']).default('web') }).parse(req.body ?? {});
    const conv = await prisma.chatConversation.create({ data: { userId: req.user!.id, source } });
    res.status(201).json({ id: conv.id, startedAt: conv.startedAt, source: conv.source });
  }),
);

chatRouter.get(
  '/chat/conversations',
  asyncHandler(async (req, res) => {
    const convs = await prisma.chatConversation.findMany({
      where: { userId: req.user!.id },
      orderBy: { updatedAt: 'desc' },
      take: 20,
      select: { id: true, startedAt: true, updatedAt: true, source: true, _count: { select: { messages: true } } },
    });
    res.json(convs.map((c) => ({ id: c.id, startedAt: c.startedAt, updatedAt: c.updatedAt, source: c.source, messageCount: c._count.messages })));
  }),
);

chatRouter.get(
  '/chat/conversations/:id',
  asyncHandler(async (req, res) => {
    const conv = await ownConversation(z.string().uuid().parse(req.params.id), req.user!.id);
    const messages = await prisma.chatMessage.findMany({ where: { conversationId: conv.id }, orderBy: { createdAt: 'asc' } });
    res.json({ id: conv.id, startedAt: conv.startedAt, source: conv.source, messages: messages.map(messageDto) });
  }),
);

chatRouter.post(
  '/chat/conversations/:id/messages',
  chatLimiter,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const conv = await ownConversation(z.string().uuid().parse(req.params.id), userId);
    const { content } = z.object({ content: z.string().transform(normalizeUserText).pipe(z.string().min(1).max(4000)) }).parse(req.body);
    const lang: Lang = detectLanguage(content);
    const wantsStream = (req.header('accept') ?? '').includes('text/event-stream');
    const timer = chatTimer('message');
    res.on('close', () => { timer.mark('response_closed'); timer.log(); });

    // 1. Keywords — in memory, a few ms. A crisis word answers at once: no model call at all.
    const keyword = await keywordAssessment(content);
    timer.mark('keyword_check_done');
    if (keyword.level === 'crisis') {
      timer.set({ language: lang, risk: 'crisis', via: 'keywords' });
      return crisisResponse(res, wantsStream, { userId, convId: conv.id, content, lang, ctx: chatContext(userId) });
    }

    // 2. Context, in one parallel round.
    const [historyRows, ctx] = await Promise.all([recentTurns(conv.id), chatContext(userId)]);
    timer.mark('db_context_loaded');
    timer.set({ history_messages: historyRows.length });

    // 3. The classifier and the reply start together; the reply is held back (gated) until the classifier
    //    clears it. Memory extraction runs alongside and never delays the reply.
    const verdict = classify(content);
    const reply = startGatedReply(ctx, historyRows, content, lang, timer);
    const memoryP = mightShareSomethingAboutThemselves(content) ? analyse(historyRows, content) : Promise.resolve(null);
    let analysisSoFar: TurnAnalysis | null = null; // whatever the analysis has said by the time the reply is done
    void memoryP.then((a) => { analysisSoFar = a; });
    const first = await verdict.first;
    timer.mark('classifier_done');
    const assessment = await assessText(content, first); // keywords + classifier (timeout/error → concern)
    timer.set({ risk: assessment.level, classifier: first ?? 'unavailable' });
    if (assessment.level === 'crisis') {
      reply.cancel(); // throw the held-back reply away — the person only ever sees the safety message
      return crisisResponse(res, wantsStream, { userId, convId: conv.id, content, lang, ctx });
    }

    // 4. Cleared: save the message (and any comfort support event) while the reply streams.
    const sb = safeboxSuggestion(assessment.level, ctx.band, ctx.localHour, ctx.safeboxKinds);
    const userMsgId = randomUUID();
    const createdAt = new Date();
    const writes = prisma.$transaction(async (tx) => {
      const m = await tx.chatMessage.create({
        data: { id: userMsgId, createdAt, conversationId: conv.id, role: 'user', content: encrypt(content), language: lang, riskLevel: assessment.level, crisisFlag: false, safeboxItemShown: sb?.kind ?? null },
      });
      const ev = sb
        ? await createSupportEvent(tx, userId, { level: 'comfort', trigger: sb.lateNight ? 'late_night_distress' : assessment.level === 'concern' ? 'crisis_words' : 'high_daily_risk' }, { source: 'chat', messageId: m.id })
        : null;
      await tx.chatConversation.update({ where: { id: conv.id }, data: { updatedAt: new Date() } });
      return { m, ev };
    });
    const supportP = sb ? emergencyPayload(userId) : Promise.resolve(null);
    const userMessage = { id: userMsgId, role: 'user', content, createdAt, crisisFlag: false, safeboxItemShown: sb?.kind ?? null };
    const meta = { userMessage, riskLevel: assessment.level as RiskLevel, supportEvent: null as SupportEventDto | null, safeboxSuggestion: sb ? { kind: sb.kind } : null, support: null as Awaited<ReturnType<typeof emergencyPayload>> | null };

    let sentAny = false;
    if (wantsStream) {
      startSse(res, meta);
      reply.release((chunk) => {
        sentAny = true;
        sse(res, 'delta', { text: chunk });
        timer.mark('first_byte_sent_to_client');
      });
    }
    let { text, fallback } = await reply.done;
    if (fallback) {
      text = FALLBACK_MESSAGE[ctx.replyLanguagePref === 'en' ? 'en' : ctx.replyLanguagePref === 'bn' ? 'bn' : uiLang(lang)];
      if (wantsStream) sse(res, sentAny ? 'reset' : 'delta', { text });
    }
    timer.set({ model: reply.stats.model ?? null, input_tokens: reply.stats.inputTokens ?? null, output_tokens: reply.stats.outputTokens ?? null, fallback, language: lang, reply_language: reply.hint.replace('Reply language for this turn: ', '').split(/[.(—]/)[0].trim() });

    const { ev } = await writes;
    meta.supportEvent = ev;
    pushSupportBackup(userId, ev);
    meta.support = await supportP;
    if (fallback) meta.support ??= await emergencyPayload(userId);

    // Safety net: if the classifier timed out (treated as concern) but then says crisis, still open
    // Emergency Support — an emergency event shows it on Today and pushes it to their phone.
    const late = await verdict.late;
    if (first === undefined && late === 'crisis') {
      meta.riskLevel = 'crisis';
      meta.supportEvent = await prisma.$transaction(async (tx) => {
        await tx.moderationFlag.create({ data: { userId, sourceType: 'chat', sourceId: userMsgId, reason: 'crisis' } });
        return createSupportEvent(tx, userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'chat', messageId: userMsgId, late: true });
      });
      pushSupportBackup(userId, meta.supportEvent);
      meta.support = await emergencyPayload(userId);
    }

    // Preferences they shared are remembered for later conversations — after the response, never delaying it.
    // waitUntil keeps a serverless function alive until this finishes (a plain promise elsewhere).
    waitUntil(
      memoryP
        .then((memory) => (memory?.memories.length ? rememberFacts(userId, memory.memories) : undefined))
        .catch((e) => console.warn('memory save failed', (e as Error).message)),
    );
    // Chat is a risk-index signal (the classifier's verdict only, never the text): refresh today's index.
    waitUntil(writes.then(() => recomputeTodaySafe(userId)).catch(() => undefined));

    // A music card (a mood mix the app can play) — only when they asked for music or said yes to the
    // companion's offer, and never on a risky turn.
    const musicMood = musicCard(content, historyRows, meta.riskLevel, fallback, analysisSoFar);

    const saved = await saveAssistant(conv.id, text, fallback ? 'fallback' : null);
    if (wantsStream) {
      sse(res, 'done', { assistantMessage: saved, fallback, support: meta.support, supportEvent: meta.supportEvent, riskLevel: meta.riskLevel, musicMood });
      return res.end();
    }
    return res.status(201).json({ ...meta, userMessage: { ...userMessage, createdAt: createdAt.toISOString() }, assistantMessage: saved, fallback, safety: false, musicMood });
  }),
);

/**
 * Crisis: save everything FIRST, then send only the safety message. All writes — the person's message, the
 * emergency support event, the moderation flag, the safety reply and the conversation's timestamp — go in ONE
 * SQL statement (data-modifying CTEs run atomically, all or nothing): one database round trip instead of six.
 */
async function crisisResponse(
  res: Response, wantsStream: boolean,
  a: { userId: string; convId: string; content: string; lang: Lang; ctx: Awaited<ReturnType<typeof chatContext>> | Promise<Awaited<ReturnType<typeof chatContext>>> },
) {
  const [ctx, support] = await Promise.all([a.ctx, emergencyPayload(a.userId)]);
  const safetyText = SAFETY_MESSAGE[ctx.replyLanguagePref === 'en' ? 'en' : ctx.replyLanguagePref === 'bn' ? 'bn' : uiLang(a.lang)];
  const [userMsgId, eventId, replyId] = [randomUUID(), randomUUID(), randomUUID()];
  const t0 = new Date();
  const t1 = new Date(t0.getTime() + 1); // the reply sorts after the message
  const utc = (d: Date) => Prisma.sql`(${d.toISOString()}::timestamptz AT TIME ZONE 'UTC')`;
  await prisma.$executeRaw`
    WITH um AS (
      INSERT INTO chat_messages (id, conversation_id, role, content, risk_level, crisis_flag, language, created_at, updated_at)
      VALUES (${userMsgId}::uuid, ${a.convId}::uuid, 'user'::"ChatRole", ${encrypt(a.content)}, 'crisis', true, ${a.lang}, ${utc(t0)}, ${utc(t0)})
      RETURNING id
    ), ev AS (
      INSERT INTO support_events (id, user_id, trigger, level, context, created_at, updated_at)
      VALUES (${eventId}::uuid, ${a.userId}::uuid, 'crisis_words'::"SupportTrigger", 'emergency'::"SupportLevel",
              ${JSON.stringify({ source: 'chat', messageId: userMsgId })}::jsonb, ${utc(t0)}, ${utc(t0)})
      RETURNING id
    ), fl AS (
      INSERT INTO moderation_flags (id, user_id, source_type, source_id, reason, created_at, updated_at)
      VALUES (gen_random_uuid(), ${a.userId}::uuid, 'chat', ${userMsgId}::uuid, 'crisis', ${utc(t0)}, ${utc(t0)})
      RETURNING id
    ), am AS (
      INSERT INTO chat_messages (id, conversation_id, role, content, risk_level, crisis_flag, created_at, updated_at)
      VALUES (${replyId}::uuid, ${a.convId}::uuid, 'assistant'::"ChatRole", ${encrypt(safetyText)}, 'safety', true, ${utc(t1)}, ${utc(t1)})
      RETURNING id
    )
    UPDATE chat_conversations SET updated_at = ${utc(t1)} WHERE id = ${a.convId}::uuid`;
  const supportEvent: SupportEventDto = { id: eventId, trigger: 'crisis_words', level: 'emergency', createdAt: t0.toISOString() };
  pushSupportBackup(a.userId, supportEvent);
  const sb = safeboxSuggestion('crisis', ctx.band, ctx.localHour, ctx.safeboxKinds);
  const meta = {
    userMessage: { id: userMsgId, role: 'user', content: a.content, createdAt: t0, crisisFlag: true, safeboxItemShown: null },
    riskLevel: 'crisis',
    supportEvent,
    safeboxSuggestion: sb ? { kind: sb.kind } : null,
    support,
  };
  const reply = { id: replyId, role: 'assistant', content: safetyText, createdAt: t1, crisisFlag: true, safeboxItemShown: null };
  return respond(res, wantsStream, meta, reply, { fallback: false, safety: true });
}

/** Max time the reply waits for the classifier; a timeout counts as concern (support offered). */
const CLASSIFIER_TIMEOUT_MS = Number(process.env.CLASSIFIER_TIMEOUT_MS ?? 4000);

/**
 * The model's risk verdict. `first` resolves within CLASSIFIER_TIMEOUT_MS (undefined on timeout or error →
 * the pipeline treats it as concern; null when no model is configured → keywords decide). `late` is the
 * eventual answer (bounded), used to catch a crisis the timeout let through.
 */
function classify(content: string): { first: Promise<RiskLevel | null | undefined>; late: Promise<RiskLevel | null | undefined> } {
  const llm = getLlm();
  if (!llm) return { first: Promise.resolve(null), late: Promise.resolve(null) };
  const call = llm.classifyRisk(content).catch((e) => {
    console.warn('crisis classifier failed', (e as Error).message);
    return undefined;
  });
  const timeout = <T>(ms: number, v: T) => new Promise<T>((r) => setTimeout(() => r(v), ms));
  return { first: Promise.race([call, timeout(CLASSIFIER_TIMEOUT_MS, undefined)]), late: Promise.race([call, timeout(15_000, undefined)]) };
}

/**
 * Starts generating the reply immediately but holds every word back until release() — the safety gate:
 * nothing reaches the person before the crisis check has cleared the message.
 */
function startGatedReply(ctx: Awaited<ReturnType<typeof chatContext>>, history: Awaited<ReturnType<typeof recentTurns>>, message: string, lang: Lang, timer: ReturnType<typeof chatTimer>) {
  const llm = getLlm();
  const chunks: string[] = [];
  const out: { send: ((c: string) => void) | null } = { send: null };
  let cancelled = false;
  const stats: ReplyStats = {};
  const recentLangs = [...history.filter((t) => t.role === 'user').map((t) => t.language ?? detectLanguage(t.content)).slice(-2), lang];
  const hint = turnLanguageHint(ctx.replyLanguagePref, recentLangs, (message.match(/[\p{L}\p{M}]+/gu) ?? []).length);
  const done = (async () => {
    if (!llm) return { text: '', fallback: true };
    try {
      timer.mark('gemini_request_sent');
      const system = companionSystem({ ...ctx, continuing: history.length > 0 }, null);
      for await (const chunk of llm.streamReply(system, prepareHistory(history.map(({ role, content }) => ({ role, content }))), message, stats, hint)) {
        if (cancelled) break;
        timer.mark('gemini_first_token');
        chunks.push(chunk);
        out.send?.(chunk);
      }
      timer.mark('gemini_done');
      const text = chunks.join('').trim();
      return { text, fallback: cancelled || !text };
    } catch (e) {
      console.warn('LLM reply failed', (e as Error).message);
      return { text: '', fallback: true };
    }
  })();
  return {
    done,
    stats,
    hint,
    cancel() {
      cancelled = true;
    },
    /** Sends what's been held back so far, then every new chunk as it arrives. */
    release(fn: (c: string) => void) {
      for (const c of chunks) fn(c);
      out.send = fn;
    },
  };
}

/**
 * Memory extraction costs a model call, so it only runs when the message looks like it shares something
 * lasting about the person (what helps them, likes, routines, faith) — in English, Bangla or Banglish.
 */
export function mightShareSomethingAboutThemselves(text: string) {
  return /\b(i (usually|always|often|love|like|enjoy|prefer|pray)|helps? me|works for me|my (favou?rite|routine|hobby)|i go to|i play|i listen|calms? me|music|song|gym|pray|namaz|salah|dua)\b|valo lage|bhalo lage|pochondo|pochhondo|shuni|gaan|namaj|ভালো লাগে|পছন্দ|শুনি|গান|নামাজ|দোয়া|সাহায্য করে|শান্ত/i.test(text);
}

/**
 * "Try again" after a reply failed: regenerates the reply to the person's last message without
 * posting it twice. Only the newest reply can be retried, and only if it was a fallback.
 */
chatRouter.post(
  '/chat/conversations/:id/retry',
  chatLimiter,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const conv = await ownConversation(z.string().uuid().parse(req.params.id), userId);
    const [last, prev] = await prisma.chatMessage.findMany({ where: { conversationId: conv.id }, orderBy: { createdAt: 'desc' }, take: 2 });
    if (!last || last.role !== 'assistant' || last.riskLevel !== 'fallback' || !prev || prev.role !== 'user') {
      throw new HttpError(409, 'Only a reply that failed can be retried', 'nothing_to_retry');
    }
    await prisma.chatMessage.delete({ where: { id: last.id } });
    const content = decrypt(prev.content);
    const historyRows = (await recentTurns(conv.id)).filter((t) => t.id !== prev.id);
    const [ctx, analysis] = await Promise.all([chatContext(userId), analyse(historyRows, content)]);
    const wantsStream = (req.header('accept') ?? '').includes('text/event-stream');
    const meta = { userMessage: messageDto(prev), riskLevel: prev.riskLevel, supportEvent: null, safeboxSuggestion: null, support: null as Awaited<ReturnType<typeof emergencyPayload>> | null };
    if (wantsStream) startSse(res, meta);
    const { text, fallback } = await generateReply(res, wantsStream, ctx, analysis, historyRows, content, chatTimer('retry'));
    if (fallback) meta.support = await emergencyPayload(userId);
    const reply = await saveAssistant(conv.id, text, fallback ? 'fallback' : null);
    if (wantsStream) {
      sse(res, 'done', { assistantMessage: reply, fallback, support: meta.support });
      return res.end();
    }
    return res.status(201).json({ ...meta, assistantMessage: reply, fallback, safety: false });
  }),
);

/** The conversation so far as model turns: real replies only (no fallback or safety texts), oldest first. */
async function recentTurns(conversationId: string) {
  const rows = await prisma.chatMessage.findMany({
    where: { conversationId, role: { in: ['user', 'assistant'] } },
    orderBy: { createdAt: 'desc' },
    take: HISTORY_TURNS,
  });
  return rows
    .reverse()
    .map((m) => ({ id: m.id, role: m.role as 'user' | 'assistant', content: decrypt(m.content), riskLevel: m.riskLevel, language: (m.language ?? null) as Lang | null }))
    .filter((m) => !(m.role === 'assistant' && (NOT_A_REPLY.has(m.riskLevel ?? '') || LEGACY_CANNED.has(m.content))));
}

/** The mood for the chat's music card, or null for no card. Never for concern/crisis turns or failed replies. */
export function musicCard(content: string, history: { role: string; content: string }[], risk: RiskLevel, fallback: boolean, a: TurnAnalysis | null) {
  if (risk !== 'none' || fallback) return null;
  const lastAssistant = [...history].reverse().find((m) => m.role === 'assistant')?.content ?? null;
  if (!wantsMusic(content, lastAssistant)) return null;
  // The model's reading if it is already there (never waited for); otherwise a local word check.
  if (a?.emotions.length && !a.emotions.includes('neutral')) return moodFromEmotions(a.emotions);
  const userTexts = [content, ...history.filter((m) => m.role === 'user').map((m) => m.content).reverse().slice(0, 4)];
  return moodFromText(...userTexts) ?? 'neutral';
}

/** Emotion / need / language reading for the newest message. Never blocks a reply if it fails. */
async function analyse(history: ChatTurn[], message: string): Promise<TurnAnalysis | null> {
  const llm = getLlm();
  if (!llm) return null;
  try {
    // Never let the analysis eat the reply's time on a serverless host: give up after 10 s.
    return await Promise.race([
      llm.analyzeTurn(prepareHistory(history.map(({ role, content }) => ({ role, content }))), message),
      new Promise<never>((_, reject) => setTimeout(() => reject(new Error('analysis timeout')), 10_000)),
    ]);
  } catch (e) {
    console.warn('turn analysis failed; replying without it', (e as Error).message);
    return null;
  }
}

/** Streams (or collects) the companion's reply; falls back to a kind fixed message if the model fails. */
async function generateReply(
  res: Response, wantsStream: boolean, ctx: Awaited<ReturnType<typeof chatContext>>, analysis: TurnAnalysis | null,
  history: { role: 'user' | 'assistant'; content: string; language?: Lang | null }[], message: string, timer: ReturnType<typeof chatTimer>,
  lang: Lang = detectLanguage(message),
) {
  // Language for this reply: the person's setting, else how they've been writing (last 3 messages).
  const recentLangs = [...history.filter((t) => t.role === 'user').map((t) => t.language ?? detectLanguage(t.content)).slice(-2), lang];
  const hint = turnLanguageHint(ctx.replyLanguagePref, recentLangs, (message.match(/[\p{L}\p{M}]+/gu) ?? []).length);
  timer.set({ language: lang, reply_language: hint.replace('Reply language for this turn: ', '').split(/[.(—]/)[0].trim() });
  const llm = getLlm();
  let text = '';
  let fallback = !llm;
  const stats: ReplyStats = {};
  if (llm) {
    try {
      const system = companionSystem({ ...ctx, continuing: history.length > 0 }, analysis);
      timer.mark('gemini_request_sent');
      for await (const chunk of llm.streamReply(system, prepareHistory(history.map(({ role, content }) => ({ role, content }))), message, stats, hint)) {
        timer.mark('gemini_first_token');
        text += chunk;
        if (wantsStream) {
          sse(res, 'delta', { text: chunk });
          timer.mark('first_byte_sent_to_client');
        }
      }
      timer.mark('gemini_done');
      if (!text.trim()) fallback = true;
    } catch (e) {
      console.warn('LLM reply failed', (e as Error).message);
      fallback = true;
    }
  }
  if (fallback) {
    // Kind fallback + support options; never fail silently. The client offers "Try again".
    text = FALLBACK_MESSAGE[ctx.replyLanguagePref === 'en' ? 'en' : ctx.replyLanguagePref === 'bn' ? 'bn' : uiLang(lang)];
    if (wantsStream) sse(res, 'reset', { text });
  }
  timer.set({ model: stats.model ?? null, input_tokens: stats.inputTokens ?? null, output_tokens: stats.outputTokens ?? null, fallback });
  return { text: text.trim(), fallback };
}

// ───────────── What the companion remembers (shown in Settings) ─────────────

chatRouter.get(
  '/chat/memory',
  asyncHandler(async (req, res) => {
    res.json((await loadMemories(req.user!.id)).map(({ id, fact, updatedAt }) => ({ id, fact, updatedAt })));
  }),
);

chatRouter.delete(
  '/chat/memory/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const { count } = await prisma.companionMemory.deleteMany({ where: { id, userId: req.user!.id } });
    if (!count) throw new HttpError(404, 'Not found', 'not_found');
    res.status(204).end();
  }),
);

chatRouter.delete(
  '/chat/memory',
  asyncHandler(async (req, res) => {
    await prisma.companionMemory.deleteMany({ where: { userId: req.user!.id } });
    res.status(204).end();
  }),
);

async function saveAssistant(conversationId: string, text: string, kind: 'safety' | 'fallback' | null) {
  const m = await prisma.chatMessage.create({
    // riskLevel marks replies that aren't the companion's own words, so they stay out of its context.
    data: { conversationId, role: 'assistant', content: encrypt(text), crisisFlag: kind === 'safety', riskLevel: kind },
  });
  return messageDto(m);
}

function startSse(res: Response, meta: unknown) {
  res.status(200).set({ 'Content-Type': 'text/event-stream; charset=utf-8', 'Cache-Control': 'no-cache, no-transform', Connection: 'keep-alive', 'X-Accel-Buffering': 'no' });
  res.flushHeaders();
  sse(res, 'meta', meta);
  // Heartbeat: an SSE comment every 15 s keeps proxies and mobile networks from closing a quiet stream.
  const beat = setInterval(() => res.write(': ping\n\n'), 15_000);
  res.on('close', () => clearInterval(beat));
}

function sse(res: Response, event: string, data: unknown) {
  res.write(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`);
}

function respond(res: Response, stream: boolean, meta: object, reply: ReturnType<typeof messageDto>, flags: { fallback: boolean; safety: boolean }) {
  if (stream) {
    startSse(res, meta);
    sse(res, 'delta', { text: reply.content });
    sse(res, 'done', { assistantMessage: reply, ...flags, support: (meta as { support: unknown }).support });
    return res.end();
  }
  return res.status(201).json({ ...meta, assistantMessage: reply, ...flags });
}
