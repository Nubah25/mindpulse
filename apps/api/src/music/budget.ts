/**
 * Request budgets per provider per calendar month (UTC). Counts are kept in Postgres (shared by every
 * server instance), added up in memory and written in small batches so a request never waits for them.
 *
 * Jamendo (about 35,000 requests a month for every user together):
 *   80 % used → no Jamendo in search;  95 % used → Jamendo only for songs people already saved.
 */
import { prisma } from '../lib/prisma';
import { musicConfig } from './config';
import type { ProviderId } from './types';

export type Purpose = 'search' | 'browse' | 'saved';

const pending = new Map<string, number>(); // "provider|month" → requests not yet written
const known = new Map<string, { count: number; at: number }>(); // last count read from the database
let lastFlush = Date.now();
let flushing: Promise<void> | null = null;
const READ_TTL_MS = 60_000;

export const monthKey = (d = new Date()) => d.toISOString().slice(0, 7);
const key = (p: ProviderId, m = monthKey()) => `${p}|${m}`;

export function countRequest(provider: ProviderId) {
  if (provider === 'local') return;
  const k = key(provider);
  pending.set(k, (pending.get(k) ?? 0) + 1);
  const total = [...pending.values()].reduce((a, b) => a + b, 0);
  if (total >= 5 || Date.now() - lastFlush > 15_000) void flushUsage().catch(() => undefined);
}

/** Write the pending counts (one statement per provider-month). */
export function flushUsage(): Promise<void> {
  if (flushing) return flushing;
  const batch = [...pending.entries()];
  pending.clear();
  lastFlush = Date.now();
  if (!batch.length) return Promise.resolve();
  flushing = (async () => {
    try {
      for (const [k, n] of batch) {
        const [provider, month] = k.split('|');
        await prisma.$executeRaw`
          INSERT INTO music_provider_usage (provider, month, count, updated_at) VALUES (${provider}, ${month}, ${n}, now())
          ON CONFLICT (provider, month) DO UPDATE SET count = music_provider_usage.count + EXCLUDED.count, updated_at = now()`;
        const c = known.get(k);
        if (c) c.count += n;
      }
    } catch {
      // Put them back; the next flush tries again.
      for (const [k, n] of batch) pending.set(k, (pending.get(k) ?? 0) + n);
    } finally {
      flushing = null;
    }
  })();
  return flushing;
}

/** Requests used this month (database + not yet written). */
export async function usage(provider: ProviderId): Promise<number> {
  const k = key(provider);
  let c = known.get(k);
  if (!c || Date.now() - c.at > READ_TTL_MS) {
    const [provider_, month] = k.split('|');
    const row = await prisma.musicProviderUsage.findUnique({ where: { provider_month: { provider: provider_, month } }, select: { count: true } }).catch(() => null);
    c = { count: row?.count ?? 0, at: Date.now() };
    known.set(k, c);
  }
  return c.count + (pending.get(k) ?? 0);
}

export async function allowed(provider: ProviderId, purpose: Purpose): Promise<boolean> {
  if (provider !== 'jamendo') return true;
  const share = (await usage('jamendo')) / Math.max(1, musicConfig.jamendoMonthlyLimit());
  if (share >= 0.95) return purpose === 'saved';
  if (share >= 0.8) return purpose !== 'search';
  return true;
}

export function _resetUsage() {
  pending.clear();
  known.clear();
}
