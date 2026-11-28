import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';
import { stripNulls } from '../lib/body';

export const meRouter = Router();
meRouter.use('/me', requireAuth);

const profileInclude = { profile: true, allergies: true, currentMedicines: true, emergencyContacts: true } as const;

export async function loadProfile(userId: string) {
  const u = await prisma.user.findUnique({ where: { id: userId }, include: profileInclude });
  if (!u) throw new HttpError(404, 'User not found', 'not_found');
  return {
    id: u.id,
    email: u.email,
    role: u.role,
    onboarded: u.role !== 'patient' || !!u.profile?.onboardedAt,
    profile: u.profile,
    allergies: u.allergies.map((a) => ({ id: a.id, name: a.name })),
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

export const profileUpdate = z
  .object({
    displayName: z.string().trim().min(1).max(60),
    age: z.number().int().min(13).max(120),
    occupation: z.enum(['student', 'work', 'other']),
    usualSleepHours: z.number().min(0).max(14),
    // Send "" to clear. (null means "not provided" — see lib/body.ts.)
    supportPersonNote: z.string().trim().max(500).transform((s) => s || null),
    priorDiagnosis: z.enum(['yes', 'no', 'prefer_not']),
    helpGoals: z.array(z.enum(['stress', 'low_mood', 'sleep', 'worry'])).max(4),
    preferredGames: z.array(z.string().max(40)).max(10),
    reminderTime: z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/),
    timezone: z.string().max(64),
    country: z.string().length(2),
    language: z.enum(['en', 'bn']),
    consentStoreVoice: z.boolean(),
    consentShareCounsel: z.boolean(),
    consentAnalytics: z.boolean(),
  })
  .partial();

meRouter.put(
  '/me/profile',
  asyncHandler(async (req, res) => {
    const data = profileUpdate.parse(stripNulls(req.body));
    await prisma.patientProfile.upsert({
      where: { userId: req.user!.id },
      create: { userId: req.user!.id, displayName: data.displayName ?? 'Friend', ...data },
      update: data,
    });
    res.json(await loadProfile(req.user!.id));
  }),
);
