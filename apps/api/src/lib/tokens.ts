import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import type { Role } from '@prisma/client';
import { env } from './env';
import { prisma } from './prisma';
import { sha256 } from './crypto';
import { HttpError } from './errors';

export function signAccessToken(user: { id: string; role: Role }) {
  return jwt.sign({ sub: user.id, role: user.role }, env.JWT_SECRET, {
    algorithm: 'HS256',
    expiresIn: env.ACCESS_TOKEN_TTL as jwt.SignOptions['expiresIn'],
  });
}

export function verifyAccessToken(token: string) {
  const p = jwt.verify(token, env.JWT_SECRET, { algorithms: ['HS256'] }) as jwt.JwtPayload;
  return { id: p.sub as string, role: p.role as Role };
}

/** Opaque random refresh token; only its SHA-256 is stored. */
export async function issueRefreshToken(userId: string, familyId: string = crypto.randomUUID()) {
  const raw = crypto.randomBytes(48).toString('base64url');
  const row = await prisma.refreshToken.create({
    data: {
      userId,
      familyId,
      tokenHash: sha256(raw),
      expiresAt: new Date(Date.now() + env.REFRESH_TOKEN_TTL_DAYS * 86_400_000),
    },
  });
  return { raw, row };
}

/**
 * Rotate: the presented token is revoked and replaced. Presenting an already
 * revoked token means it was stolen/replayed → revoke the whole family.
 */
export async function rotateRefreshToken(raw: string) {
  const existing = await prisma.refreshToken.findUnique({
    where: { tokenHash: sha256(raw) },
    include: { user: true },
  });
  if (!existing) throw new HttpError(401, 'Invalid refresh token', 'invalid_refresh');
  if (existing.revokedAt) {
    await prisma.refreshToken.updateMany({
      where: { familyId: existing.familyId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    throw new HttpError(401, 'Refresh token reuse detected; please sign in again', 'refresh_reuse');
  }
  if (existing.expiresAt < new Date() || existing.user.status !== 'active') {
    throw new HttpError(401, 'Refresh token expired', 'invalid_refresh');
  }
  const next = await issueRefreshToken(existing.userId, existing.familyId);
  await prisma.refreshToken.update({
    where: { id: existing.id },
    data: { revokedAt: new Date(), replacedBy: next.row.id },
  });
  return { user: existing.user, refreshToken: next.raw };
}

export async function revokeRefreshToken(raw: string) {
  await prisma.refreshToken.updateMany({
    where: { tokenHash: sha256(raw), revokedAt: null },
    data: { revokedAt: new Date() },
  });
}
