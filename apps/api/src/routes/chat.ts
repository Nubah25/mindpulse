/**
 * AI companion (spec §7.4). Server-side proxy only; history lives in PostgreSQL
 * (encrypted) so it carries across devices. The crisis pipeline runs on every
 * user message BEFORE any LLM reply is generated.
 */
import { Router, type Response } from 'express';
import rateLimit, { ipKeyGenerator } from 'express-rate-limit';
import { z } from 'zod';
import type { SafeBoxKind } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { decrypt, encrypt } from '../lib/crypto';
import { assessText, FALLBACK_MESSAGE, SAFETY_MESSAGE } from '../lib/crisisPipeline';
import { normalizeUserText } from '../lib/normalize';
import { detectLanguage, uiLang, type Lang } from '../lib/language';
import { getLlm, prepareHistory, type ChatTurn, type RiskLevel, type TurnAnalysis } from '../lib/llm';
import { companionSystem, turnLanguageHint } from '../lib/companion';
import { loadMemories, rememberFacts } from '../lib/companionMemory';
import { chatTimer, type ReplyStats } from '../lib/timing';
import { createSupportEvent, pushSupportBackup, type SupportEventDto } from '../lib/support';
import { localParts } from '../lib/time';
import { isLateNight } from '../scoring';
import { emergencyPayload } from './support';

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
export function systemPrompt(ctx: { name: string; band: string | null; mood: number | null; language: 'en' | 'bn' }) {
  return companionSystem({ ...ctx, localHour: 12, memories: [] }, null);
}

/** Assistant messages that are not real companion replies; kept out of the model's context. */
const NOT_A_REPLY = new Set(['fallback', 'safety']);
const LEGACY_CANNED = new Set([...Object.values(FALLBACK_MESSAGE), ...Object.values(SAFETY_MESSAGE)]);

const SAFEBOX_PRIORITY: SafeBoxKind[] = ['photo', 'voice', 'note', 'playlist'];

async function chatContext(userId: string) {
  const profile = await prisma.patientProfile.findUnique({ where: { userId } });
  const tz = profile?.timezone ?? 'Asia/Dhaka';
  const local = localParts(tz);
  const [risk, lastDaily, safeboxKinds] = await Promise.all([
    prisma.dailyRiskIndex.findFirst({ where: { userId }, orderBy: { date: 'desc' }, select: { band: true, date: true } }),
    prisma.checkin.findFirst({
      where: { userId, kind: 'daily' },
      orderBy: { submittedAt: 'desc' },
      include: { answers: { include: { question: { select: { key: true } } } } },
    }),
    prisma.safeboxItemMeta.findMany({ where: { userId }, select: { kind: true }, distinct: ['kind'] }),
  ]);
  const mood = lastDaily?.answers.find((a) => a.question.key === 'mood')?.value;
  // Only use the risk band if it is recent (today or yesterday).
  const fresh = risk && Date.now() - risk.date.getTime() < 2 * 86_400_000;
  return {
    name: profile?.displayName?.trim().split(/\s+/)[0] || 'Friend', // first name only — no email/phone/contacts ever
    band: fresh ? risk!.band : null,
    mood: typeof mood === 'number' ? mood : null,
    language: (profile?.language ?? 'en') as 'en' | 'bn',
    localHour: local.hour,
    safeboxKinds: new Set(safeboxKinds.map((k) => k.kind)),
    memories: (await loadMemories(userId)).map(({ key, fact }) => ({ key, fact })),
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

    // Safety check, context, and (in parallel) what the person seems to feel and need.
    const historyRows = await recentTurns(conv.id);
    const [ctx, analysis] = await Promise.all([chatContext(userId).finally(() => timer.mark('db_context_loaded')), analyse(historyRows, content)]);
    timer.mark('classifier_done');
    // Keywords always run; the analysis's risk verdict replaces a separate classifier call when present.
    const assessment = await assessText(content, analysis?.risk);
    timer.mark('keyword_check_done');
    timer.set({ history_messages: historyRows.length, language: analysis?.language ?? null, risk: assessment.level });
    const sb = safeboxSuggestion(assessment.level, ctx.band, ctx.localHour, ctx.safeboxKinds);
    const crisis = assessment.level === 'crisis';

    // Save the user's message and any support event together.
    let supportEvent: SupportEventDto | null = null;
    const userMsg = await prisma.$transaction(async (tx) => {
      const m = await tx.chatMessage.create({
        data: {
          conversationId: conv.id, role: 'user', content: encrypt(content), language: lang,
          riskLevel: assessment.level, crisisFlag: crisis, safeboxItemShown: sb?.kind ?? null,
        },
      });
      if (crisis) {
        supportEvent = await createSupportEvent(tx, userId, { level: 'emergency', trigger: 'crisis_words' }, { source: 'chat', messageId: m.id });
        await tx.moderationFlag.create({ data: { userId, sourceType: 'chat', sourceId: m.id, reason: 'crisis' } });
      } else if (sb) {
        supportEvent = await createSupportEvent(
          tx, userId,
          { level: 'comfort', trigger: sb.lateNight ? 'late_night_distress' : assessment.level === 'concern' ? 'crisis_words' : 'high_daily_risk' },
          { source: 'chat', messageId: m.id },
        );
      }
      await tx.chatConversation.update({ where: { id: conv.id }, data: { updatedAt: new Date() } });
      return m;
    });
    pushSupportBackup(userId, supportEvent);

    const support = crisis || sb ? await emergencyPayload(userId) : null;
    const meta = {
      userMessage: messageDto(userMsg),
      riskLevel: assessment.level,
      supportEvent,
      safeboxSuggestion: sb ? { kind: sb.kind } : null,
      support,
    };

    // Crisis: never call the LLM for a reply — return the fixed safety message.
    if (crisis) {
      const reply = await saveAssistant(conv.id, SAFETY_MESSAGE[uiLang(lang)], 'safety');
      return respond(res, wantsStream, meta, reply, { fallback: false, safety: true });
    }

    // Personal facts they shared (not in a crisis) are remembered for later conversations.
    if (analysis?.memories.length) await rememberFacts(userId, analysis.memories).catch((e) => console.warn('memory save failed', (e as Error).message));

    if (wantsStream) startSse(res, meta);
    const { text, fallback } = await generateReply(res, wantsStream, ctx, analysis, historyRows, content, timer, lang);
    if (fallback) meta.support ??= await emergencyPayload(userId);
    const reply = await saveAssistant(conv.id, text, fallback ? 'fallback' : null);
    if (wantsStream) {
      sse(res, 'done', { assistantMessage: reply, fallback, support: meta.support });
      return res.end();
    }
    return respond(res, false, meta, reply, { fallback, safety: false });
  }),
);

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
  const hint = turnLanguageHint(ctx.replyLanguagePref, recentLangs);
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
