/**
 * The play queue, as pure functions (unit-tested in test/queue.test.mjs).
 * `order` is the play order over `tracks` (shuffled or not); `pos` is where we are in it.
 */
export type Repeat = 'off' | 'all' | 'one';
export interface QueueTrack {
  id: string;
  source: string;
  streamUrl?: string | null;
}
export interface Queue<T extends QueueTrack = QueueTrack> {
  tracks: T[];
  order: number[];
  pos: number;
  shuffle: boolean;
  repeat: Repeat;
}

/**
 * What can go in a queue: our own calm tracks (with their file) and provider songs, whose audio link is
 * fetched when they start. YouTube plays in YouTube's player, never in the queue.
 */
export const playable = (t: QueueTrack) => t.source !== 'youtube' && (t.source !== 'bundled' || !!t.streamUrl);

function shuffled(n: number, first: number, random: () => number) {
  const rest = Array.from({ length: n }, (_, i) => i).filter((i) => i !== first);
  for (let i = rest.length - 1; i > 0; i--) {
    const j = Math.floor(random() * (i + 1));
    [rest[i], rest[j]] = [rest[j], rest[i]];
  }
  return [first, ...rest];
}

/** A queue of the playable tracks, starting at `startId` (or the first). Null when nothing can play. */
export function createQueue<T extends QueueTrack>(all: T[], startId?: string, opts: { shuffle?: boolean; repeat?: Repeat; random?: () => number } = {}): Queue<T> | null {
  const tracks = all.filter(playable);
  if (!tracks.length) return null;
  const random = opts.random ?? Math.random;
  const start = opts.shuffle && !startId ? Math.floor(random() * tracks.length) : Math.max(0, tracks.findIndex((t) => t.id === startId));
  const order = opts.shuffle ? shuffled(tracks.length, start, random) : tracks.map((_, i) => i);
  return { tracks, order, pos: opts.shuffle ? 0 : start, shuffle: !!opts.shuffle, repeat: opts.repeat ?? 'off' };
}

export const current = <T extends QueueTrack>(q: Queue<T>) => q.tracks[q.order[q.pos]];

/**
 * The next position. `auto` = the track ended on its own (repeat-one replays it); a skip by the person
 * always moves on. Null at the end of the queue with repeat off.
 */
export function next<T extends QueueTrack>(q: Queue<T>, auto = false): Queue<T> | null {
  if (auto && q.repeat === 'one') return { ...q };
  if (q.pos + 1 < q.order.length) return { ...q, pos: q.pos + 1 };
  return q.repeat === 'off' ? null : { ...q, pos: 0 };
}

export function prev<T extends QueueTrack>(q: Queue<T>): Queue<T> {
  if (q.pos > 0) return { ...q, pos: q.pos - 1 };
  return q.repeat === 'all' ? { ...q, pos: q.order.length - 1 } : { ...q };
}

/** Turning shuffle on keeps the current track playing and shuffles the rest; off restores the list order. */
export function toggleShuffle<T extends QueueTrack>(q: Queue<T>, random: () => number = Math.random): Queue<T> {
  const now = q.order[q.pos];
  if (q.shuffle) return { ...q, shuffle: false, order: q.tracks.map((_, i) => i), pos: now };
  return { ...q, shuffle: true, order: shuffled(q.tracks.length, now, random), pos: 0 };
}

export const cycleRepeat = (r: Repeat): Repeat => (r === 'off' ? 'all' : r === 'all' ? 'one' : 'off');

/** A track that can't load is skipped — unless every track has failed, then stop. */
export function skipFailed<T extends QueueTrack>(q: Queue<T>, failed: Set<string>): Queue<T> | null {
  let n: Queue<T> | null = q;
  for (let i = 0; i < q.order.length; i++) {
    n = next(n, false) ?? null;
    if (!n) return null;
    if (!failed.has(current(n).id)) return n;
  }
  return null;
}

/** More songs at the end of the queue (playable ones not already in it); the current song keeps playing. */
export function appendTracks<T extends QueueTrack>(q: Queue<T>, more: T[]): Queue<T> {
  const have = new Set(q.tracks.map((t) => t.id));
  const add = more.filter((t) => playable(t) && !have.has(t.id) && !!have.add(t.id));
  if (!add.length) return q;
  return { ...q, tracks: [...q.tracks, ...add], order: [...q.order, ...add.map((_, i) => q.tracks.length + i)] };
}

/** Jump to a position in the play order (the Up next list). */
export const jumpTo = <T extends QueueTrack>(q: Queue<T>, pos: number): Queue<T> => ({ ...q, pos: Math.max(0, Math.min(q.order.length - 1, pos)) });

/** Songs coming up after the current one, in play order (with their position), at most [n]. */
export const upNext = <T extends QueueTrack>(q: Queue<T>, n = 20): { pos: number; track: T }[] =>
  q.order.slice(q.pos + 1, q.pos + 1 + n).map((i, k) => ({ pos: q.pos + 1 + k, track: q.tracks[i] }));
