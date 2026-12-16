import { afterAll, describe, expect, it } from 'vitest';
import fs from 'fs';
import path from 'path';
import YAML from 'yaml';
import { prisma } from '../../src/lib/prisma';
import { api, registerPatient } from '../helpers';

const spec = YAML.parse(fs.readFileSync(path.resolve(__dirname, '../../../../packages/api-contract/openapi.yaml'), 'utf8')) as {
  paths: Record<string, Record<string, { 'x-status'?: string; security?: unknown[] }>>;
};
const METHODS = ['get', 'post', 'put', 'patch', 'delete'] as const;
const ZERO_UUID = '00000000-0000-4000-8000-000000000000';
/** Endpoints that are meant to work without signing in. */
const PUBLIC = new Set(['POST /auth/register', 'POST /auth/login', 'POST /auth/refresh', 'POST /auth/logout', 'GET /realtime']);
/** Not public data: a signed, 10-minute link is the key (an <audio> element can't send a token). */
const SIGNED_LINK = new Set(['GET /journal-audio/{token}']);

const routes = Object.entries(spec.paths).flatMap(([p, ops]) =>
  METHODS.filter((m) => ops[m] && ops[m]['x-status'] !== 'planned').map((m) => ({ method: m, path: p, url: `/api/v1${p.replace(/\{[^}]+\}/g, (k) => (k === '{type}' ? 'daily' : ZERO_UUID))}` })),
);

afterAll(() => prisma.$disconnect());

describe('security sweep over every implemented endpoint in the OpenAPI spec', () => {
  it('has a decent number of routes to check', () => expect(routes.length).toBeGreaterThan(60));

  it('every non-public endpoint refuses a request without a token (401)', async () => {
    const open: string[] = [];
    for (const r of routes) {
      if (PUBLIC.has(`${r.method.toUpperCase()} ${r.path}`)) continue;
      if (SIGNED_LINK.has(`${r.method.toUpperCase()} ${r.path}`)) {
        const res = await api()[r.method](r.url);
        if (res.status !== 403) open.push(`${r.method.toUpperCase()} ${r.path} → ${res.status}`);
        continue;
      }
      const res = await api()[r.method](r.url).send({});
      if (res.status !== 401) open.push(`${r.method.toUpperCase()} ${r.path} → ${res.status}`);
    }
    expect(open).toEqual([]);
  });

  it('every /admin endpoint refuses a patient (403)', async () => {
    const p = await registerPatient();
    const leaks: string[] = [];
    for (const r of routes.filter((x) => x.path.startsWith('/admin'))) {
      const res = await api()[r.method](r.url).set('Authorization', `Bearer ${p.accessToken}`).send({});
      if (res.status !== 403) leaks.push(`${r.method.toUpperCase()} ${r.path} → ${res.status}`);
    }
    expect(leaks).toEqual([]);
  });

  it('rejects tokens signed with "none" or a wrong secret, and sends security headers', async () => {
    const b64 = (o: object) => Buffer.from(JSON.stringify(o)).toString('base64url');
    const p = await registerPatient();
    const [, payload] = p.accessToken.split('.');
    const unsigned = `${b64({ alg: 'none', typ: 'JWT' })}.${payload}.`;
    expect((await api().get('/api/v1/me').set('Authorization', `Bearer ${unsigned}`)).status).toBe(401);
    const forged = `${b64({ alg: 'HS256', typ: 'JWT' })}.${b64({ sub: p.user.id, role: 'admin', exp: 9_999_999_999 })}.AAAA`;
    expect((await api().get('/api/v1/admin/analytics').set('Authorization', `Bearer ${forged}`)).status).toBe(401);

    const res = await api().get('/health');
    expect(res.headers['x-powered-by']).toBeUndefined();
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    expect(res.headers['strict-transport-security']).toBeTruthy();
  });

  it('errors never leak stack traces or SQL', async () => {
    const res = await api().post('/api/v1/auth/login').set('content-type', 'application/json').send('{"email":');
    expect(res.status).toBeGreaterThanOrEqual(400);
    expect(JSON.stringify(res.body)).not.toMatch(/at \w+ \(|node_modules|SELECT|prisma/i);
  });
});
