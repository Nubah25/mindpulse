import { Router } from 'express';
import { prisma } from '../lib/prisma';
import { asyncHandler } from '../lib/errors';
import { requireAuth } from '../middleware/auth';

export const gamesRouter = Router();

/** Game catalogue + admin-editable content. Sessions endpoints arrive in Phase 3. */
gamesRouter.get(
  '/games',
  requireAuth,
  asyncHandler(async (_req, res) => {
    const games = await prisma.game.findMany({
      where: { isActive: true },
      orderBy: { createdAt: 'asc' },
      select: { id: true, title: true, titleBn: true, config: true, updatedAt: true },
    });
    res.json(games);
  }),
);
