/**
 * The web portal's offline queue for game sessions: each session is saved in the browser first (with a client id)
 * and uploaded in batches with POST /games/sessions. Anything that can't be sent yet stays and goes next time
 * (opening Games, or the browser coming back online). The server stores each client id once.
 */
import { api, call, type Schemas } from '../api/client';

export const PENDING_KEY = 'mp.games.pending';

type Item = Schemas['GameSessionBatchItem'];
export type BatchResult = Schemas['GameSessionBatchResult'];

export function pendingSessions(): Item[] {
  try {
    return JSON.parse(localStorage.getItem(PENDING_KEY) ?? '[]') as Item[];
  } catch {
    return [];
  }
}

function setPending(list: Item[]) {
  try {
    localStorage.setItem(PENDING_KEY, JSON.stringify(list));
  } catch {
    /* storage full or blocked: the upload is still attempted */
  }
}

export interface PlayedSession {
  gameId: string;
  startedAt: Date;
  result: { completed: boolean; metrics: Record<string, unknown>; freeText?: string; mode?: string; feelingAfter?: number };
}

/** Queue one session and try to upload everything queued. */
export async function recordSession(s: PlayedSession): Promise<BatchResult | null> {
  const item: Item = {
    clientId: crypto.randomUUID(),
    gameId: s.gameId,
    startedAt: s.startedAt.toISOString(),
    endedAt: new Date().toISOString(),
    completed: !!s.result.completed,
    localHour: s.startedAt.getHours(),
    metrics: s.result.metrics ?? {},
    ...(s.result.freeText ? { freeText: s.result.freeText } : {}),
    ...(s.result.mode ? { mode: s.result.mode } : {}),
    ...(s.result.feelingAfter ? { feelingAfter: s.result.feelingAfter } : {}),
    source: 'web',
  };
  setPending([...pendingSessions(), item]);
  return flushSessions();
}

let flushing: Promise<BatchResult | null> | null = null;

/** Upload whatever is queued (one upload at a time). Created, duplicate and rejected items leave the queue. */
export function flushSessions(): Promise<BatchResult | null> {
  if (flushing) return flushing;
  flushing = (async () => {
    const queued = pendingSessions();
    if (!queued.length) return null;
    try {
      const res = await call(api.POST('/games/sessions', { body: { sessions: queued.slice(0, 50) } }));
      const done = new Set(res.results.map((r) => r.clientId));
      setPending(pendingSessions().filter((i) => !done.has(i.clientId)));
      return res;
    } catch {
      return null; // offline or the server is down: try again later
    }
  })().finally(() => {
    flushing = null;
  });
  return flushing;
}
