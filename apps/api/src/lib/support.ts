/**
 * Support escalation (spec §9). Called inside the same transaction as the
 * write that triggered it, so no client can skip it. The created event is
 * returned in the API response; a push goes out as a backup.
 */
import type { Prisma, SupportLevel, SupportTrigger } from '@prisma/client';
import type { Escalation } from '../scoring';
import { notifyUser } from './push';

export interface SupportEventDto {
  id: string;
  trigger: SupportTrigger;
  level: SupportLevel;
  createdAt: string;
}

export async function createSupportEvent(
  tx: Prisma.TransactionClient,
  userId: string,
  escalation: Escalation,
  context?: Record<string, unknown>,
): Promise<SupportEventDto> {
  const ev = await tx.supportEvent.create({
    data: {
      userId,
      trigger: escalation.trigger as SupportTrigger,
      level: escalation.level,
      context: (context ?? undefined) as Prisma.InputJsonValue | undefined,
    },
  });
  return { id: ev.id, trigger: ev.trigger, level: ev.level, createdAt: ev.createdAt.toISOString() };
}

/** Fire the backup push after the transaction commits. Never throws. */
export function pushSupportBackup(userId: string, ev: SupportEventDto | null) {
  if (!ev) return;
  void notifyUser(userId, {
    title: ev.level === 'emergency' ? 'We are here for you' : 'A little extra support',
    body: ev.level === 'emergency' ? 'Open MindPulse to see people you can reach right now.' : 'Open MindPulse for a calming plan.',
    data: { type: 'support_event', eventId: ev.id, level: ev.level },
  });
}
