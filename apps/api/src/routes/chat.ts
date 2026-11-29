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
import { getLlm, type ChatTurn, type RiskLevel } from '../lib/llm';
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

const HISTORY_TURNS = 20;

export function systemPrompt(ctx: { name: string; goals: string[]; band: string | null; mood: number | null; language: 'en' | 'bn' }) {
  return [
    'You are MindPulse Companion, a warm, non-judgmental wellbeing companion for university students and young adults in Bangladesh.',
    'Use CBT-informed reflective listening: reflect feelings, ask one gentle open question at a time, help notice thoughts vs facts, and keep replies short (2–5 sentences).',
    'You are NOT a therapist or doctor. Never diagnose. Never name prescription drugs or doses. Never give medical instructions.',
    'When it fits, gently suggest a calming game (e.g. BreathSync, Grounding 5-4-3-2-1, Lantern Drift), writing in the journal, or opening their Safe Box.',
    'If the person mentions self-harm or suicide, respond with care and encourage them to contact their trusted person, a helpline or emergency services.',
    `Reply in ${ctx.language === 'bn' ? 'Bangla' : 'English'} unless the person writes in the other language — then match them.`,
    `About the person (private context, do not recite it back): first name "${ctx.name}"; wants help with ${ctx.goals.length ? ctx.goals.join(', ') : 'general wellbeing'}; ` +
      `today feels ${ctx.band === 'high' ? 'like a tougher day' : ctx.band === 'moderate' ? 'steady' : ctx.band === 'low' ? 'like a good stretch' : 'unknown'}; ` +
      `recent mood ${ctx.mood ? `${ctx.mood}/5` : 'unknown'}.`,
  ].join('\n');
}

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
    name: profile?.displayName ?? 'Friend', // first name only — no email/phone/contacts ever
    goals: profile?.helpGoals ?? [],
    band: fresh ? risk!.band : null,
    mood: typeof mood === 'number' ? mood : null,
    language: (profile?.language ?? 'en') as 'en' | 'bn',
    localHour: local.hour,
    safeboxKinds: new Set(safeboxKinds.map((k) => k.kind)),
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
    const { content } = z.object({ content: z.string().trim().min(1).max(4000) }).parse(req.body);
    const wantsStream = (req.header('accept') ?? '').includes('text/event-stream');

    const [assessment, ctx] = await Promise.all([assessText(content), chatContext(userId)]);
    const sb = safeboxSuggestion(assessment.level, ctx.band, ctx.localHour, ctx.safeboxKinds);
    const crisis = assessment.level === 'crisis';

    // Save the user's message and any support event together.
    let supportEvent: SupportEventDto | null = null;
    const userMsg = await prisma.$transaction(async (tx) => {
      const m = await tx.chatMessage.create({
        data: {
          conversationId: conv.id, role: 'user', content: encrypt(content),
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
      const reply = await saveAssistant(conv.id, SAFETY_MESSAGE[ctx.language], true);
      return respond(res, wantsStream, meta, reply, { fallback: false, safety: true });
    }

    const history = await prisma.chatMessage.findMany({
      where: { conversationId: conv.id, id: { not: userMsg.id }, role: { in: ['user', 'assistant'] } },
      orderBy: { createdAt: 'desc' },
      take: HISTORY_TURNS,
    });
    const turns: ChatTurn[] = history.reverse().map((m) => ({ role: m.role as 'user' | 'assistant', content: decrypt(m.content) }));
    const llm = getLlm();

    if (wantsStream) startSse(res, meta);
    let text = '';
    let fallback = false;
    if (!llm) {
      fallback = true;
    } else {
      try {
        for await (const chunk of llm.streamReply(systemPrompt(ctx), turns, content)) {
          text += chunk;
          if (wantsStream) sse(res, 'delta', { text: chunk });
        }
        if (!text.trim()) fallback = true;
      } catch (e) {
        console.warn('LLM reply failed', (e as Error).message);
        fallback = true;
      }
    }
    if (fallback) {
      // Kind fallback + support options; never fail silently.
      text = FALLBACK_MESSAGE[ctx.language];
      if (wantsStream) sse(res, 'reset', { text });
      meta.support ??= await emergencyPayload(userId);
    }
    const reply = await saveAssistant(conv.id, text, false);
    if (wantsStream) {
      sse(res, 'done', { assistantMessage: reply, fallback, support: meta.support });
      return res.end();
    }
    return respond(res, false, meta, reply, { fallback, safety: false });
  }),
);

async function saveAssistant(conversationId: string, text: string, crisis: boolean) {
  const m = await prisma.chatMessage.create({
    data: { conversationId, role: 'assistant', content: encrypt(text), crisisFlag: crisis },
  });
  return messageDto(m);
}

function startSse(res: Response, meta: unknown) {
  res.status(200).set({ 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache, no-transform', Connection: 'keep-alive', 'X-Accel-Buffering': 'no' });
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
