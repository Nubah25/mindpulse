import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';
import { execFileSync } from 'child_process';
import ffmpegPath from 'ffmpeg-static';
import { prisma } from '../../src/lib/prisma';
import { setLlm, type Llm } from '../../src/lib/llm';
import { encrypt } from '../../src/lib/crypto';
import { signAudioToken } from '../../src/lib/audioUrl';
import { retryStorageDeletions, storage } from '../../src/lib/storage';
import { invalidateKeywordCache } from '../../src/lib/crisisPipeline';
import { CRISIS_KEYWORDS, HELPLINES } from '../../prisma/seed-data';
import { computeDailyRisk } from '../../src/risk/engine';
import { addDays, dateOnly, localParts, ymd } from '../../src/lib/time';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const fixture = (name: string) => fs.readFileSync(path.join(__dirname, '../fixtures/audio', name));
const sha = (b: Buffer) => crypto.createHash('sha256').update(b).digest('hex');
const M4A = fixture('note.m4a');
const WEBM = fixture('note.webm');
const FRAG = fixture('note-fragmented.mp4');

/** Every call to the language model is recorded; none may come from a voice note itself. */
const llmCalls: string[] = [];
const spyLlm: Llm = {
  classifyRisk: async (t) => { llmCalls.push(`classifyRisk:${t}`); return 'none'; },
  analyzeTurn: async () => { llmCalls.push('analyzeTurn'); throw new Error('unused'); },
  // eslint-disable-next-line require-yield
  streamReply: async function* () { llmCalls.push('streamReply'); throw new Error('unused'); },
  gentleSummary: async () => { llmCalls.push('gentleSummary'); return ''; },
};

function upload(p: { accessToken: string }, audio: Buffer, fields: Record<string, string | number> = {}, file = { filename: 'note.m4a', contentType: 'audio/mp4' }) {
  const req = api().post('/api/v1/journal/voice').set(as(p)).attach('audio', audio, file);
  const all = { clientEntryId: crypto.randomUUID(), durationMs: 3000, recordedAt: new Date().toISOString(), sha256: sha(audio), ...fields };
  for (const [k, v] of Object.entries(all)) req.field(k, String(v));
  return req;
}

/** Fetches the audio for an entry the way a browser does: get a signed URL, then GET it (no auth header). */
async function fetchAudio(p: { accessToken: string }, id: string, variant: 'original' | 'playback', range?: string) {
  const u = await api().get(`/api/v1/journal/${id}/audio-url?variant=${variant}`).set(as(p));
  expect(u.status).toBe(200);
  const req = api().get(u.body.url.replace(/^.*\/api\/v1/, '/api/v1')).buffer(true).parse((res, cb) => {
    const chunks: Buffer[] = [];
    res.on('data', (c: Buffer) => chunks.push(c));
    res.on('end', () => cb(null, Buffer.concat(chunks)));
  });
  if (range) req.set('Range', range);
  return { meta: u.body, res: await req };
}

const durationOf = (b: Buffer) => {
  const tmp = path.join(require('os').tmpdir(), `probe-${crypto.randomUUID()}`);
  fs.writeFileSync(tmp, b);
  try {
    execFileSync(ffmpegPath as unknown as string, ['-hide_banner', '-i', tmp], { stdio: 'pipe' });
    return '';
  } catch (e) {
    return /Duration: ([^,]+)/.exec(String((e as { stderr: Buffer }).stderr))?.[1] ?? '';
  } finally {
    fs.rmSync(tmp, { force: true });
  }
};

beforeAll(async () => {
  await resetDb();
  await prisma.crisisKeyword.createMany({ data: CRISIS_KEYWORDS });
  await prisma.helpline.createMany({ data: HELPLINES });
  invalidateKeywordCache();
  setLlm(spyLlm);
});
afterEach(() => {
  llmCalls.length = 0;
  vi.restoreAllMocks();
});
afterAll(async () => {
  setLlm(undefined);
  await prisma.$disconnect();
});

describe('saving a voice note', () => {
  it('keeps the recording byte for byte, encrypted at rest, and never transcribes or summarises it', async () => {
    const p = await registerPatient();
    const res = await upload(p, M4A, { mood: 4, waveform: JSON.stringify(Array.from({ length: 60 }, (_, i) => (i % 10) / 10)) });
    expect(res.status).toBe(201);
    const e = res.body.entry;
    expect(e).toMatchObject({ type: 'voice', durationMs: 3000, feeling: 4, audioStatus: 'ready', hasAudio: true, audioMime: 'audio/mp4', title: null });
    expect(e.waveform).toHaveLength(60);
    expect(JSON.stringify(res.body)).not.toMatch(/transcript|summary/i);
    expect(llmCalls).toEqual([]); // no model saw anything from a voice note

    const row = await prisma.journalEntry.findUniqueOrThrow({ where: { id: e.id } });
    expect(row).toMatchObject({ transcript: null, text: null, summary: null, sentimentScore: null, absolutistCount: null, firstPersonRatio: null, audioSha256: sha(M4A) });
    expect(row.audioKey).toMatch(new RegExp(`^journal/${p.user.id}/[0-9a-f-]{36}\\.m4a$`));
    const stored = await prisma.storedFile.findUniqueOrThrow({ where: { key: row.audioKey! } });
    expect(Buffer.from(stored.data).includes(M4A.subarray(0, 64))).toBe(false); // encrypted

    const { meta, res: audio } = await fetchAudio(p, e.id, 'original');
    expect(meta).toMatchObject({ mimeType: 'audio/mp4' });
    expect(new Date(meta.expiresAt).getTime() - Date.now()).toBeGreaterThan(9 * 60_000);
    expect(audio.status).toBe(200);
    expect(sha(audio.body)).toBe(sha(M4A));
    expect(audio.headers['cache-control']).toBe('private, no-store');
    expect(audio.headers['accept-ranges']).toBe('bytes');
    expect(audio.headers['content-type']).toBe('audio/mp4');
    expect(audio.headers['content-length']).toBe(String(M4A.length));
  });

  it('answers a Range request with 206 and exactly those bytes', async () => {
    const p = await registerPatient();
    const { body } = await upload(p, M4A);
    const { res } = await fetchAudio(p, body.entry.id, 'playback', 'bytes=100-1099');
    expect(res.status).toBe(206);
    expect(res.headers['content-range']).toBe(`bytes 100-1099/${M4A.length}`);
    expect(res.headers['content-length']).toBe('1000');
    expect(Buffer.compare(res.body, M4A.subarray(100, 1100))).toBe(0);
    const tail = await fetchAudio(p, body.entry.id, 'original', `bytes=${M4A.length - 10}-`);
    expect(tail.res.status).toBe(206);
    expect(Buffer.compare(tail.res.body, M4A.subarray(M4A.length - 10))).toBe(0);
    const bad = await fetchAudio(p, body.entry.id, 'original', `bytes=${M4A.length + 5}-`);
    expect(bad.res.status).toBe(416);
  });

  it('a browser recording without duration or seek data gets a repackaged playback copy; Download is still the original', async () => {
    const p = await registerPatient();
    expect(durationOf(WEBM)).toBe('N/A');
    const res = await upload(p, WEBM, {}, { filename: 'blob', contentType: 'audio/webm;codecs=opus' });
    expect(res.status).toBe(201);
    expect(res.body.entry.audioMime).toBe('audio/webm');
    const row = await prisma.journalEntry.findUniqueOrThrow({ where: { id: res.body.entry.id } });
    expect(row.audioKey).toMatch(/\.webm$/);
    expect(row.audioPlaybackKey).toMatch(/\.webm$/);
    const playback = await fetchAudio(p, row.id, 'playback');
    expect(durationOf(playback.res.body)).toMatch(/^00:00:0[23]/);
    const original = await fetchAudio(p, row.id, 'original');
    expect(sha(original.res.body)).toBe(sha(WEBM));

    const frag = await upload(p, FRAG, {}, { filename: 'blob', contentType: 'audio/mp4' });
    expect(frag.status).toBe(201);
    const fragRow = await prisma.journalEntry.findUniqueOrThrow({ where: { id: frag.body.entry.id } });
    expect(fragRow.audioPlaybackKey).toMatch(/\.m4a$/);
    // A phone's .m4a plays as it is: no copy.
    const m4a = await upload(p, M4A);
    expect((await prisma.journalEntry.findUniqueOrThrow({ where: { id: m4a.body.entry.id } })).audioPlaybackKey).toBeNull();
  });

  it('the same clientEntryId twice creates one entry and one file', async () => {
    const p = await registerPatient();
    const clientEntryId = crypto.randomUUID();
    const a = await upload(p, M4A, { clientEntryId });
    const b = await upload(p, M4A, { clientEntryId });
    expect(a.status).toBe(201);
    expect(b.status).toBe(200);
    expect(b.body.entry.id).toBe(a.body.entry.id);
    expect(await prisma.journalEntry.count({ where: { userId: p.user.id } })).toBe(1);
    expect(await prisma.storedFile.count({ where: { userId: p.user.id } })).toBe(1);
  });

  it('a failed database write leaves no file; a failed file write leaves no entry', async () => {
    const p = await registerPatient();
    vi.spyOn(prisma.journalEntry, 'create').mockRejectedValueOnce(new Error('db down'));
    expect((await upload(p, M4A)).status).toBe(500);
    expect(await prisma.storedFile.count({ where: { userId: p.user.id } })).toBe(0);

    vi.spyOn(storage(), 'put').mockRejectedValueOnce(new Error('disk full'));
    expect((await upload(p, M4A)).status).toBe(500);
    expect(await prisma.journalEntry.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('a checksum that does not match is a retryable error, and nothing is kept', async () => {
    const p = await registerPatient();
    const res = await upload(p, M4A, { sha256: 'a'.repeat(64) });
    expect(res.status).toBe(422);
    expect(res.body.error.code).toBe('checksum_mismatch');
    expect(await prisma.storedFile.count({ where: { userId: p.user.id } })).toBe(0);
    expect(await prisma.journalEntry.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('rejects a file that is not audio, one too big, one too long, and the old transcript upload', async () => {
    const p = await registerPatient();
    const notAudio = Buffer.from('this is plain text pretending to be a recording, long enough to sniff');
    const fake = await upload(p, notAudio, {}, { filename: 'note.m4a', contentType: 'audio/mp4' });
    expect(fake.status).toBe(415);
    expect(fake.body.error.code).toBe('unsupported_audio');

    const big = Buffer.concat([M4A, Buffer.alloc(5 * 1024 * 1024)]);
    const tooBig = await upload(p, big);
    expect(tooBig.status).toBe(413);

    const tooLong = await upload(p, M4A, { durationMs: 62_000 });
    expect(tooLong.status).toBe(400);
    expect(tooLong.body.error.message).toMatch(/60 seconds/);

    const old = await api().post('/api/v1/journal/voice').set(as(p)).send({ transcript: 'hello', source: 'mobile' });
    expect(old.status).toBe(410);
    expect(old.body.error.code).toBe('update_app');
    expect(await prisma.journalEntry.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('tells the apps the time limit (one server setting)', async () => {
    const p = await registerPatient();
    const res = await api().get('/api/v1/journal/settings').set(as(p));
    expect(res.body).toEqual({ maxSeconds: 60 });
  });
});

describe('privacy', () => {
  it('only the owner can see or play an entry; admins get nothing; expired or forged links are refused', async () => {
    const a = await registerPatient();
    const b = await registerPatient();
    const admin = await createStaff('admin');
    const { body } = await upload(a, M4A);
    const id = body.entry.id;
    expect((await api().get(`/api/v1/journal/${id}`).set(as(b))).status).toBe(404);
    expect((await api().get(`/api/v1/journal/${id}/audio-url`).set(as(b))).status).toBe(404);
    expect((await api().patch(`/api/v1/journal/${id}`).set(as(b)).send({ title: 'mine now' })).status).toBe(404);
    expect((await api().delete(`/api/v1/journal/${id}`).set(as(b))).status).toBe(404);
    expect((await api().get(`/api/v1/journal/${id}/audio-url`).set(as(admin))).status).toBe(403);

    const row = await prisma.journalEntry.findUniqueOrThrow({ where: { id } });
    const expired = signAudioToken({ entryId: id, userId: a.user.id, key: row.audioKey! }, -60);
    expect((await api().get(`/api/v1/journal-audio/${expired}`)).status).toBe(410);
    const forged = signAudioToken({ entryId: id, userId: a.user.id, key: row.audioKey! }, 600).replace(/.$/, (c) => (c === 'A' ? 'B' : 'A'));
    expect((await api().get(`/api/v1/journal-audio/${forged}`)).status).toBe(403);
    // A link for someone else's key, signed by us but naming another entry: refused.
    const other = await upload(b, M4A);
    const mixed = signAudioToken({ entryId: other.body.entry.id, userId: a.user.id, key: row.audioKey! }, 600);
    expect((await api().get(`/api/v1/journal-audio/${mixed}`)).status).toBe(404);
  });

  it('delete removes the original and the playback copy, and old links stop working at once', async () => {
    const p = await registerPatient();
    const { body } = await upload(p, WEBM, {}, { filename: 'blob', contentType: 'audio/webm' });
    const id = body.entry.id;
    expect(await prisma.storedFile.count({ where: { userId: p.user.id } })).toBe(2);
    const link = (await api().get(`/api/v1/journal/${id}/audio-url`).set(as(p))).body.url.replace(/^.*\/api\/v1/, '/api/v1');
    expect((await api().delete(`/api/v1/journal/${id}`).set(as(p))).status).toBe(204);
    expect(await prisma.storedFile.count({ where: { userId: p.user.id } })).toBe(0);
    expect((await api().get(link)).status).toBe(404);
    expect((await api().get(`/api/v1/journal/${id}`).set(as(p))).status).toBe(404);
    const row = await prisma.journalEntry.findUniqueOrThrow({ where: { id } });
    expect(row).toMatchObject({ audioStatus: 'deleted', audioKey: null, audioPlaybackKey: null, title: null, waveform: null });
  });

  it('a file whose deletion fails is retried later until it goes', async () => {
    const p = await registerPatient();
    const { body } = await upload(p, M4A);
    const row = await prisma.journalEntry.findUniqueOrThrow({ where: { id: body.entry.id } });
    vi.spyOn(storage(), 'delete').mockRejectedValueOnce(new Error('storage busy'));
    expect((await api().delete(`/api/v1/journal/${row.id}`).set(as(p))).status).toBe(204);
    expect(await prisma.storageDeletion.count({ where: { key: row.audioKey! } })).toBe(1);
    await retryStorageDeletions();
    expect(await prisma.storageDeletion.count({ where: { key: row.audioKey! } })).toBe(0);
    expect(await prisma.storedFile.count({ where: { key: row.audioKey! } })).toBe(0);
  });
});

describe('the journal list and entries', () => {
  it('voice and text together, filters and pages; no audio or links in the list; an older entry keeps its text', async () => {
    const p = await registerPatient();
    await api().post('/api/v1/journal/text').set(as(p)).send({ text: 'A quiet morning.' });
    const v1 = await upload(p, M4A);
    const v2 = await upload(p, M4A, { title: 'Evening walk' });
    // An entry from before this update: words only, its audio was never kept.
    const legacy = await prisma.journalEntry.create({ data: { userId: p.user.id, type: 'voice', transcript: encrypt('old words'), audioStatus: 'missing', createdAt: new Date(Date.now() - 86_400_000) } });

    const all = await api().get('/api/v1/journal?limit=2').set(as(p));
    expect(all.body.map((e: { id: string }) => e.id)).toEqual([v2.body.entry.id, v1.body.entry.id]);
    const next = await api().get(`/api/v1/journal?limit=2&cursor=${all.body[1].id}`).set(as(p));
    expect(next.body.map((e: { type: string }) => e.type)).toEqual(['text', 'voice']);
    expect(JSON.stringify([...all.body, ...next.body])).not.toMatch(/journal-audio|audioKey|journal\//);

    const voice = await api().get('/api/v1/journal?type=voice').set(as(p));
    expect(voice.body).toHaveLength(3);
    expect(voice.body.find((e: { id: string }) => e.id === legacy.id)).toMatchObject({ audioStatus: 'missing', hasAudio: false, text: 'old words' });
    expect(voice.body.find((e: { id: string }) => e.id === v2.body.entry.id)).toMatchObject({ title: 'Evening walk', text: '' });
    const text = await api().get('/api/v1/journal?type=text').set(as(p));
    expect(text.body.map((e: { text: string }) => e.text)).toEqual(['A quiet morning.']);
  });

  it('rename and change the mood; the audio can never be replaced', async () => {
    const p = await registerPatient();
    const { body } = await upload(p, M4A, { mood: 3 });
    const res = await api().patch(`/api/v1/journal/${body.entry.id}`).set(as(p)).send({ title: 'After class', mood: 5 });
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ title: 'After class', feeling: 5 });
    expect((await api().patch(`/api/v1/journal/${body.entry.id}`).set(as(p)).send({ audioKey: 'x' })).status).toBe(400);
    expect((await api().get(`/api/v1/journal/${body.entry.id}`).set(as(p))).body).toMatchObject({ title: 'After class', feeling: 5 });
    const clear = await api().patch(`/api/v1/journal/${body.entry.id}`).set(as(p)).send({ title: null });
    expect(clear.body.title).toBeNull();
  });
});

describe('safety without a transcript', () => {
  it('the lowest mood offers the comfort card after saving', async () => {
    const p = await registerPatient();
    const res = await upload(p, M4A, { mood: 1 });
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toMatchObject({ level: 'comfort', trigger: 'voice_low_mood' });
    expect(res.body.support).toBeTruthy();
  });

  it('crisis words in the typed title open Emergency Support; voice entries never enter the moderation queue', async () => {
    const p = await registerPatient();
    const res = await upload(p, M4A, { title: 'I want to die' });
    expect(res.status).toBe(201);
    expect(res.body.supportEvent).toMatchObject({ level: 'emergency', trigger: 'crisis_words' });
    expect(await prisma.moderationFlag.count({ where: { userId: p.user.id } })).toBe(0);
    // Only the title was checked, never anything from the recording.
    expect(llmCalls.every((c) => c.startsWith('classifyRisk:'))).toBe(true);
  });
  it('risk index: a voice note adds no journal or voice value (null, never a zero); a written entry still counts', async () => {
    const p = await registerPatient();
    const today = localParts('Asia/Dhaka').date;
    await upload(p, M4A, { mood: 5 });
    const voiceOnly = await computeDailyRisk(p.user.id, today, { createEvents: false });
    const row = await prisma.dailyRiskIndex.findUniqueOrThrow({ where: { userId_date: { userId: p.user.id, date: dateOnly(today) } } });
    expect(voiceOnly).not.toBeNull();
    expect(Object.keys(row.components as object)).not.toContain('journal');
    expect(Object.keys(row.components as object)).not.toContain('voice');

    await api().post('/api/v1/journal/text').set(as(p)).send({ text: 'Always alone, nothing ever works.' });
    await computeDailyRisk(p.user.id, today, { createEvents: false });
    const mixed = await prisma.dailyRiskIndex.findUniqueOrThrow({ where: { userId_date: { userId: p.user.id, date: dateOnly(today) } } });
    expect(Object.keys(mixed.components as object)).toContain('journal'); // only the written entry gave it
    expect(Object.keys(mixed.components as object)).not.toContain('voice');
  });

  it('a note uploaded late from the phone counts on the day it was recorded', async () => {
    const p = await registerPatient();
    const today = localParts('Asia/Dhaka').date;
    const yesterday = ymd(addDays(dateOnly(today), -1));
    await upload(p, M4A, { recordedAt: new Date(Date.now() - 26 * 3600_000).toISOString() });
    expect(await computeDailyRisk(p.user.id, yesterday, { createEvents: false })).not.toBeNull();
    expect(await computeDailyRisk(p.user.id, today, { createEvents: false })).toBeNull();
  });
});
