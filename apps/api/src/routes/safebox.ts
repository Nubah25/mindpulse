/**
 * Safe Box (spec §7.5). The photos, voice notes, playlists and notes themselves
 * stay encrypted on the person's device. The server only keeps a title and kind
 * so the companion and Emergency Support know there is something to suggest.
 */
import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';

export const safeboxRouter = Router();
safeboxRouter.use('/safebox', requireAuth, requireRole('patient'));

const select = { id: true, localItemId: true, kind: true, title: true, createdAt: true } as const;

safeboxRouter.get(
  '/safebox/meta',
  asyncHandler(async (req, res) => {
    res.json(await prisma.safeboxItemMeta.findMany({ where: { userId: req.user!.id }, orderBy: { createdAt: 'desc' }, select }));
  }),
);

safeboxRouter.post(
  '/safebox/meta',
  asyncHandler(async (req, res) => {
    const body = z
      .object({
        localItemId: z.string().trim().min(1).max(80),
        kind: z.enum(['photo', 'voice', 'playlist', 'note']),
        title: z.string().trim().min(1).max(120),
      })
      .parse(req.body);
    const userId = req.user!.id;
    const row = await prisma.safeboxItemMeta.upsert({
      where: { userId_localItemId: { userId, localItemId: body.localItemId } },
      create: { userId, ...body },
      update: { kind: body.kind, title: body.title },
      select,
    });
    res.status(201).json(row);
  }),
);

safeboxRouter.delete(
  '/safebox/meta/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const row = await prisma.safeboxItemMeta.findUnique({ where: { id } });
    if (!row || row.userId !== req.user!.id) throw new HttpError(404, 'Not found', 'not_found');
    await prisma.safeboxItemMeta.delete({ where: { id } });
    res.status(204).end();
  }),
);
