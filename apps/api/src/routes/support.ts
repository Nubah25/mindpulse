import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth } from '../middleware/auth';

export const supportRouter = Router();

export const DISCLAIMER =
  'MindPulse supports wellbeing. It does not diagnose and does not replace a doctor.';

/**
 * Everything the Emergency Support screen needs. Passing ?eventId= marks that
 * event as shown (opening is logged, spec §7.8).
 */
/** Helplines, trusted contacts and Safe Box availability — reused by chat/journal/game responses. */
export async function emergencyPayload(userId: string) {
  // One parallel round trip (it's on the crisis path): all active helplines, filtered by country here.
  const [profile, allHelplines, contacts, safeboxCount, pending] = await Promise.all([
    prisma.patientProfile.findUnique({ where: { userId }, select: { country: true } }),
    prisma.helpline.findMany({
      where: { isActive: true },
      orderBy: { name: 'asc' },
      select: { id: true, name: true, phone: true, hours: true, verified: true, country: true },
    }),
    prisma.emergencyContact.findMany({
      where: { userId },
      select: { id: true, name: true, phone: true, relation: true },
      orderBy: { createdAt: 'asc' },
    }),
    prisma.safeboxItemMeta.count({ where: { userId } }),
    prisma.supportEvent.findMany({
      where: { userId, acknowledgedAt: null, level: { in: ['emergency', 'extra_support'] } },
      orderBy: { createdAt: 'desc' },
      select: { id: true, trigger: true, level: true, createdAt: true, shownAt: true },
    }),
  ]);
  const country = profile?.country ?? 'BD';
  const helplines = allHelplines.filter((h) => h.country === country).map(({ country: _c, ...h }) => h);
  return {
    disclaimer: DISCLAIMER,
    helplines,
    emergencyContacts: contacts,
    emergencyNumber: profile?.country === 'BD' || !profile ? '999' : null,
    openSafeBox: safeboxCount > 0,
    pendingEvents: pending,
  };
}

supportRouter.get(
  '/support/emergency',
  requireAuth,
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const { eventId } = z.object({ eventId: z.string().uuid().optional() }).parse(req.query);
    // Mark as shown first so this response already reflects it.
    if (eventId) {
      await prisma.supportEvent.updateMany({ where: { id: eventId, userId, shownAt: null }, data: { shownAt: new Date() } });
    }
    res.json(await emergencyPayload(userId));
  }),
);

supportRouter.post(
  '/support/events/:id/ack',
  requireAuth,
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const ev = await prisma.supportEvent.findUnique({ where: { id } });
    if (!ev || ev.userId !== req.user!.id) throw new HttpError(404, 'Not found', 'not_found');
    await prisma.supportEvent.update({
      where: { id },
      data: { acknowledgedAt: ev.acknowledgedAt ?? new Date(), shownAt: ev.shownAt ?? new Date() },
    });
    res.status(204).end();
  }),
);
