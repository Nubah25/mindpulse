import request from 'supertest';
import bcrypt from 'bcryptjs';
import { createApp } from '../src/app';
import { prisma } from '../src/lib/prisma';
import { _forgetKnownTracks, _forgetLiveTracks } from '../src/routes/music';
import { _clearMusicCache } from '../src/music/cache';
import { _resetUsage } from '../src/music/budget';
import { _resetProviderState } from '../src/music/http';
import { invalidateBlocked } from '../src/music/catalog';
import { invalidateCategories } from '../src/music/categories';
import { resetBuiltInDesignsCache } from '../src/lib/moodCanvas';

export const app = createApp();
export const api = () => request(app);

export async function resetDb() {
  if (!(process.env.DATABASE_URL ?? '').includes('_test')) throw new Error('Not a test database');
  const tables = await prisma.$queryRaw<{ tablename: string }[]>`
    SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`;
  await prisma.$executeRawUnsafe(`TRUNCATE ${tables.map((t) => `"${t.tablename}"`).join(', ')} CASCADE`);
  _forgetKnownTracks(); // the tables were emptied, so this process's memory of saved tracks is stale
  resetMusicMemory();
  resetBuiltInDesignsCache(); // …and of the MoodCanvas designs copied in
}

/** Music's in-memory state (page cache, budgets, provider pauses, blocklist, live details). */
export function resetMusicMemory() {
  _forgetLiveTracks();
  _clearMusicCache();
  _resetUsage();
  _resetProviderState();
  invalidateBlocked();
  invalidateCategories();
}

let n = 0;

/** A valid sign-up form; override any field. */
export function signupBody(over: Record<string, unknown> = {}) {
  return {
    email: `p${Date.now()}${n++}@test.dev`,
    password: 'Passw0rd!x',
    fullName: 'Test Patient',
    age: 21,
    emergencyContacts: [{ name: 'Sister', relation: 'Sister', phone: '+8801711111111' }],
    acceptedDisclaimer: true,
    ...over,
  };
}

export async function registerPatient(over: Record<string, unknown> = {}) {
  const body = signupBody(over);
  const res = await api().post('/api/v1/auth/register').send(body);
  if (res.status !== 201) throw new Error(`register failed: ${res.status} ${JSON.stringify(res.body)}`);
  return { email: body.email, ...res.body } as { email: string; accessToken: string; refreshToken: string; user: { id: string } };
}

export async function createStaff(role: 'admin' | 'pharmacist_reviewer') {
  const email = `${role}${Date.now()}${n++}@test.dev`;
  await prisma.user.create({ data: { email, role, passwordHash: await bcrypt.hash('Passw0rd!x', 4) } });
  const res = await api().post('/api/v1/auth/login').send({ email, password: 'Passw0rd!x' });
  return res.body as { accessToken: string };
}
