/**
 * The web portal's offline queue for game sessions: each session is saved in the browser first (with a client id)
 * and uploaded in batches with POST /games/sessions. Anything that can't be sent yet stays and goes next time
 * (opening Games, or the browser coming back online). The server stores each client id once.
 *
 * A game still being played is kept as a draft (drafts.ts), so closing the tab mid-game doesn't lose the session.
 */
import { api, call, type Schemas } from '../api/client';
import { addToQueue, dropDraft, isOrphan, putDraft, takeDrafts, type Drafts } from './drafts';

export const PENDING_KEY = 'mp.games.pending';
export const DRAFTS_KEY = 'mp.games.drafts';
/** This tab, so its own drafts are never taken for orphans while it is open. */
const PAGE = crypto.randomUUID();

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

function toItem(s: PlayedSession, clientId: string): Item {
  return {
    clientId,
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
}

function drafts(): Drafts<Item> {
  try {
    return JSON.parse(localStorage.getItem(DRAFTS_KEY) ?? '{}') as Drafts<Item>;
  } catch {
    return {};
  }
}

function setDrafts(d: Drafts<Item>) {
  try {
    localStorage.setItem(DRAFTS_KEY, JSON.stringify(d));
  } catch {
    /* storage full or blocked */
  }
}

/** The session so far (the game's checkpoint), kept until the finished session replaces it. See drafts.ts. */
export function saveDraft(s: PlayedSession, clientId: string) {
  setDrafts(putDraft(drafts(), toItem(s, clientId), PAGE, Date.now()));
}

/**
 * Leaving a game without its finished session (the page unmounts, or the tab is closing): queue its draft now.
 * Synchronous, so it works in `pagehide`.
 */
export function queueDraft(clientId: string) {
  const [items, kept] = takeDrafts(drafts(), (_, id) => id === clientId);
  if (!items.length) return;
  setPending(addToQueue(pendingSessions(), items));
  setDrafts(kept);
}

/** Queue one finished session (replacing its draft) and try to upload everything queued. */
export async function recordSession(s: PlayedSession, clientId: string = crypto.randomUUID()): Promise<BatchResult | null> {
  setPending([...pendingSessions().filter((i) => i.clientId !== clientId), toItem(s, clientId)]);
  setDrafts(dropDraft(drafts(), clientId));
  return flushSessions();
}

let flushing: Promise<BatchResult | null> | null = null;

/** Upload whatever is queued (one upload at a time). Created, duplicate and rejected items leave the queue. */
export function flushSessions(): Promise<BatchResult | null> {
  if (flushing) return flushing;
  flushing = (async () => {
    // Drafts left by a tab that was closed or crashed mid-game.
    const [orphans, kept] = takeDrafts(drafts(), (d) => isOrphan(d, PAGE, Date.now()));
    if (orphans.length) {
      setPending(addToQueue(pendingSessions(), orphans));
      setDrafts(kept);
    }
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
