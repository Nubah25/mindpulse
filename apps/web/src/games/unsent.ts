/**
 * Game progress and the sound setting changed while offline: kept in the browser and sent when the connection is
 * back (opening Games, or the browser coming back online), like the session queue. Progress keeps the time it was
 * made, and the server keeps the newest progress, so a late upload never overwrites something newer from the phone.
 */
import { api, ApiError, call, type Schemas } from '../api/client';

export const UNSENT_KEY = 'mp.games.unsent';

interface Unsent {
  progress?: Record<string, { state: Record<string, unknown>; updatedAt: string }>;
  settings?: Schemas['GameSettingsInput'];
}

/** Only a failed connection (or a server error) is worth retrying; a request the server refused never will be. */
const retryable = (e: unknown) => !(e instanceof ApiError) || e.status >= 500 || e.status === 401;

function read(): Unsent {
  try {
    return JSON.parse(localStorage.getItem(UNSENT_KEY) ?? '{}') as Unsent;
  } catch {
    return {};
  }
}

function write(u: Unsent) {
  try {
    if (!u.settings && !Object.keys(u.progress ?? {}).length) localStorage.removeItem(UNSENT_KEY);
    else localStorage.setItem(UNSENT_KEY, JSON.stringify(u));
  } catch {
    /* storage full or blocked */
  }
}

const putProgress = (gameId: string, body: { state: Record<string, unknown>; updatedAt: string }) =>
  call(api.PUT('/games/progress/{gameId}', { params: { path: { gameId } }, body: { ...body, platform: 'web' } }));

/** Save a game's progress; offline, it waits here. */
export async function saveProgress(gameId: string, state: Record<string, unknown>, updatedAt = new Date().toISOString()) {
  const forget = () => {
    const u = read();
    const waiting = u.progress?.[gameId];
    if (waiting && waiting.updatedAt <= updatedAt) delete u.progress![gameId]; // this one is as new or newer
    write(u);
  };
  try {
    await putProgress(gameId, { state, updatedAt });
    forget();
  } catch (e) {
    if (!retryable(e)) return forget();
    const u = read();
    const waiting = u.progress?.[gameId];
    if (!waiting || waiting.updatedAt < updatedAt) write({ ...u, progress: { ...u.progress, [gameId]: { state, updatedAt } } });
  }
}

/** Save the game settings; offline, they wait here. Returns the server's copy when it was saved. */
export async function saveSettings(body: Schemas['GameSettingsInput']): Promise<Schemas['GameSettings'] | null> {
  try {
    const saved = await call(api.PUT('/games/settings', { body }));
    const u = read();
    delete u.settings;
    write(u);
    return saved;
  } catch (e) {
    const u = read();
    if (retryable(e)) u.settings = body;
    else delete u.settings;
    write(u);
    return null;
  }
}

/** Whatever is waiting. */
export const unsent = read;

let flushing: Promise<void> | null = null;

/** Send what is waiting (one flush at a time). Anything that still can't go stays for next time. */
export function flushUnsent(): Promise<void> {
  flushing ??= (async () => {
    const u = read();
    for (const [gameId, p] of Object.entries(u.progress ?? {})) await saveProgress(gameId, p.state, p.updatedAt);
    if (u.settings) await saveSettings(u.settings);
  })().finally(() => {
    flushing = null;
  });
  return flushing;
}
