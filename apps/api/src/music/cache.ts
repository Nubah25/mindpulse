/**
 * The short shared cache for provider pages (search, category, trending): this instance's memory first,
 * then Postgres (shared by every instance), then the provider. Identical requests arriving together share
 * one provider call. Keys are hashed, so nobody's search words are stored. A lifetime of 0 turns the shared
 * cache off (identical simultaneous requests are still combined).
 *
 * The shared copy never holds audio links (`audioUrl` is removed before it's written): those stay in this
 * instance's memory only. `shared: false` keeps a value out of Postgres entirely.
 */
import crypto from 'node:crypto';
import { prisma } from '../lib/prisma';

const mem = new Map<string, { exp: number; value: unknown }>();
const inflight = new Map<string, Promise<unknown>>();
const MEM_MAX = 500;

const hash = (key: string) => crypto.createHash('sha256').update(key).digest('base64url');

function coalesce<T>(k: string, fn: () => Promise<T>): Promise<T> {
  const running = inflight.get(k);
  if (running) return running as Promise<T>;
  const p = fn().finally(() => inflight.delete(k));
  inflight.set(k, p);
  return p;
}

function remember(k: string, value: unknown, ttlSec: number) {
  if (mem.size >= MEM_MAX) mem.delete(mem.keys().next().value!);
  mem.set(k, { exp: Date.now() + ttlSec * 1000, value });
}

const withoutAudio = (v: unknown) => JSON.parse(JSON.stringify(v, (k, x) => (k === 'audioUrl' ? undefined : x))) as object;

export async function cached<T>(key: string, ttlSec: number, fn: () => Promise<T>, opts: { shared?: boolean } = {}): Promise<T> {
  const shared = opts.shared !== false;
  const k = hash(key);
  if (ttlSec <= 0) return coalesce(k, fn);
  const m = mem.get(k);
  if (m && m.exp > Date.now()) return m.value as T;
  return coalesce(k, async () => {
    const row = shared ? await prisma.musicCache.findUnique({ where: { key: k } }).catch(() => null) : null;
    if (row && row.expiresAt.getTime() > Date.now()) {
      if (mem.size >= MEM_MAX) mem.delete(mem.keys().next().value!);
      mem.set(k, { exp: row.expiresAt.getTime(), value: row.value });
      return row.value as T;
    }
    const value = await fn();
    remember(k, value, ttlSec);
    if (shared) {
      const expiresAt = new Date(Date.now() + ttlSec * 1000);
      const stored = withoutAudio(value);
      void prisma.musicCache
        .upsert({ where: { key: k }, create: { key: k, value: stored, expiresAt }, update: { value: stored, expiresAt } })
        .catch(() => undefined);
    }
    return value;
  });
}

/** Nightly: drop expired shared-cache rows. */
export const pruneMusicCache = () => prisma.musicCache.deleteMany({ where: { expiresAt: { lt: new Date() } } });

export function _clearMusicCache() {
  mem.clear();
  inflight.clear();
}
