import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { storage } from '../../src/lib/storage';
import { api, registerPatient, resetDb } from '../helpers';

/**
 * Safe Box on the server: one account sees the same items on every device. Content is encrypted at rest, only the
 * owner can read it, retries never make copies, and deletions reach the other devices.
 */

type Tok = { accessToken: string };
const as = (t: Tok) => ({ Authorization: `Bearer ${t.accessToken}` });
const PNG = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==', 'base64');
const hexId = () => [...crypto.getRandomValues(new Uint8Array(16))].map((b) => b.toString(16).padStart(2, '0')).join('');

beforeAll(() => resetDb());
afterAll(() => prisma.$disconnect());

describe('Safe Box items', () => {
  it('saves a note once however often it is sent, and lists it with its text', async () => {
    const a = await registerPatient();
    const id = hexId();
    const note = { kind: 'note', title: 'Kind words', text: 'You are doing okay.', createdAt: '2026-12-01T10:00:00.000Z' };
    const first = await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send(note);
    expect(first.status).toBe(201);
    const again = await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send(note);
    expect(again.status).toBe(200);
    expect(await prisma.safeboxItem.count({ where: { userId: a.user.id } })).toBe(1);
    expect(await prisma.safeboxItemMeta.count({ where: { userId: a.user.id } })).toBe(1); // Companion & older apps

    const list = await api().get('/api/v1/safebox/items').set(as(a));
    expect(list.status).toBe(200);
    expect(list.body.items).toHaveLength(1);
    expect(list.body.items[0]).toMatchObject({ id, kind: 'note', title: 'Kind words', text: 'You are doing okay.', deleted: false, createdAt: '2026-12-01T10:00:00.000Z' });

    // The text is encrypted at rest.
    const row = await prisma.safeboxItem.findUniqueOrThrow({ where: { id } });
    expect(row.body).not.toContain('doing okay');
  });

  it('keeps each person to their own items: another account gets 404 and never sees them', async () => {
    const a = await registerPatient();
    const b = await registerPatient();
    const id = hexId();
    await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send({ kind: 'photo', title: 'Beach' }).expect(201);
    await api().post(`/api/v1/safebox/items/${id}/file`).set(as(a)).set('Content-Type', 'image/png').send(PNG).expect(201);

    expect((await api().get('/api/v1/safebox/items').set(as(b))).body.items).toEqual([]);
    await api().get(`/api/v1/safebox/items/${id}/file`).set(as(b)).expect(404);
    await api().put(`/api/v1/safebox/items/${id}`).set(as(b)).send({ kind: 'photo', title: 'Mine now' }).expect(404);
    await api().post(`/api/v1/safebox/items/${id}/file`).set(as(b)).set('Content-Type', 'image/png').send(PNG).expect(404);
    await api().delete(`/api/v1/safebox/items/${id}`).set(as(b)).expect(204);
    const still = await prisma.safeboxItem.findUniqueOrThrow({ where: { id } });
    expect(still.deletedAt).toBeNull();
    expect(still.title).toBe('Beach');
  });

  it('stores files encrypted and gives them back only to the owner, byte for byte', async () => {
    const a = await registerPatient();
    const id = hexId();
    await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send({ kind: 'photo', title: 'Calm colour' }).expect(201);
    const up = await api().post(`/api/v1/safebox/items/${id}/file`).set(as(a)).set('Content-Type', 'image/png').send(PNG);
    expect(up.status).toBe(201);
    expect(up.body).toMatchObject({ hasFile: true, fileMime: 'image/png', fileSize: PNG.length });

    const row = await prisma.safeboxItem.findUniqueOrThrow({ where: { id } });
    const stored = await storage().get(row.fileKey!);
    expect(stored).not.toBeNull();
    expect(stored!.includes(PNG.subarray(0, 16))).toBe(false); // not the plain bytes

    const back = await api().get(`/api/v1/safebox/items/${id}/file`).set(as(a)).buffer(true).parse((res, cb) => {
      const parts: Buffer[] = [];
      res.on('data', (c: Buffer) => parts.push(c));
      res.on('end', () => cb(null, Buffer.concat(parts)));
    });
    expect(back.status).toBe(200);
    expect(back.headers['content-type']).toContain('image/png');
    expect(Buffer.compare(back.body as Buffer, PNG)).toBe(0);
  });

  it('refuses files of the wrong type, too big, or for a note', async () => {
    const a = await registerPatient();
    const photo = hexId();
    const note = hexId();
    await api().put(`/api/v1/safebox/items/${photo}`).set(as(a)).send({ kind: 'photo', title: 'P' }).expect(201);
    await api().put(`/api/v1/safebox/items/${note}`).set(as(a)).send({ kind: 'note', title: 'N', text: 'hi' }).expect(201);
    await api().post(`/api/v1/safebox/items/${photo}/file`).set(as(a)).set('Content-Type', 'audio/mpeg').send(Buffer.from('x')).expect(415);
    await api().post(`/api/v1/safebox/items/${note}/file`).set(as(a)).set('Content-Type', 'image/png').send(PNG).expect(400);
    await api().post(`/api/v1/safebox/items/${photo}/file`).set(as(a)).set('Content-Type', 'image/png').send(Buffer.alloc(4 * 1024 * 1024 + 10)).expect(413);
    // What the phone's file picker names a voice file it was given: 'audio/<extension>'.
    const voice = hexId();
    await api().put(`/api/v1/safebox/items/${voice}`).set(as(a)).send({ kind: 'voice', title: 'V' }).expect(201);
    for (const type of ['audio/flac', 'audio/3gp', 'audio/m4a', 'audio/webm']) {
      await api().post(`/api/v1/safebox/items/${voice}/file`).set(as(a)).set('Content-Type', type).send(Buffer.from('voice')).expect(201);
    }
    await api().post(`/api/v1/safebox/items/${voice}/file`).set(as(a)).set('Content-Type', 'video/mp4').send(Buffer.from('x')).expect(415);
  });

  it('checks the content: a note needs text, a playlist a web link, titles have a limit, ids have a shape', async () => {
    const a = await registerPatient();
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'note', title: 'Empty' }).expect(400);
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'playlist', title: 'L', text: 'not a link' }).expect(400);
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'playlist', title: 'L', text: 'https://open.spotify.com/playlist/x' }).expect(201);
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'note', title: 'x'.repeat(121), text: 'hi' }).expect(400);
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'note', title: 'T', text: 'x'.repeat(2001) }).expect(400);
    await api().put('/api/v1/safebox/items/bad id!').set(as(a)).send({ kind: 'note', title: 'T', text: 'hi' }).expect(400);
    const id = hexId();
    await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send({ kind: 'note', title: 'T', text: 'hi' }).expect(201);
    await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send({ kind: 'photo', title: 'T' }).expect(409);
  });

  it('deletes once however often it is asked, and updatedSince tells other devices about it', async () => {
    const a = await registerPatient();
    const keep = hexId();
    const drop = hexId();
    await api().put(`/api/v1/safebox/items/${keep}`).set(as(a)).send({ kind: 'note', title: 'Keep', text: 'a' }).expect(201);
    await api().put(`/api/v1/safebox/items/${drop}`).set(as(a)).send({ kind: 'photo', title: 'Drop' }).expect(201);
    await api().post(`/api/v1/safebox/items/${drop}/file`).set(as(a)).set('Content-Type', 'image/png').send(PNG).expect(201);
    const fileKey = (await prisma.safeboxItem.findUniqueOrThrow({ where: { id: drop } })).fileKey!;
    const since = (await api().get('/api/v1/safebox/items').set(as(a))).body.serverTime as string;

    await new Promise((r) => setTimeout(r, 10));
    await api().delete(`/api/v1/safebox/items/${drop}`).set(as(a)).expect(204);
    await api().delete(`/api/v1/safebox/items/${drop}`).set(as(a)).expect(204);
    await api().delete(`/api/v1/safebox/items/${hexId()}`).set(as(a)).expect(204); // never reached the server: fine

    const changes = await api().get('/api/v1/safebox/items').query({ updatedSince: since }).set(as(a));
    expect(changes.body.items).toEqual([expect.objectContaining({ id: drop, deleted: true, title: '', hasFile: false })]);
    expect((await api().get('/api/v1/safebox/items').set(as(a))).body.items.map((i: { id: string }) => i.id)).toEqual([keep]);
    expect(await storage().get(fileKey)).toBeNull(); // the file goes at once
    expect(await prisma.safeboxItemMeta.count({ where: { userId: a.user.id, localItemId: drop } })).toBe(0);

    // A late save from a device that hadn't heard yet doesn't bring it back.
    const late = await api().put(`/api/v1/safebox/items/${drop}`).set(as(a)).send({ kind: 'photo', title: 'Drop' });
    expect(late.status).toBe(200);
    expect(late.body.deleted).toBe(true);
  });

  it('an older app deleting by title deletes the full item too', async () => {
    const a = await registerPatient();
    const id = hexId();
    await api().put(`/api/v1/safebox/items/${id}`).set(as(a)).send({ kind: 'note', title: 'Old app', text: 'a' }).expect(201);
    const meta = (await api().get('/api/v1/safebox/meta').set(as(a))).body as { id: string; localItemId: string }[];
    const m = meta.find((x) => x.localItemId === id)!;
    await api().delete(`/api/v1/safebox/meta/${m.id}`).set(as(a)).expect(204);
    expect((await prisma.safeboxItem.findUniqueOrThrow({ where: { id } })).deletedAt).not.toBeNull();
  });

  it('is in "Download my data", with the note text readable for its owner', async () => {
    const a = await registerPatient();
    await api().put(`/api/v1/safebox/items/${hexId()}`).set(as(a)).send({ kind: 'note', title: 'Export me', text: 'Readable here' }).expect(201);
    const res = await api().get('/api/v1/me/export').set(as(a));
    expect(res.status).toBe(200);
    expect(res.body.safeBox).toEqual([expect.objectContaining({ kind: 'note', title: 'Export me', text: 'Readable here' })]);
  });
});

describe('one account whatever the capitals', () => {
  it('Test@X.com and test@x.com sign in to the same user', async () => {
    const p = await registerPatient({ email: `Mixed.Case${Date.now()}@Test.DEV` });
    const lower = p.email.toLowerCase();
    const one = await api().post('/api/v1/auth/login').send({ email: `  ${p.email.toUpperCase()} `, password: 'Passw0rd!x' });
    const two = await api().post('/api/v1/auth/login').send({ email: lower, password: 'Passw0rd!x' });
    expect(one.status).toBe(200);
    expect(two.status).toBe(200);
    expect(one.body.user.id).toBe(p.user.id);
    expect(two.body.user.id).toBe(p.user.id);
    await api().post('/api/v1/auth/register').send({ email: lower, password: 'Passw0rd!x', fullName: 'Again', age: 22, emergencyContacts: [{ name: 'S', relation: 'S', phone: '+8801711111111' }], acceptedDisclaimer: true }).expect(409);
  });
});
