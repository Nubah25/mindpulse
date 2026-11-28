/**
 * Push notifications via FCM. Firebase never stores records — only delivers
 * notifications. Real FCM sending is wired in Phase 5 (medicine reminders);
 * until FCM_* env vars are configured this logs and returns.
 */
import { prisma } from './prisma';

export interface PushMessage {
  title: string;
  body: string;
  data?: Record<string, string>;
}

export const sentPushes: { userId: string; msg: PushMessage }[] = []; // inspected by tests

export async function notifyUser(userId: string, msg: PushMessage): Promise<number> {
  try {
    const devices = await prisma.device.findMany({ where: { userId }, select: { fcmToken: true } });
    sentPushes.push({ userId, msg });
    if (!process.env.FCM_PROJECT_ID) {
      if (process.env.NODE_ENV === 'development') console.log(`[push:dry-run] ${devices.length} device(s): ${msg.title}`);
      return devices.length;
    }
    // TODO(phase 5): firebase-admin messaging().sendEachForMulticast
    return devices.length;
  } catch (e) {
    console.error('push failed', e);
    return 0;
  }
}
