import { afterAll, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { setLlm, type TurnAnalysis } from '../../src/lib/llm';
import { FALLBACK_MESSAGE, SAFETY_MESSAGE, invalidateKeywordCache } from '../../src/lib/crisisPipeline';
import { CRISIS_KEYWORDS } from '../../prisma/seed-data';
import { api, app, registerPatient, resetDb } from '../helpers';
import { FakeLlm } from '../fakeLlm';

let fake: FakeLlm;
const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const analysis = (over: Partial<TurnAnalysis> = {}): TurnAnalysis => ({ emotions: ['neutral'], intensity: 'low', need: 'listening', language: 'en', vague: false, memories: [], ...over });

beforeAll(() => resetDb());
beforeEach(() => {
  fake = new FakeLlm();
  setLlm(fake);
});
afterAll(async () => {
  setLlm(undefined);
  await prisma.$disconnect();
});

async function newChat() {
  const p = await registerPatient();
  const conv = await api().post('/api/v1/chat/conversations').set(as(p)).send({ source: 'mobile' });
  const send = (content: string) => api().post(`/api/v1/chat/conversations/${conv.body.id}/messages`).set(as(p)).send({ content });
  return { p, convId: conv.body.id as string, send };
}

describe('the companion understands before it replies', () => {
  it('the reply instruction carries the spec behaviour, and the language travels as a hint before the newest message', async () => {
    const { send } = await newChat();
    const res = await send('exam kalke, ar kichui porte parchi na');
    expect(res.status).toBe(201);
    const { system, hint } = fake.replyCalls[0];
    // First Banglish message → understood as Bangla, answered in Bangla script.
    expect(hint).toMatch(/Bangla \(Bangla script\)\. They wrote Banglish/);
    for (const rule of ['UNDERSTAND BEFORE YOU ADVISE', 'ONE very small', 'MUSIC', 'ONLY if they have said it', 'Never diagnose', 'Vary your wording', 'LANGUAGE', 'Use আপনি (in Banglish: apni']) {
      expect(system).toContain(rule);
    }
    expect(system).toContain('never mention or quote them');
  });

  it("the classifier's crisis verdict triggers the safety path; the held-back reply never reaches the person", async () => {
    const { send } = await newChat();
    fake.classifier = 'crisis';
    const res = await send('i cant do this anymore, i want it to stop for good');
    expect(res.body).toMatchObject({ safety: true, riskLevel: 'crisis' });
    expect(res.body.assistantMessage.content).not.toContain('I hear you');
  });

  it('if the analysis fails, the person still gets a real reply', async () => {
    const { send } = await newChat();
    fake.analysis = 'throw';
    const res = await send('hey');
    expect(res.body.fallback).toBe(false);
    expect(res.body.assistantMessage.content).toBe('I hear you. That sounds really hard.');
  });
});

describe('music card', () => {
  it('appears when they ask for music or say yes to an offer, with a mood from what they said; never on risky turns', async () => {
    const { send } = await newChat();
    expect((await send('had a long day')).body.musicMood).toBeNull();
    expect((await send('i feel so lonely, can you play some music?')).body.musicMood).toBe('low');

    const b = await newChat();
    fake.reply = ['Would some calm music help right now?'];
    await b.send('exam niye onek tension');
    fake.reply = ['Here is something calm.'];
    expect((await b.send('yes please')).body.musicMood).toBe('anxious');

    const c = await newChat();
    fake.classifier = 'concern';
    expect((await c.send('nothing matters, play a song')).body.musicMood).toBeNull();
    fake.classifier = 'none';
    fake.reply = 'throw';
    expect((await c.send('play a song')).body.musicMood).toBeNull(); // no card on a failed reply
  });

  it('never with the safety message', async () => {
    const { send } = await newChat();
    fake.classifier = 'crisis';
    const res = await send('play me a song, i want it all to end');
    expect(res.body.safety).toBe(true);
    expect(res.body.musicMood ?? null).toBeNull();
  });
});

describe('Bangla and Banglish', () => {
  it('a Banglish crisis message is caught by keywords alone and gets the Bangla safety message', async () => {
    await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS, skipDuplicates: true });
    invalidateKeywordCache();
    const { send } = await newChat();
    fake.classifier = 'throw'; // the AI classifier is down: keywords must still protect
    fake.analysis = 'throw';
    const res = await send('ami ar parchi na, ami morte chai');
    expect(res.body).toMatchObject({ safety: true, riskLevel: 'crisis' });
    expect(res.body.assistantMessage.content).toBe(SAFETY_MESSAGE.bn);
    expect(fake.replyCalls).toHaveLength(0);
  });

  it('stores the detected language and normalises the text (NFC, junk removed, joiners kept)', async () => {
    const { send } = await newChat();
    const res = await send('﻿র‍্যাংকিং দেখে  খুব হতাশ​ লাগছে');
    const row = await prisma.chatMessage.findUniqueOrThrow({ where: { id: res.body.userMessage.id } });
    expect(row.language).toBe('bn');
    expect(res.body.userMessage.content).toBe('র‍্যাংকিং দেখে খুব হতাশ লাগছে');
  });
});

describe('memory across conversations', () => {
  it('remembers what helps them (encrypted), uses it next time, and they can see and delete it', async () => {
    const first = await newChat();
    fake.analysis = analysis({ memories: [{ key: 'stress_relief', fact: 'Listening to music helps them when stressed' }] });
    await first.send('music always helps me when I am stressed');
    await vi.waitFor(async () => expect(await prisma.companionMemory.count({ where: { userId: first.p.user.id } })).toBe(1));

    // Saved just after the response (never delaying it).
    const row = await vi.waitFor(() => prisma.companionMemory.findFirstOrThrow({ where: { userId: first.p.user.id } }));
    expect(row.fact).not.toContain('music'); // stored encrypted

    // A new conversation, days later: the reply instruction knows it.
    const conv2 = await api().post('/api/v1/chat/conversations').set(as(first.p)).send({});
    fake.analysis = analysis({ emotions: ['stress'], need: 'emotional_support' });
    await api().post(`/api/v1/chat/conversations/${conv2.body.id}/messages`).set(as(first.p)).send({ content: "I'm stressed today" });
    expect(fake.replyCalls.at(-1)!.system).toContain('- Listening to music helps them when stressed');

    const list = await api().get('/api/v1/chat/memory').set(as(first.p));
    expect(list.body).toEqual([expect.objectContaining({ fact: 'Listening to music helps them when stressed' })]);
    expect((await api().delete(`/api/v1/chat/memory/${list.body[0].id}`).set(as(first.p))).status).toBe(204);
    expect((await api().get('/api/v1/chat/memory').set(as(first.p))).body).toEqual([]);
  });

  it('a newer statement on the same topic replaces the old one; other people never see it', async () => {
    const a = await newChat();
    fake.analysis = analysis({ memories: [{ key: 'music_taste', fact: 'Likes Bangla rock' }] });
    await a.send('I love Bangla rock');
    await vi.waitFor(async () => expect(await prisma.companionMemory.count({ where: { userId: a.p.user.id } })).toBe(1));
    fake.analysis = analysis({ memories: [{ key: 'music_taste', fact: 'Prefers calm instrumental music lately' }] });
    await a.send('lately only calm instrumental works for me');
    await vi.waitFor(async () => expect((await api().get('/api/v1/chat/memory').set(as(a.p))).body.map((m: { fact: string }) => m.fact)).toEqual(['Prefers calm instrumental music lately']));

    const b = await newChat();
    expect((await api().get('/api/v1/chat/memory').set(as(b.p))).body).toEqual([]);
    const mine = (await api().get('/api/v1/chat/memory').set(as(a.p))).body[0].id;
    expect((await api().delete(`/api/v1/chat/memory/${mine}`).set(as(b.p))).status).toBe(404);
  });

  it('nothing is remembered from a crisis message', async () => {
    const { p, send } = await newChat();
    fake.classifier = 'crisis';
    fake.analysis = analysis({ memories: [{ key: 'hobby', fact: 'Plays guitar' }] });
    const res = await send('I want to end it all, I play guitar but nothing helps');
    expect(res.body.safety).toBe(true);
    expect(await prisma.companionMemory.count({ where: { userId: p.user.id } })).toBe(0);
  });
});

describe('reliable conversation context', () => {
  it('a failed reply never pollutes the context, and the history the model gets alternates cleanly', async () => {
    const { send } = await newChat();
    await send('my exam is tomorrow');
    fake.reply = 'throw';
    const failed = await send('and I have not slept');
    expect(failed.body.fallback).toBe(true);
    fake.reply = ['Okay — ', 'one thing at a time.'];
    await send('what should I do');

    const { history } = fake.replyCalls.at(-1)!;
    expect(history.map((t) => t.role)).toEqual(['user', 'assistant', 'user']);
    expect(history[0].content).toBe('my exam is tomorrow');
    expect(history[2].content).toBe('and I have not slept'); // the user's words are kept…
    expect(JSON.stringify(history)).not.toContain(FALLBACK_MESSAGE.en.slice(0, 30)); // …the fallback text is not
  });

  it('"Try again" regenerates the failed reply without posting the message twice', async () => {
    const { p, convId, send } = await newChat();
    fake.reply = 'throw';
    await send('nobody understands me');
    // Retrying while the model is still down gives another (single) fallback.
    const again = await api().post(`/api/v1/chat/conversations/${convId}/retry`).set(as(p));
    expect(again.status).toBe(201);
    expect(again.body.fallback).toBe(true);

    // Now the model is back.
    fake.reply = ['That sounds really lonely.'];
    const ok = await api().post(`/api/v1/chat/conversations/${convId}/retry`).set(as(p));
    expect(ok.status).toBe(201);
    expect(ok.body).toMatchObject({ fallback: false, assistantMessage: { content: 'That sounds really lonely.' } });
    expect(fake.replyCalls.at(-1)!.message).toBe('nobody understands me');

    const conv = await api().get(`/api/v1/chat/conversations/${convId}`).set(as(p));
    expect(conv.body.messages.map((m: { role: string }) => m.role)).toEqual(['user', 'assistant']);
    // Nothing left to retry once a real reply exists.
    expect((await api().post(`/api/v1/chat/conversations/${convId}/retry`).set(as(p))).status).toBe(409);
  });

  it('works for many consecutive messages and keeps the earlier ones as context', async () => {
    const { send } = await newChat();
    for (let i = 1; i <= 6; i++) {
      const r = await send(`message ${i}`);
      expect(r.status).toBe(201);
      expect(r.body.fallback).toBe(false);
    }
    const last = fake.replyCalls.at(-1)!;
    expect(last.message).toBe('message 6');
    expect(last.history.filter((t) => t.role === 'user').map((t) => t.content)).toEqual(['message 1', 'message 2', 'message 3', 'message 4', 'message 5']);
  });
});

describe('no games from the Companion', () => {
  it('the instructions never offer a game, and replies carry no game suggestion (Safe Box and crisis fields unchanged)', async () => {
    const { send } = await newChat();
    const res = await send('I am so bored, nothing to do');
    expect(res.status).toBe(201);
    const { system } = fake.replyCalls.at(-1)!;
    expect(system).not.toMatch(/BreathSync|Grounding 5-4-3-2-1|Lantern Drift|calming game/i);
    expect(system).toMatch(/Don't suggest the app's games/);
    expect(JSON.stringify(res.body)).not.toMatch(/game/i);
    expect(res.body).toHaveProperty('safeboxSuggestion');
    expect(res.body).toHaveProperty('support');
  });
});

describe('Weekly Progress as private context (never a label)', () => {
  it('the latest Weekly Progress reaches the companion as band, trend and themes in plain words', async () => {
    const { p, send } = await newChat();
    await send('hi');
    expect(fake.replyCalls.at(-1)!.system).not.toMatch(/weekly self-check/); // nothing yet → nothing said

    const set = await prisma.questionSet.create({ data: { type: 'weekly_progress', version: 950, isActive: false, scoringKey: 'wp-v1' } });
    await prisma.checkin.create({
      data: {
        userId: p.user.id, setId: set.id, kind: 'weekly_progress', source: 'web', scoringKey: 'wp-v1', totalScore: 11, band: 'high',
        trend: 'worsening', flags: ['core_mood_signs', 'sleep_change_pattern'], submittedAt: new Date(Date.now() - 2 * 86_400_000),
      },
    });
    await send('I am tired of everything');
    const { system } = fake.replyCalls.at(-1)!;
    expect(system).toMatch(/weekly self-check, their past week was hard — harder than the week before/);
    expect(system).toMatch(/less interest in things or feeling down, unsettled sleep for a few weeks/);
    expect(system).toMatch(/never label or diagnose/);
    expect(system).not.toMatch(/depress|core_mood_signs|11|daily check-in/i);
  });
});

describe('the safety gate (classifier and reply run in parallel)', () => {
  /** Real HTTP server so the order and timing of SSE events can be observed. */
  async function sseRun(content: string) {
    const http = await import('http');
    const p = await registerPatient();
    const conv = await api().post('/api/v1/chat/conversations').set(as(p)).send({});
    const server = http.createServer(app);
    await new Promise<void>((r) => server.listen(0, r));
    const port = (server.address() as { port: number }).port;
    try {
      const res = await fetch(`http://localhost:${port}/api/v1/chat/conversations/${conv.body.id}/messages`, {
        method: 'POST',
        headers: { authorization: `Bearer ${p.accessToken}`, 'content-type': 'application/json', accept: 'text/event-stream' },
        body: JSON.stringify({ content }),
      });
      const events: { ev: string; at: number; data: Record<string, unknown> }[] = [];
      const reader = res.body!.pipeThrough(new TextDecoderStream()).getReader();
      let buf = '';
      for (;;) {
        const { value, done } = await reader.read();
        if (done) break;
        buf += value;
        let i: number;
        while ((i = buf.indexOf('\n\n')) >= 0) {
          const block = buf.slice(0, i);
          buf = buf.slice(i + 2);
          events.push({ ev: /^event: (.*)$/m.exec(block)![1], at: Date.now(), data: JSON.parse(/^data: (.*)$/m.exec(block)![1]) });
        }
      }
      return events;
    } finally {
      await new Promise((r) => server.close(r));
    }
  }

  it('a slow classifier and a fast reply: no reply text is written before the classifier finishes', async () => {
    fake.classifierDelayMs = 400;
    fake.reply = ['Fast ', 'reply.'];
    const events = await sseRun('just a normal day');
    const firstDelta = events.find((e) => e.ev === 'delta')!;
    expect(firstDelta).toBeTruthy();
    expect(firstDelta.at).toBeGreaterThanOrEqual(fake.classifierResolvedAt);
    expect(events.filter((e) => e.ev === 'delta').map((e) => e.data.text).join('')).toBe('Fast reply.');
  });

  it('when the classifier says crisis, the client receives only the safety message', async () => {
    fake.classifierDelayMs = 300;
    fake.classifier = 'crisis';
    fake.reply = ['This reply must never be seen.'];
    const events = await sseRun('i have been giving my things away');
    const text = JSON.stringify(events);
    expect(text).not.toContain('must never be seen');
    expect(events.find((e) => e.ev === 'done')!.data).toMatchObject({ safety: true });
  });

  it('a keyword crisis answers without any model call', async () => {
    await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS, skipDuplicates: true });
    invalidateKeywordCache();
    const { send } = await newChat();
    const res = await send('আমি মরে যেতে চাই');
    expect(res.body).toMatchObject({ safety: true, riskLevel: 'crisis' });
    expect(fake.classifyCalls).toHaveLength(0);
    expect(fake.replyCalls).toHaveLength(0);
  });
});
