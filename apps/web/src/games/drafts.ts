/**
 * Drafts of game sessions still being played, so a session isn't lost if the tab is closed or crashes.
 *
 * While a game runs, the game sends the session so far every 15 s and when the tab is hidden. The page keeps the
 * latest as a draft, under the client id the finished session will use. A finished session replaces its draft. A
 * draft whose page stopped updating it (closed, crashed) is "orphaned" and goes into the upload queue. The server
 * stores each client id once, so a draft and its finished session can never both be counted.
 *
 * Pure functions here; `queue.ts` keeps them in localStorage.
 */

export interface Draft<T> {
  item: T;
  savedAt: number;
  /** The page (tab) that is updating it. */
  page: string;
}
export type Drafts<T> = Record<string, Draft<T>>;

/** Longer than the gap between checkpoints, even in a background tab whose timers the browser slows to once a minute. */
export const ORPHAN_AFTER_MS = 3 * 60_000;

export const putDraft = <T extends { clientId: string }>(drafts: Drafts<T>, item: T, page: string, now: number): Drafts<T> => ({
  ...drafts,
  [item.clientId]: { item, savedAt: now, page },
});

export function dropDraft<T>(drafts: Drafts<T>, clientId: string): Drafts<T> {
  const { [clientId]: _gone, ...rest } = drafts;
  return rest;
}

/** Another page's draft that hasn't been updated for a while: that page is gone. */
export const isOrphan = <T>(d: Draft<T>, page: string, now: number) => d.page !== page && now - d.savedAt > ORPHAN_AFTER_MS;

/** Splits drafts into the items to queue for upload and the drafts to keep. */
export function takeDrafts<T>(drafts: Drafts<T>, take: (d: Draft<T>, clientId: string) => boolean): [T[], Drafts<T>] {
  const taken: T[] = [];
  const kept: Drafts<T> = {};
  for (const [id, d] of Object.entries(drafts)) {
    if (take(d, id)) taken.push(d.item);
    else kept[id] = d;
  }
  return [taken, kept];
}

/** Adds items to the upload queue; an item already queued under the same client id (the finished one) stays. */
export function addToQueue<T extends { clientId: string }>(queue: T[], items: T[]): T[] {
  const have = new Set(queue.map((i) => i.clientId));
  return [...queue, ...items.filter((i) => !have.has(i.clientId))];
}
