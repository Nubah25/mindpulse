import type { NextFunction, Request, Response } from 'express';
import { HttpError } from '../lib/errors';
import { verifyAccessToken } from '../lib/tokens';

type Role = 'patient' | 'admin' | 'pharmacist_reviewer';

export function requireAuth(req: Request, _res: Response, next: NextFunction) {
  const h = req.header('authorization');
  if (!h?.startsWith('Bearer ')) return next(new HttpError(401, 'Sign in required', 'unauthenticated'));
  try {
    req.user = verifyAccessToken(h.slice(7));
    next();
  } catch {
    next(new HttpError(401, 'Session expired', 'token_expired'));
  }
}

export const requireRole =
  (...roles: Role[]) =>
  (req: Request, _res: Response, next: NextFunction) => {
    if (!req.user) return next(new HttpError(401, 'Sign in required', 'unauthenticated'));
    if (!roles.includes(req.user.role)) return next(new HttpError(403, 'Not allowed', 'forbidden'));
    next();
  };

/** Signed-in patients only. Anyone else is told nothing exists here (404), not "forbidden". */
export function patientOnly(req: Request, _res: Response, next: NextFunction) {
  if (req.user?.role !== 'patient') return next(new HttpError(404, 'Not found', 'not_found'));
  next();
}
