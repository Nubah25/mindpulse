import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import http from 'http';
import type { AddressInfo } from 'net';
import type { Prisma } from '@prisma/client';
import { io as connect, type Socket } from 'socket.io-client';
import { prisma } from '../../src/lib/prisma';
import { attachRealtime } from '../../src/lib/realtime';
import { QUESTION_SETS } from '../../prisma/seed-data';
import { app, registerPatient, resetDb } from '../helpers';
import request from 'supertest';

let server: http.Server;
let url: string;
const sockets: Socket[] = [];

beforeAll(async () => {
  await resetDb();
  for (const s of QUESTION_SETS.filter((q) => q.type === 'weekly_progress')) {
    await prisma.questionSet.create({
      data: {
        type: s.type, version: 1, isActive: true, scoringKey: 'wp-v1',
        questions: { create: s.questions.map((q, i) => ({ order: i + 1, key: q.key, text: q.text, answerType: q.answerType, options: (q.options ?? undefined) as Prisma.InputJsonValue | undefined })) },
      },
    });
  }
  server = http.createServer(app);
  attachRealtime(server);
  await new Promise<void>((r) => server.listen(0, r));
  url = `http://localhost:${(server.address() as AddressInfo).port}`;
});
afterAll(async () => {
  sockets.forEach((s) => s.close());
  await new Promise((r) => server.close(r));
  await prisma.$disconnect();
});

function open(token: string) {
  const s = connect(url, { path: '/socket.io', auth: { token }, transports: ['websocket'], reconnection: false });
  sockets.push(s);
  return s;
}

describe('realtime sync (Socket.IO, room user:{id})', () => {
  it('a check-in saved from one client reaches the same user’s other client — and nobody else', async () => {
    const a = await registerPatient();
    const b = await registerPatient();
    await prisma.patientProfile.updateMany({ where: { userId: { in: [a.user.id, b.user.id] } }, data: { onboardedAt: new Date() } });
    const phone = open(a.accessToken);
    const other = open(b.accessToken);
    await Promise.all([phone, other].map((s) => new Promise<void>((r) => s.on('connect', () => r()))));
    const otherEvents: unknown[] = [];
    other.on('data.changed', (e) => otherEvents.push(e));

    const got = new Promise<{ topic: string }>((r) => phone.on('data.changed', r));
    // "Web" client writes over plain HTTP.
    await prisma.patientProfile.update({ where: { userId: a.user.id }, data: { onboardedAt: new Date(Date.now() - 8 * 86_400_000) } });
    const q = (await request(url).get('/api/v1/weekly-progress/questions').set('Authorization', `Bearer ${a.accessToken}`)).body;
    const res = await request(url).post('/api/v1/weekly-progress').set('Authorization', `Bearer ${a.accessToken}`)
      .send({ source: 'web', setId: q.setId, answers: { wp_overall: 1, wp_sleep: 0, wp_interest: 1, wp_energy: 1, wp_mood: 0 } });
    expect(res.status).toBe(201);
    expect((await got).topic).toBe('weekly-progress');
    await new Promise((r) => setTimeout(r, 200));
    expect(otherEvents).toHaveLength(0);
  });

  it('music: a playlist made on one device reaches the other; a Recently Played record stays quiet', async () => {
    const a = await registerPatient();
    const phone = open(a.accessToken);
    await new Promise<void>((r) => phone.on('connect', () => r()));
    const topics: string[] = [];
    phone.on('data.changed', (e: { topic: string }) => topics.push(e.topic));
    const auth = { Authorization: `Bearer ${a.accessToken}` };
    expect((await request(url).post('/api/v1/music/recent').set(auth).send({ ref: 'local:soft-morning' })).status).toBe(201);
    await new Promise((r) => setTimeout(r, 200));
    expect(topics).toEqual([]);
    expect((await request(url).post('/api/v1/music/playlists').set(auth).send({ name: 'Sleep' })).status).toBe(201);
    await new Promise((r) => setTimeout(r, 200));
    expect(topics).toEqual(['music']);
  });

  it('refuses a socket without a valid token; /realtime reports it enabled', async () => {
    const bad = open('not-a-token');
    const err = await new Promise<Error>((r) => bad.on('connect_error', r));
    expect(err.message).toBe('unauthorized');
    expect((await request(url).get('/api/v1/realtime')).body).toMatchObject({ enabled: true, event: 'data.changed' });
  });
});
