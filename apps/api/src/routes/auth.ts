import { Router } from 'express';
import bcrypt from 'bcryptjs';
import rateLimit from 'express-rate-limit';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { issueRefreshToken, revokeRefreshToken, rotateRefreshToken, signAccessToken } from '../lib/tokens';
import { requireAuth } from '../middleware/auth';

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

authRouter.post(
  '/auth/register',
  authLimiter,
  asyncHandler(async (req, res) => {
    const body = credentials.extend({ displayName: z.string().trim().min(1).max(60).optional() }).parse(req.body);
    const exists = await prisma.user.findUnique({ where: { email: body.email } });
    if (exists) throw new HttpError(409, 'An account with this email already exists', 'email_taken');
    const user = await prisma.user.create({
      data: {
        email: body.email,
        passwordHash: await bcrypt.hash(body.password, 12),
        role: 'patient', // public registration can only ever create patients
        profile: { create: { displayName: body.displayName ?? body.email.split('@')[0] } },
      },
    });
    const { raw } = await issueRefreshToken(user.id);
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
