/**
 * Daily housekeeping, called by Vercel Cron (vercel.json "crons"), which sends CRON_SECRET as a bearer token.
 * The serverless deployment has no long-running process, so this is how its daily jobs run. Without
 * CRON_SECRET set, the endpoint refuses every call.
 */
import { timingSafeEqual } from 'crypto';
import { Router } from 'express';
import { asyncHandler, HttpError } from '../lib/errors';
import { env } from '../lib/env';
import { runDailyMedicine } from '../jobs/reminders';
import { runScanPhotoCleanup } from './prescriptionScans';

export const cronRouter = Router();

const sameSecret = (got: string, want: string) => {
  const a = Buffer.from(got), b = Buffer.from(want);
  return a.length === b.length && timingSafeEqual(a, b);
};

cronRouter.get(
  '/internal/cron/daily',
  asyncHandler(async (req, res) => {
    if (!env.CRON_SECRET || !sameSecret(req.header('authorization') ?? '', `Bearer ${env.CRON_SECRET}`)) throw new HttpError(401, 'Unauthorized', 'unauthorized');
    const medicine = await runDailyMedicine();
    const scanPhotos = await runScanPhotoCleanup();
    res.set('Cache-Control', 'no-store').json({ medicine, scanPhotos });
  }),
);
