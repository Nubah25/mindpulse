/**
 * Push notifications via FCM (HTTP v1). Firebase never stores records — it only delivers them.
 *
 * Configure with a Firebase service account (Project settings → Service accounts → Generate key):
 *   FCM_PROJECT_ID, FCM_CLIENT_EMAIL, FCM_PRIVATE_KEY  (the key with literal \n, as in the JSON file)
 * Without them every push is a dry run (logged in development, recorded for tests).
 * Tokens FCM reports as gone (UNREGISTERED / 404) are deleted.
 */
import jwt from 'jsonwebtoken';
import { prisma } from './prisma';

export interface PushMessage {
  title: string;
  body: string;
  /** String values only (FCM rule). `type` lets the app route a tap, e.g. medicine_reminder. */
  data?: Record<string, string>;
}

export const sentPushes: { userId: string; msg: PushMessage }[] = []; // inspected by tests

/** Swappable for tests. */
export let fetchImpl: typeof fetch = (...a) => fetch(...a);
export function setPushFetch(f: typeof fetch) {
  fetchImpl = f;
  cachedToken = null;
}

let cachedToken: { value: string; expiresAt: number } | null = null;

async function accessToken() {
  if (cachedToken && cachedToken.expiresAt > Date.now() + 60_000) return cachedToken.value;
  const now = Math.floor(Date.now() / 1000);
  const assertion = jwt.sign(
    { iss: process.env.FCM_CLIENT_EMAIL, scope: 'https://www.googleapis.com/auth/firebase.messaging', aud: 'https://oauth2.googleapis.com/token', iat: now, exp: now + 3600 },
    (process.env.FCM_PRIVATE_KEY ?? '').replace(/\\n/g, '\n'),
    { algorithm: 'RS256' },
  );
  const res = await fetchImpl('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }),
  });
  if (!res.ok) throw new Error(`FCM auth failed: ${res.status}`);
  const body = (await res.json()) as { access_token: string; expires_in: number };
  cachedToken = { value: body.access_token, expiresAt: Date.now() + body.expires_in * 1000 };
  return cachedToken.value;
}

export const fcmConfigured = () => !!(process.env.FCM_PROJECT_ID && process.env.FCM_CLIENT_EMAIL && process.env.FCM_PRIVATE_KEY);

/** Sends to every registered device of the user. Returns how many devices accepted it. Never throws. */
export async function notifyUser(userId: string, msg: PushMessage): Promise<number> {
  try {
    const devices = await prisma.device.findMany({ where: { userId }, select: { id: true, fcmToken: true } });
    sentPushes.push({ userId, msg });
    if (!fcmConfigured()) {
      if (process.env.NODE_ENV === 'development') console.log(`[push:dry-run] ${devices.length} device(s): ${msg.title}`);
      return devices.length;
    }
    if (!devices.length) return 0;
    const token = await accessToken();
    let ok = 0;
    for (const d of devices) {
      const res = await fetchImpl(`https://fcm.googleapis.com/v1/projects/${process.env.FCM_PROJECT_ID}/messages:send`, {
        method: 'POST',
        headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
        body: JSON.stringify({
          message: {
            token: d.fcmToken,
            notification: { title: msg.title, body: msg.body },
            data: msg.data ?? {},
            android: { priority: 'high', notification: { channel_id: msg.data?.type === 'medicine_reminder' ? 'medicine' : 'general' } },
            apns: { payload: { aps: { category: msg.data?.type === 'medicine_reminder' ? 'MEDICINE' : undefined } } },
          },
        }),
      });
      if (res.ok) ok++;
      else if (res.status === 404 || (await res.text()).includes('UNREGISTERED')) await prisma.device.delete({ where: { id: d.id } }).catch(() => undefined);
    }
    return ok;
  } catch (e) {
    console.error('push failed', e);
    return 0;
  }
}
