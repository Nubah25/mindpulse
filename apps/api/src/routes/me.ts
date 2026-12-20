import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { audit } from '../lib/audit';
import { sha256 } from '../lib/crypto';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { stripNulls } from '../lib/body';
import { sleepHoursBetween } from '../lib/time';
import { exportMyData } from '../lib/myData';
import { deleteStored } from '../lib/storage';

export const meRouter = Router();
meRouter.use('/me', requireAuth);

const profileInclude = { profile: true, currentMedicines: true, emergencyContacts: true } as const;

export async function loadProfile(userId: string) {
  const u = await prisma.user.findUnique({ where: { id: userId }, include: profileInclude });
  if (!u) throw new HttpError(404, 'User not found', 'not_found');
  return {
    id: u.id,
    email: u.email,
    role: u.role,
    onboarded: u.role !== 'patient' || !!u.profile?.onboardedAt,
    profile: u.profile,
    currentMedicines: u.currentMedicines.map((m) => ({ id: m.id, name: m.name, notes: m.notes })),
    emergencyContacts: u.emergencyContacts.map((c) => ({
      id: c.id,
      name: c.name,
      phone: c.phone,
      relation: c.relation,
    })),
  };
}

meRouter.get('/me/profile', asyncHandler(async (req, res) => res.json(await loadProfile(req.user!.id))));

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;

/** Profile fields a patient can change later (the same ones as the sign-up form). */
export const profileUpdate = z
  .object({
    displayName: z.string().trim().min(1).max(80),
    age: z.number().int().positive().min(13).max(120),
    occupation: z.enum(['student', 'work', 'other']),
    bedtime: z.string().regex(HHMM),
    wakeTime: z.string().regex(HHMM),
    timezone: z.string().max(64),
    country: z.string().length(2),
    language: z.enum(['en', 'bn']),
  })
  .partial();

meRouter.put(
  '/me/profile',
  asyncHandler(async (req, res) => {
    const data = profileUpdate.parse(stripNulls(req.body));
    const userId = req.user!.id;
    const current = await prisma.patientProfile.findUnique({ where: { userId } });
    const bedtime = data.bedtime ?? current?.bedtime;
    const wakeTime = data.wakeTime ?? current?.wakeTime;
    const usualSleepHours = bedtime && wakeTime ? sleepHoursBetween(bedtime, wakeTime) : current?.usualSleepHours ?? null;
    await prisma.patientProfile.upsert({
      where: { userId },
      create: { userId, displayName: data.displayName ?? 'Friend', ...data, usualSleepHours },
      update: { ...data, usualSleepHours },
    });
    res.json(await loadProfile(userId));
  }),
);

/**
 * "Download my data": everything kept about the person, as a JSON file (see lib/myData.ts for what is left out).
 * Patients only, like "Delete my data". The audit log records that an export happened, never what was in it.
 */
meRouter.get(
  '/me/export',
  asyncHandler(async (req, res) => {
    if (req.user!.role !== 'patient') throw new HttpError(403, 'Staff data is managed by an administrator', 'forbidden');
    const data = await exportMyData(req.user!.id, { baseUrl: `${req.protocol}://${req.get('host')}/api/v1` });
    await audit(req, 'export_data', 'user', req.user!.id);
    const day = data.about.exportedAt.slice(0, 10);
    res.set('Cache-Control', 'no-store');
    res.set('Content-Disposition', `attachment; filename="mindpulse-my-data-${day}.json"`);
    res.type('application/json').send(JSON.stringify(data, null, 2));
  }),
);

/**
 * "Delete my data" (spec §9.5). Needs the password again. Removes the person's account and every
 * row about them — profile, contacts, check-ins, assessments, journal, chat, games, risk, support
 * events, medicines, prescription files and scans (with their photos), devices, sessions — in one transaction. Nothing is kept in
 * files: voice recordings and prescription files are stored encrypted and are deleted with the account.
 * The audit log keeps only that *an* account was deleted, under a one-way pseudonym.
 */
meRouter.delete(
  '/me/account',
  asyncHandler(async (req, res) => {
    const { password } = z.object({ password: z.string().min(1).max(200) }).parse(req.body);
    const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
    if (!user) throw new HttpError(404, 'User not found', 'not_found');
    if (user.role !== 'patient') throw new HttpError(403, 'Staff accounts are removed by an administrator', 'forbidden');
    if (!(await bcrypt.compare(password, user.passwordHash))) throw new HttpError(401, 'That password is not right', 'wrong_password');

    // Recordings kept on disk (the local storage driver) don't cascade with the database rows: remember them first.
    const recordings = await prisma.journalEntry.findMany({ where: { userId: user.id }, select: { audioKey: true, audioPlaybackKey: true } });
    const safeboxFiles = await prisma.safeboxItem.findMany({ where: { userId: user.id, fileKey: { not: null } }, select: { fileKey: true } });
    const scanPhotos = await prisma.prescriptionScan.findMany({ where: { userId: user.id }, select: { imageKeys: true } });
    const counts = await prisma.$transaction(async (tx) => {
      // Moderation flags store the user id without a foreign key, so they don't cascade.
      const flags = await tx.moderationFlag.deleteMany({ where: { userId: user.id } });
      await tx.user.delete({ where: { id: user.id } }); // every other table cascades from users
      return { moderationFlags: flags.count };
    });
    for (const r of recordings) {
      await deleteStored(r.audioKey);
      await deleteStored(r.audioPlaybackKey);
    }
    for (const f of safeboxFiles) await deleteStored(f.fileKey);
    for (const sc of scanPhotos) for (const k of sc.imageKeys) await deleteStored(k);
    req.user = undefined; // the audit row must not point at the deleted account
    await audit(req, 'delete_account', 'user', null, { subject: `P-${sha256(user.id).slice(0, 6).toUpperCase()}`, ...counts });
    res.status(204).end();
  }),
);
