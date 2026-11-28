import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { api, registerPatient, resetDb } from '../helpers';

beforeAll(resetDb);
afterAll(() => prisma.$disconnect());

describe('auth', () => {
  it('registers a patient (never another role) and returns tokens', async () => {
    const res = await api()
      .post('/api/v1/auth/register')
      .send({ email: 'New@Test.dev', password: 'Passw0rd!x', role: 'admin' });
    expect(res.status).toBe(201);
    expect(res.body.user).toMatchObject({ email: 'new@test.dev', role: 'patient', onboarded: false });
    expect(res.body.accessToken).toBeTruthy();
    expect(res.body.refreshToken).toBeTruthy();
    const row = await prisma.user.findUnique({ where: { email: 'new@test.dev' } });
    expect(row?.passwordHash).not.toContain('Passw0rd');
  });

  it('rejects duplicate emails and weak input', async () => {
    expect((await api().post('/api/v1/auth/register').send({ email: 'new@test.dev', password: 'Passw0rd!x' })).status).toBe(409);
    expect((await api().post('/api/v1/auth/register').send({ email: 'bad', password: 'x' })).status).toBe(400);
  });

  it('logs in and rejects a wrong password with a generic message', async () => {
    const ok = await api().post('/api/v1/auth/login').send({ email: 'new@test.dev', password: 'Passw0rd!x' });
    expect(ok.status).toBe(200);
    const bad = await api().post('/api/v1/auth/login').send({ email: 'new@test.dev', password: 'wrongpass1' });
    expect(bad.status).toBe(401);
    const unknown = await api().post('/api/v1/auth/login').send({ email: 'nobody@test.dev', password: 'wrongpass1' });
    expect(unknown.body.error.message).toBe(bad.body.error.message);
  });

  it('rotates refresh tokens and revokes the family on reuse', async () => {
    const p = await registerPatient();
    const r1 = await api().post('/api/v1/auth/refresh').send({ refreshToken: p.refreshToken });
    expect(r1.status).toBe(200);
    expect(r1.body.refreshToken).not.toBe(p.refreshToken);

    // Replaying the old token is treated as theft…
    const replay = await api().post('/api/v1/auth/refresh').send({ refreshToken: p.refreshToken });
    expect(replay.status).toBe(401);
    expect(replay.body.error.code).toBe('refresh_reuse');
    // …and kills the newer token too.
    const after = await api().post('/api/v1/auth/refresh').send({ refreshToken: r1.body.refreshToken });
    expect(after.status).toBe(401);
  });

  it('logout revokes the refresh token', async () => {
    const p = await registerPatient();
    expect((await api().post('/api/v1/auth/logout').send({ refreshToken: p.refreshToken })).status).toBe(204);
    expect((await api().post('/api/v1/auth/refresh').send({ refreshToken: p.refreshToken })).status).toBe(401);
  });
});

describe('profile & devices', () => {
  it('requires a JWT', async () => {
    expect((await api().get('/api/v1/me/profile')).status).toBe(401);
    expect((await api().get('/api/v1/me/profile').set('Authorization', 'Bearer junk')).status).toBe(401);
  });

  it('reads and updates only the caller’s own profile', async () => {
    const a = await registerPatient();
    const b = await registerPatient();
    const upd = await api()
      .put('/api/v1/me/profile')
      .set('Authorization', `Bearer ${a.accessToken}`)
      .send({ displayName: 'Ayesha', usualSleepHours: 7.5, helpGoals: ['stress', 'sleep'], reminderTime: '21:00' });
    expect(upd.status).toBe(200);
    expect(upd.body.profile).toMatchObject({ displayName: 'Ayesha', usualSleepHours: 7.5, helpGoals: ['stress', 'sleep'] });

    const other = await api().get('/api/v1/me/profile').set('Authorization', `Bearer ${b.accessToken}`);
    expect(other.body.id).toBe(b.user.id);
    expect(other.body.profile.displayName).toBe('Test');
  });

  it('validates profile fields', async () => {
    const a = await registerPatient();
    const res = await api()
      .put('/api/v1/me/profile')
      .set('Authorization', `Bearer ${a.accessToken}`)
      .send({ reminderTime: '25:99', helpGoals: ['flying'] });
    expect(res.status).toBe(400);
  });

  it('registers an FCM device token', async () => {
    const a = await registerPatient();
    const res = await api()
      .post('/api/v1/devices')
      .set('Authorization', `Bearer ${a.accessToken}`)
      .send({ platform: 'android', fcmToken: 'fcm-token-abcdefghijkl' });
    expect(res.status).toBe(201);
    expect(await prisma.device.count({ where: { userId: a.user.id } })).toBe(1);
  });
});
