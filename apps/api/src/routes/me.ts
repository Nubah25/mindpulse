import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { stripNulls } from '../lib/body';
import { sleepHoursBetween } from '../lib/time';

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
