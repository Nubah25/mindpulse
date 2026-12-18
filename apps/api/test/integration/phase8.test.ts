import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { encrypt } from '../../src/lib/crypto';
import { api, createStaff, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });

beforeAll(() => resetDb());
afterAll(() => prisma.$disconnect());

/** Every table that can hold a row about a person. */
async function rowsAbout(userId: string) {
  const w = { where: { userId } };
  return {
    user: await prisma.user.count({ where: { id: userId } }),
    profile: await prisma.patientProfile.count(w),
    contacts: await prisma.emergencyContact.count(w),
    currentMedicines: await prisma.currentMedicine.count(w),
    devices: await prisma.device.count(w),
    refreshTokens: await prisma.refreshToken.count(w),
    checkins: await prisma.checkin.count(w),
    assessments: await prisma.assessment.count(w),
    journal: await prisma.journalEntry.count(w),
    games: await prisma.gameSession.count(w),
    chats: await prisma.chatConversation.count(w),
    risk: await prisma.dailyRiskIndex.count(w),
    support: await prisma.supportEvent.count(w),
    safebox: await prisma.safeboxItemMeta.count(w),
    safeboxItems: await prisma.safeboxItem.count(w),
    prescriptions: await prisma.userPrescription.count(w),
    uploads: await prisma.prescriptionUpload.count(w),
    flags: await prisma.moderationFlag.count(w),
    companionMemories: await prisma.companionMemory.count(w),
    favoriteTracks: await prisma.favoriteTrack.count(w),
    playlists: await prisma.playlist.count(w),
    trackOpinions: await prisma.trackOpinion.count(w),
    listenSessions: await prisma.listenSession.count(w),
  };
}

describe('delete my data (spec §9.5)', () => {
  it('needs the right password, then removes every row about the person and their sessions stop working', async () => {
    const p = await registerPatient();
    const id = p.user.id;
    // Give them data in most tables.
    await api().post('/api/v1/devices').set(as(p)).send({ platform: 'android', fcmToken: `tok-${Date.now()}-abcdef` });
    await api().post('/api/v1/medicine/prescriptions').set(as(p)).send({ name: 'Sertraline', times: ['08:00'] });
    const j = await prisma.journalEntry.create({ data: { userId: id, type: 'text', text: encrypt('private words'), source: 'web' } });
    await prisma.moderationFlag.create({ data: { userId: id, sourceType: 'journal', sourceId: j.id, reason: 'crisis' } });
    await prisma.supportEvent.create({ data: { userId: id, trigger: 'crisis_words', level: 'emergency' } });
    await prisma.chatConversation.create({ data: { userId: id, source: 'web', messages: { create: [{ role: 'user', content: encrypt('hello') }] } } });
    await prisma.companionMemory.create({ data: { userId: id, key: 'stress_relief', fact: encrypt('Music helps') } });
    const track = await prisma.musicTrack.create({ data: { source: 'bundled', externalId: `t-${Date.now()}`, title: 'T', artist: 'A' } });
    await prisma.favoriteTrack.create({ data: { userId: id, trackId: track.id } });
    await prisma.playlist.create({ data: { userId: id, name: 'Mine', items: { create: [{ trackId: track.id, position: 0 }] } } });
    await prisma.trackOpinion.create({ data: { userId: id, trackId: track.id, opinion: 'helped' } });
    await prisma.listenSession.create({ data: { userId: id, mood: 'low' } });
    await prisma.prescriptionUpload.create({ data: { userId: id, filename: 'rx.pdf', mimeType: 'application/pdf', sizeBytes: 3, data: encrypt('abc') } });
    expect(Object.values(await rowsAbout(id)).some((n) => n > 0)).toBe(true);

    expect((await api().delete('/api/v1/me/account').set(as(p)).send({ password: 'wrong-password' })).status).toBe(401);
    expect((await api().delete('/api/v1/me/account').send({ password: 'Passw0rd!x' })).status).toBe(401);
    expect((await rowsAbout(id)).user).toBe(1);

    const res = await api().delete('/api/v1/me/account').set(as(p)).send({ password: 'Passw0rd!x' });
    expect(res.status).toBe(204);
    expect(Object.entries(await rowsAbout(id)).filter(([, n]) => n > 0)).toEqual([]);
    expect(await prisma.chatMessage.count({ where: { conversation: { userId: id } } })).toBe(0);

    // Old tokens are dead: the refresh token is gone and the access token's user no longer exists.
    expect((await api().post('/api/v1/auth/refresh').send({ refreshToken: p.refreshToken })).status).toBe(401);
    expect((await api().post('/api/v1/auth/login').send({ email: p.email, password: 'Passw0rd!x' })).status).toBe(401);
    // The email can be used again for a fresh start.
    expect((await api().post('/api/v1/auth/register').send({ email: p.email, password: 'Passw0rd!x', fullName: 'New Start', age: 25, emergencyContacts: [{ name: 'A', relation: 'Friend', phone: '+8801711111111' }], acceptedDisclaimer: true })).status).toBe(201);

    // The audit log keeps only a pseudonym, never the email or id.
    const log = await prisma.auditLog.findFirstOrThrow({ where: { action: 'delete_account' }, orderBy: { createdAt: 'desc' } });
    expect(log.actorId).toBeNull();
    expect(JSON.stringify(log)).not.toContain(id);
    expect(JSON.stringify(log)).not.toContain(p.email);
    expect((log.details as { subject: string }).subject).toMatch(/^P-[0-9A-F]{6}$/);
  });

  it('staff cannot delete themselves this way', async () => {
    const admin = await createStaff('admin');
    expect((await api().delete('/api/v1/me/account').set(as(admin)).send({ password: 'Passw0rd!x' })).status).toBe(403);
  });
});
