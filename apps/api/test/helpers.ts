import request from 'supertest';
import bcrypt from 'bcryptjs';
import { createApp } from '../src/app';
import { prisma } from '../src/lib/prisma';

export const app = createApp();
export const api = () => request(app);

export async function resetDb() {
  if (!(process.env.DATABASE_URL ?? '').includes('_test')) throw new Error('Not a test database');
  const tables = await prisma.$queryRaw<{ tablename: string }[]>`
    SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename <> '_prisma_migrations'`;
  await prisma.$executeRawUnsafe(`TRUNCATE ${tables.map((t) => `"${t.tablename}"`).join(', ')} CASCADE`);
}

let n = 0;
export async function registerPatient() {
  const email = `p${Date.now()}${n++}@test.dev`;
  const res = await api().post('/api/v1/auth/register').send({ email, password: 'Passw0rd!x', displayName: 'Test' });
  return { email, ...res.body } as { email: string; accessToken: string; refreshToken: string; user: { id: string } };
}

export async function createStaff(role: 'admin' | 'pharmacist_reviewer') {
  const email = `${role}${Date.now()}${n++}@test.dev`;
  await prisma.user.create({ data: { email, role, passwordHash: await bcrypt.hash('Passw0rd!x', 4) } });
  const res = await api().post('/api/v1/auth/login').send({ email, password: 'Passw0rd!x' });
  return res.body as { accessToken: string };
}
