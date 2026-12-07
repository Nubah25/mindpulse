import { Router } from 'express';
import bcrypt from 'bcryptjs';
import rateLimit from 'express-rate-limit';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { issueRefreshToken, revokeRefreshToken, rotateRefreshToken, signAccessToken } from '../lib/tokens';
import { requireAuth } from '../middleware/auth';
import { stripNulls } from '../lib/body';
import { sleepHoursBetween } from '../lib/time';

export const authRouter = Router();

// Per IP, per 15 minutes. Override with AUTH_RATE_LIMIT (e.g. higher in local dev/e2e).
const authLimiter = rateLimit({
  windowMs: 15 * 60_000,
  limit: process.env.NODE_ENV === 'test' ? 1000 : Number(process.env.AUTH_RATE_LIMIT ?? 30),
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: { error: { code: 'rate_limited', message: 'Too many attempts. Please wait a few minutes and try again.' } },
});

const credentials = z.object({
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(8).max(200),
});

const userDto = (u: { id: string; email: string; role: string }, onboarded: boolean) => ({
  id: u.id,
  email: u.email,
  role: u.role,
  onboarded,
});

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;

/**
 * The whole sign-up form. Required: full name, age, email, password, ≥ 1 emergency contact and the
 * disclaimer. Optional: profession, bedtime + wake-up time, regular medications (prescription files
 * are uploaded right after, with the new session). The short screening follows on its own screen.
 */
export const signupSchema = credentials.extend({
  fullName: z.string().trim().min(1, 'Add your full name').max(80),
  age: z
    .number({ invalid_type_error: 'Age must be a number' })
    .int('Age must be a whole number')
    .positive('Age must be a positive number')
    .min(13, 'You must be at least 13')
    .max(120, 'Enter a real age'),
  occupation: z.enum(['student', 'work', 'other']).nullish(),
  bedtime: z.string().regex(HHMM, 'Use HH:mm').nullish(),
  wakeTime: z.string().regex(HHMM, 'Use HH:mm').nullish(),
  emergencyContacts: z
    .array(
      z.object({
        name: z.string().trim().min(1, 'Add a name').max(80),
        relation: z.string().trim().min(1, 'Add the relationship').max(40),
        phone: z.string().trim().regex(/^\+?[0-9 ()-]{6,20}$/, 'Enter a valid phone number'),
      }),
    )
    .min(1, 'Add at least one emergency contact')
    .max(5),
  medications: z.array(z.string().trim().min(1).max(120)).max(30).default([]),
  acceptedDisclaimer: z.literal(true, { errorMap: () => ({ message: 'Please read and accept the disclaimer' }) }),
  language: z.enum(['en', 'bn']).default('en'),
  timezone: z.string().max(64).default('Asia/Dhaka'),
}).refine((b) => !b.bedtime === !b.wakeTime, { message: 'Add both bedtime and wake-up time, or neither', path: ['wakeTime'] });

authRouter.post(
  '/auth/register',
  authLimiter,
  asyncHandler(async (req, res) => {
    const body = signupSchema.parse(stripNulls(req.body));
    const exists = await prisma.user.findUnique({ where: { email: body.email } });
    if (exists) throw new HttpError(409, 'An account with this email already exists', 'email_taken');
    const user = await prisma.user.create({
      data: {
        email: body.email,
        passwordHash: await bcrypt.hash(body.password, 12),
        role: 'patient', // public registration can only ever create patients
        profile: {
          create: {
            displayName: body.fullName,
            age: body.age,
            occupation: body.occupation ?? null,
            bedtime: body.bedtime ?? null,
            wakeTime: body.wakeTime ?? null,
            usualSleepHours: body.bedtime && body.wakeTime ? sleepHoursBetween(body.bedtime, body.wakeTime) : null,
            language: body.language,
            timezone: body.timezone,
          },
        },
        emergencyContacts: { create: body.emergencyContacts },
        currentMedicines: body.medications.length ? { create: [...new Set(body.medications)].map((name) => ({ name })) } : undefined,
      },
    });
    const { raw } = await issueRefreshToken(user.id);
    // Not "onboarded" until the short screening is done (POST /me/onboarding).
    res.status(201).json({ user: userDto(user, false), accessToken: signAccessToken(user), refreshToken: raw });
  }),
);

authRouter.post(
  '/auth/login',
  authLimiter,
  asyncHandler(async (req, res) => {
    const body = credentials.parse(req.body);
    const user = await prisma.user.findUnique({ where: { email: body.email }, include: { profile: true } });
    const ok = user && user.status === 'active' && (await bcrypt.compare(body.password, user.passwordHash));
    if (!ok) throw new HttpError(401, 'Email or password is incorrect', 'invalid_credentials');
    await prisma.user.update({ where: { id: user.id }, data: { lastLoginAt: new Date() } });
    const { raw } = await issueRefreshToken(user.id);
    res.json({
      user: userDto(user, user.role !== 'patient' || !!user.profile?.onboardedAt),
      accessToken: signAccessToken(user),
      refreshToken: raw,
    });
  }),
);

authRouter.post(
  '/auth/refresh',
  authLimiter,
  asyncHandler(async (req, res) => {
    const { refreshToken } = z.object({ refreshToken: z.string().min(10) }).parse(req.body);
    const { user, refreshToken: next } = await rotateRefreshToken(refreshToken);
    res.json({ accessToken: signAccessToken(user), refreshToken: next });
  }),
);

authRouter.post(
  '/auth/logout',
  asyncHandler(async (req, res) => {
    const { refreshToken } = z.object({ refreshToken: z.string().min(10) }).parse(req.body);
    await revokeRefreshToken(refreshToken);
    res.status(204).end();
  }),
);

authRouter.post(
  '/devices',
  requireAuth,
  asyncHandler(async (req, res) => {
    const body = z
      .object({ platform: z.enum(['android', 'ios', 'web']), fcmToken: z.string().min(10).max(4096) })
      .parse(req.body);
    const device = await prisma.device.upsert({
      where: { fcmToken: body.fcmToken },
      create: { userId: req.user!.id, platform: body.platform, fcmToken: body.fcmToken },
      update: { userId: req.user!.id, platform: body.platform, lastSeenAt: new Date() },
    });
    res.status(201).json({ id: device.id, platform: device.platform });
  }),
);
