import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Prisma } from '@prisma/client';
import { prisma } from '../../src/lib/prisma';
import fs from 'fs';
import path from 'path';
import { encrypt, sha256Bytes } from '../../src/lib/crypto';
import { storage } from '../../src/lib/storage';
import { EXPORTED_TABLES, NOT_EXPORTED } from '../../src/lib/myData';
import { GAMES } from '../../prisma/seed-data';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });

beforeAll(async () => {
  await resetDb();
  await prisma.game.createMany({ data: GAMES.map((g) => ({ ...g, config: g.config as Prisma.InputJsonValue })) });
});
afterAll(() => prisma.$disconnect());

describe('download my data', () => {
  it('every table that holds a row about a person is exported or deliberately left out', () => {
    const personal = Prisma.dmmf.datamodel.models.filter((m) => m.fields.some((f) => f.name === 'userId')).map((m) => m.name);
    const covered = new Set([...EXPORTED_TABLES, ...Object.keys(NOT_EXPORTED)]);
    expect(personal.filter((m) => !covered.has(m))).toEqual([]);
  });

  it('gives the person everything about them, readable, as a file; nothing about anyone else', async () => {
    const p = await registerPatient();
    const other = await registerPatient();
    const id = p.user.id;
    await api().post('/api/v1/devices').set(as(p)).send({ platform: 'android', fcmToken: `tok-${Date.now()}-secretpush` });
    await prisma.journalEntry.create({ data: { userId: id, type: 'text', text: encrypt('my private words'), source: 'web' } });
    await prisma.journalEntry.create({ data: { userId: other.user.id, type: 'text', text: encrypt('someone else'), source: 'web' } });
    await prisma.chatConversation.create({ data: { userId: id, source: 'web', messages: { create: [{ role: 'user', content: encrypt('hello companion') }] } } });
    await prisma.companionMemory.create({ data: { userId: id, key: 'stress_relief', fact: encrypt('Music helps') } });
    await prisma.dailyRiskIndex.create({ data: { userId: id, date: new Date('2026-12-01'), score: 71.25, band: 'high', components: { journal: 2.5 }, modelVersion: 'rules-v2' } });
    await prisma.moderationFlag.create({ data: { userId: id, sourceType: 'journal', sourceId: id, reason: 'staff-only note' } });

    // Games: a session with a reflection, progress, settings and a synced picture.
    await prisma.gameSession.create({
      data: { userId: id, gameId: 'echoes_of_joy', startedAt: new Date(), completed: true, localHour: 9, metrics: { pairs: 6 }, freeText: encrypt('my sister laughing'), source: 'web' },
    });
    await api().put('/api/v1/games/progress/mindword').set(as(p)).send({ state: { saved: ['curious'] }, updatedAt: new Date().toISOString() });
    await api().put('/api/v1/games/settings').set(as(p)).send({ soundOn: false, options: { canvasSync: true } });
    await prisma.moodCanvasArtwork.create({
      data: { userId: id, id: 'art-1', mode: 'coloring', title: encrypt('Butterfly in the garden'), designId: 'butterfly-garden', progress: 0.5, png: encrypt('iVBORw0KGgo-big-picture'), state: encrypt('{"fills":{}}'), sizeBytes: 20, clientCreatedAt: new Date(), clientUpdatedAt: new Date() },
    });

    expect((await api().get('/api/v1/me/export')).status).toBe(401);
    const res = await api().get('/api/v1/me/export').set(as(p));
    expect(res.status).toBe(200);
    expect(res.headers['content-type']).toMatch(/application\/json/);
    expect(res.headers['content-disposition']).toMatch(/^attachment; filename="mindpulse-my-data-\d{4}-\d{2}-\d{2}\.json"$/);
    expect(res.headers['cache-control']).toBe('no-store');
    const d = JSON.parse(res.text);

    expect(d.account).toMatchObject({ email: p.email, role: 'patient' });
    expect(d.emergencyContacts).toHaveLength(1);
    expect(d.journal.map((e: { text: string }) => e.text)).toEqual(['my private words']);
    expect(d.chat[0].messages[0]).toMatchObject({ role: 'user', content: 'hello companion' });
    expect(d.companionMemories[0]).toMatchObject({ fact: 'Music helps' });
    expect(d.devices[0]).toMatchObject({ platform: 'android' });
    // The day labels the app shows, never the number behind them.
    expect(d.dayLabels).toEqual([{ date: '2026-12-01T00:00:00.000Z', label: 'a tougher day' }]);

    expect(d.games.sessions[0]).toMatchObject({ game: 'Echoes of Joy', completed: true, freeText: 'my sister laughing', metrics: { pairs: 6 } });
    expect(d.games.progress).toEqual([expect.objectContaining({ gameId: 'mindword', state: { saved: ['curious'] } })]);
    expect(d.games.settings).toMatchObject({ soundOn: false, options: { canvasSync: true } });
    expect(d.games.moodCanvasPictures[0]).toMatchObject({ id: 'art-1', title: 'Butterfly in the garden', progress: 0.5 });

    // Secrets, staff notes, big files and other people are not in it.
    const text = res.text;
    for (const leak of ['passwordHash', 'tokenHash', 'secretpush', 'staff-only note', 'someone else', 'iVBORw0KGgo', '71.25', 'rules-v2', other.user.id]) expect(text).not.toContain(leak);
    expect(d.games.moodCanvasPictures[0]).not.toHaveProperty('png');
    expect(d.about.notIncluded.length).toBeGreaterThan(0);

    const log = await prisma.auditLog.findFirstOrThrow({ where: { action: 'export_data', actorId: id } });
    expect(JSON.stringify(log.details)).not.toContain('my private words');
  });

  it('voice notes: details and a 24-hour link to the original recording, never the storage key', async () => {
    const p = await registerPatient();
    const audio = fs.readFileSync(path.join(__dirname, '../fixtures/audio/note.m4a'));
    const key = `journal/${p.user.id}/export-test.m4a`;
    await storage().put(key, audio, { mimeType: 'audio/mp4', userId: p.user.id });
    await prisma.journalEntry.create({
      data: {
        userId: p.user.id, type: 'voice', source: 'mobile', title: encrypt('walk home'), mood: 4, audioKey: key, audioMime: 'audio/mp4',
        audioSizeBytes: audio.length, audioDurationMs: 3000, audioSha256: sha256Bytes(audio), audioStatus: 'ready', recordedAt: new Date(),
      },
    });
    await prisma.journalEntry.create({ data: { userId: p.user.id, type: 'voice', source: 'web', transcript: encrypt('older words'), audioStatus: 'missing' } });

    const res = await api().get('/api/v1/me/export').set(as(p));
    expect(res.status).toBe(200);
    const d = JSON.parse(res.text);
    const [kept, older] = d.journal;
    expect(kept).toMatchObject({ type: 'voice', title: 'walk home', mood: 4, durationMs: 3000, audio: 'ready', audioSha256: sha256Bytes(audio) });
    expect(older).toMatchObject({ audio: 'missing', text: 'older words' });
    expect(older).not.toHaveProperty('downloadUrl');
    expect(res.text).not.toContain(key);

    const url = new URL(kept.downloadUrl);
    const file = await api().get(url.pathname + url.search).buffer(true).parse((r, cb) => {
      const chunks: Buffer[] = [];
      r.on('data', (c: Buffer) => chunks.push(c));
      r.on('end', () => cb(null, Buffer.concat(chunks)));
    });
    expect(file.status).toBe(200);
    expect(file.headers['content-disposition']).toContain('attachment');
    expect(Buffer.compare(file.body as Buffer, audio)).toBe(0);
  });

  it('staff accounts are not exported this way', async () => {
    const admin = await createStaff('admin');
    expect((await api().get('/api/v1/me/export').set(as(admin))).status).toBe(403);
  });
});
