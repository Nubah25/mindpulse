/**
 * Calls to music providers: 5 s timeout, one retry on a network error or 5xx, Retry-After on 429, and a
 * 60 s pause after 5 failures in a row. Errors never contain the URL (it may hold someone's search words).
 */
import { PROVIDER_TIMEOUT_MS } from './config';
import { countRequest } from './budget';
import { ProviderDownError, ProviderLimitedError, type ProviderId } from './types';

const PAUSE_AFTER = 5;
const PAUSE_MS = 60_000;
const state = new Map<ProviderId, { fails: number; pausedUntil: number }>();
const st = (p: ProviderId) => state.get(p) ?? (state.set(p, { fails: 0, pausedUntil: 0 }), state.get(p)!);

export const providerPaused = (p: ProviderId) => st(p).pausedUntil > Date.now();

function failed(p: ProviderId, reason: string): never {
  const s = st(p);
  s.fails++;
  if (s.fails >= PAUSE_AFTER) {
    s.pausedUntil = Date.now() + PAUSE_MS;
    s.fails = 0;
  }
  throw new ProviderDownError(p, reason);
}

/**
 * GET JSON from a provider. Resolves with `{ status, body }` for 2xx and 4xx (the caller decides what a
 * 400/404 means); throws ProviderDownError for timeouts, network errors, 5xx and pauses.
 */
export async function providerGet(p: ProviderId, url: string, headers: Record<string, string> = {}): Promise<{ status: number; body: unknown }> {
  const s = st(p);
  if (s.pausedUntil > Date.now()) throw new ProviderLimitedError(p, 'paused');
  for (let attempt = 0; attempt < 2; attempt++) {
    countRequest(p);
    let res: Response;
    try {
      res = await fetch(url, { headers: { accept: 'application/json', ...headers }, signal: AbortSignal.timeout(PROVIDER_TIMEOUT_MS) });
    } catch (e) {
      const timeout = (e as Error).name === 'TimeoutError' || (e as Error).name === 'AbortError';
      if (attempt === 0 && !timeout) continue; // a network blip: try once more (a timeout already took 5 s)
      failed(p, timeout ? 'timeout' : 'network');
    }
    if (res.status === 429) {
      const ra = Number(res.headers.get('retry-after'));
      s.pausedUntil = Date.now() + Math.min(Number.isFinite(ra) && ra > 0 ? ra * 1000 : PAUSE_MS, 10 * 60_000);
      throw new ProviderLimitedError(p, 'rate limited');
    }
    if (res.status >= 500) {
      if (attempt === 0) continue;
      failed(p, `status ${res.status}`);
    }
    let body: unknown = null;
    try {
      body = await res.json();
    } catch {
      if (res.ok) failed(p, 'bad response');
    }
    if (res.ok) s.fails = 0;
    return { status: res.status, body };
  }
  return failed(p, 'unreachable');
}

export function _resetProviderState() {
  state.clear();
}
