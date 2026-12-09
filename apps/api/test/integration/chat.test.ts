import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { setLlm } from '../../src/lib/llm';
import { invalidateKeywordCache, SAFETY_MESSAGE, FALLBACK_MESSAGE } from '../../src/lib/crisisPipeline';
import { CRISIS_KEYWORDS, HELPLINES } from '../../prisma/seed-data';
import { FakeLlm } from '../fakeLlm';
import { api, registerPatient, resetDb } from '../helpers';

let llm: FakeLlm;

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.helpline.createMany({ data: HELPLINES });
  invalidateKeywordCache();
});
beforeEach(() => {
  llm = new FakeLlm();
  setLlm(llm);
});
afterAll(async () => {
  setLlm(undefined);
  await prisma.$disconnect();
});

async function patientWithConversation(opts: { language?: 'en' | 'bn'; safebox?: boolean } = {}) {
  const p = await registerPatient({ emergencyContacts: [{ name: 'Rahim Uddin', relation: 'Brother', phone: '+8801799999999' }] });
  await prisma.patientProfile.update({
    where: { userId: p.user.id },
    data: { displayName: 'Ayesha Rahman', language: opts.language ?? 'en' },
  });
  if (opts.safebox) {
    await prisma.safeboxItemMeta.createMany({
      data: [
        { userId: p.user.id, localItemId: 'n1', kind: 'note', title: 'note' },
        { userId: p.user.id, localItemId: 'p1', kind: 'photo', title: 'beach' },
      ],
    });
  }
  const auth = { Authorization: `Bearer ${p.accessToken}` };
  const conv = await api().post('/api/v1/chat/conversations').set(auth).send({ source: 'mobile' });
  expect(conv.status).toBe(201);
  return { ...p, auth, convId: conv.body.id as string };
}

const send = (auth: Record<string, string>, convId: string, content: string) =>
  api().post(`/api/v1/chat/conversations/${convId}/messages`).set(auth).send({ content });

describe('chat: normal replies', () => {
  it('replies, stores both messages encrypted, and the history is readable from another device', async () => {
    const p = await patientWithConversation();
    const res = await send(p.auth, p.convId, 'Exams are stressing me out');
    expect(res.status).toBe(201);
    expect(res.body.assistantMessage.content).toBe('I hear you. That sounds really hard.');
    expect(res.body).toMatchObject({ riskLevel: 'none', supportEvent: null, safeboxSuggestion: null, fallback: false });

    const rows = await prisma.chatMessage.findMany({ where: { conversationId: p.convId } });
    expect(rows).toHaveLength(2);
    for (const r of rows) expect(r.content.startsWith('enc:v1:')).toBe(true);

    // "Web" reads what "mobile" wrote — same account, same database.
    const login = await api().post('/api/v1/auth/login').send({ email: p.email, password: 'Passw0rd!x' });
    const hist = await api().get(`/api/v1/chat/conversations/${p.convId}`).set('Authorization', `Bearer ${login.body.accessToken}`);
    expect(hist.body.messages.map((m: { role: string; content: string }) => [m.role, m.content])).toEqual([
      ['user', 'Exams are stressing me out'],
      ['assistant', 'I hear you. That sounds really hard.'],
    ]);
  });

  it('sends prior turns as context but never email, phone or contact names', async () => {
    const p = await patientWithConversation();
    await send(p.auth, p.convId, 'first message');
    await send(p.auth, p.convId, 'second message');
    const call = llm.replyCalls.at(-1)!;
    expect(call.history.map((t) => t.content)).toEqual(['first message', 'I hear you. That sounds really hard.']);
    expect(call.message).toBe('second message');
    expect(call.system).toContain('Ayesha');
    expect(call.system).not.toContain('Rahman'); // first name only
    const everything = JSON.stringify(llm.replyCalls) + JSON.stringify(llm.classifyCalls);
    expect(everything).not.toContain(p.email);
    expect(everything).not.toContain('+8801799999999');
    expect(everything).not.toContain('Rahim');
  });

  it('only the owner can read or post to a conversation', async () => {
    const a = await patientWithConversation();
    const b = await registerPatient();
    const auth = { Authorization: `Bearer ${b.accessToken}` };
    expect((await api().get(`/api/v1/chat/conversations/${a.convId}`).set(auth)).status).toBe(404);
    expect((await send(auth, a.convId, 'hi')).status).toBe(404);
  });
});

describe('chat: crisis pipeline (runs before the LLM)', () => {
  it('keyword crisis → fixed safety message, no LLM reply, emergency event + helplines + contact', async () => {
    const p = await patientWithConversation();
    const res = await send(p.auth, p.convId, 'I want to KILL   myself tonight');
    expect(res.status).toBe(201);
    expect(res.body.riskLevel).toBe('crisis');
    expect(res.body.safety).toBe(true);
    expect(res.body.assistantMessage.content).toBe(SAFETY_MESSAGE.en);
    expect(llm.replyCalls).toHaveLength(0);
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'crisis_words' });
    expect(res.body.support.helplines.length).toBeGreaterThan(0);
    expect(res.body.support.emergencyContacts[0].phone).toBe('+8801799999999');
    expect(await prisma.moderationFlag.count({ where: { userId: p.user.id, sourceType: 'chat' } })).toBe(1);
  });

  it('a crisis saves message, emergency event, moderation flag and safety reply together, with correct times', async () => {
    const p = await patientWithConversation();
    const before = Date.now();
    const res = await send(p.auth, p.convId, 'I want to kill myself');
    expect(res.body.safety).toBe(true);
    const msgs = await prisma.chatMessage.findMany({ where: { conversationId: p.convId }, orderBy: { createdAt: 'asc' } });
    expect(msgs.map((m) => [m.role, m.riskLevel, m.crisisFlag])).toEqual([['user', 'crisis', true], ['assistant', 'safety', true]]);
    // Stored in UTC: within a few seconds of now (a timezone slip would be hours off).
    for (const m of msgs) expect(Math.abs(m.createdAt.getTime() - before)).toBeLessThan(10_000);
    const ev = await prisma.supportEvent.findFirstOrThrow({ where: { id: res.body.supportEvent.id } });
    expect(ev).toMatchObject({ level: 'emergency', trigger: 'crisis_words', context: { source: 'chat', messageId: msgs[0].id } });
    expect(await prisma.moderationFlag.count({ where: { sourceId: msgs[0].id, reason: 'crisis' } })).toBe(1);
    // The history reads back decrypted, from another device.
    const conv = await api().get(`/api/v1/chat/conversations/${p.convId}`).set(p.auth);
    expect(conv.body.messages[0].content).toBe('I want to kill myself');
  });

  it('classifier-only crisis (no keyword) is still caught', async () => {
    const p = await patientWithConversation();
    llm.classifier = 'crisis';
    const res = await send(p.auth, p.convId, 'I have been giving my things away and saying goodbye');
    expect(res.body.riskLevel).toBe('crisis');
    // The reply was started in parallel but held back and thrown away: only the safety message is shown.
    expect(res.body.safety).toBe(true);
    expect(res.body.assistantMessage.content).not.toContain('I hear you');
  });

  it('Bangla crisis words get the Bangla safety message', async () => {
    const p = await patientWithConversation({ language: 'bn' });
    const res = await send(p.auth, p.convId, 'আমি আর পারছি না, মরে যেতে চাই');
    expect(res.body.riskLevel).toBe('crisis');
    expect(res.body.assistantMessage.content).toBe(SAFETY_MESSAGE.bn);
  });

  it('if the classifier fails, keyword matching still protects the user', async () => {
    const p = await patientWithConversation();
    llm.classifier = 'throw';
    const res = await send(p.auth, p.convId, 'thinking about suicide');
    expect(res.body.riskLevel).toBe('crisis');
    // A classifier failure never reads as "safe": it counts as concern (support offered), and the reply still comes.
    const ok = await send(p.auth, p.convId, 'had a fine lunch');
    expect(ok.body.riskLevel).toBe('concern');
    expect(ok.body.assistantMessage.content).toBe('I hear you. That sounds really hard.');
  });
});

describe('chat: Safe Box hand-off and failures', () => {
  it('concern → Safe Box suggestion (photo preferred) + support options, normal reply continues', async () => {
    const p = await patientWithConversation({ safebox: true });
    llm.classifier = 'concern';
    const res = await send(p.auth, p.convId, 'I feel like such a burden lately');
    expect(res.body.riskLevel).toBe('concern');
    expect(res.body.safeboxSuggestion).toEqual({ kind: 'photo' });
    expect(res.body.supportEvent).toMatchObject({ level: 'comfort' });
    expect(res.body.support.openSafeBox).toBe(true);
    expect(res.body.assistantMessage.content).toBe('I hear you. That sounds really hard.');
  });

  it('a high daily band triggers the Safe Box even for neutral messages', async () => {
    const p = await patientWithConversation({ safebox: true });
    const today = new Date(); today.setUTCHours(0, 0, 0, 0);
    await prisma.dailyRiskIndex.create({ data: { userId: p.user.id, date: today, score: 80, band: 'high', components: {} } });
    const res = await send(p.auth, p.convId, 'just saying hi');
    expect(res.body.safeboxSuggestion).toEqual({ kind: 'photo' });
  });

  it('Gemini not configured → kind fallback message + support options', async () => {
    setLlm(null);
    const p = await patientWithConversation();
    const res = await send(p.auth, p.convId, 'hello');
    expect(res.status).toBe(201);
    expect(res.body.fallback).toBe(true);
    expect(res.body.assistantMessage.content).toBe(FALLBACK_MESSAGE.en);
    expect(res.body.support.helplines.length).toBeGreaterThan(0);
  });

  it('Gemini failing mid-stream → fallback replaces the partial text', async () => {
    llm.reply = 'throw-midway';
    const p = await patientWithConversation();
    const res = await send(p.auth, p.convId, 'hello');
    expect(res.body.fallback).toBe(true);
    expect(res.body.assistantMessage.content).toBe(FALLBACK_MESSAGE.en);
  });
});

describe('chat: SSE streaming', () => {
  function parseSse(text: string) {
    return text.trim().split('\n\n').map((block) => {
      const ev = /event: (.+)/.exec(block)![1];
      return { event: ev, data: JSON.parse(/data: (.+)/.exec(block)![1]) };
    });
  }

  it('streams meta → deltas → done', async () => {
    const p = await patientWithConversation();
    const res = await api()
      .post(`/api/v1/chat/conversations/${p.convId}/messages`).set(p.auth).set('Accept', 'text/event-stream')
      .send({ content: 'hi there' }).buffer(true).parse((r, cb) => { let s = ''; r.on('data', (c: Buffer) => (s += c)); r.on('end', () => cb(null, s)); });
    expect(res.headers['content-type']).toContain('text/event-stream');
    const events = parseSse(res.body as string);
    expect(events.map((e) => e.event)).toEqual(['meta', 'delta', 'delta', 'done']);
    expect(events[0].data.userMessage.content).toBe('hi there');
    expect(events.filter((e) => e.event === 'delta').map((e) => e.data.text).join('')).toBe('I hear you. That sounds really hard.');
    expect(events[3].data.assistantMessage.content).toBe('I hear you. That sounds really hard.');
  });

  it('streams the safety message for a crisis without calling the LLM', async () => {
    const p = await patientWithConversation();
    const res = await api()
      .post(`/api/v1/chat/conversations/${p.convId}/messages`).set(p.auth).set('Accept', 'text/event-stream')
      .send({ content: 'I want to end my life' }).buffer(true).parse((r, cb) => { let s = ''; r.on('data', (c: Buffer) => (s += c)); r.on('end', () => cb(null, s)); });
    const events = parseSse(res.body as string);
    expect(events[0].data.supportEvent.level).toBe('emergency');
    expect(events.at(-1)!.data.safety).toBe(true);
    expect(llm.replyCalls).toHaveLength(0);
  });
});
