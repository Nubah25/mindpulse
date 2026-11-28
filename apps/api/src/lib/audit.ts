import type { Request } from 'express';
import { prisma } from './prisma';

export async function audit(
  req: Request,
  action: string,
  entityType: string,
  entityId?: string | null,
  details?: Record<string, unknown>,
) {
  await prisma.auditLog.create({
    data: {
      actorId: req.user?.id ?? null,
      action,
      entityType,
      entityId: entityId ?? null,
      details: (details ?? undefined) as never,
      ip: req.ip,
    },
  });
}
