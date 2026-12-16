/**
 * "Never lose a recording": every voice note is kept in IndexedDB the moment the patient saves it, and removed only
 * after the server confirms the entry. Uploads are retried with growing waits, when the browser comes back online,
 * and when the app opens again. Notes belong to the account that recorded them.
 */
import { authFetch } from '../api/client';
import { backoffMs, dueNow, isRetryable, pendingFor, type PendingVoiceNote } from './voice';

const DB = 'mindpulse-voice';
const STORE = 'pending';
const listeners = new Set<() => void>();
const changed = () => listeners.forEach((l) => l());

/** Subscribe to changes in the waiting list (for the "Waiting to upload" cards and the sign-out warning). */
export function onPendingChange(fn: () => void) {
  listeners.add(fn);
  return () => {
    listeners.delete(fn);
  };
}

function open(): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(DB, 1);
    req.onupgradeneeded = () => req.result.createObjectStore(STORE, { keyPath: 'clientEntryId' });
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
}

async function tx<T>(mode: IDBTransactionMode, run: (s: IDBObjectStore) => IDBRequest<T>): Promise<T> {
  const db = await open();
  try {
    return await new Promise<T>((resolve, reject) => {
      const t = db.transaction(STORE, mode);
      const req = run(t.objectStore(STORE));
      t.oncomplete = () => resolve(req.result);
      t.onerror = () => reject(t.error);
      t.onabort = () => reject(t.error);
    });
  } finally {
    db.close();
  }
}

export const keepOnDevice = async (p: PendingVoiceNote) => {
  await tx('readwrite', (s) => s.put(p));
  changed();
};
export const removeFromDevice = async (id: string) => {
  await tx('readwrite', (s) => s.delete(id));
  changed();
};
const all = () => tx<PendingVoiceNote[]>('readonly', (s) => s.getAll() as IDBRequest<PendingVoiceNote[]>);

/** This account's notes still waiting to upload. */
export async function listPending(userId: string | undefined): Promise<PendingVoiceNote[]> {
  try {
    return pendingFor(await all(), userId);
  } catch {
    return [];
  }
}

export type UploadOutcome =
  | { status: 'saved'; body: { entry: { id: string }; supportEvent?: { id: string; level: string } | null } }
  | { status: 'waiting' }
  | { status: 'failed'; message: string };

/** Sends one note. Removes it from the device only when the server says it is saved. */
export async function uploadPending(p: PendingVoiceNote): Promise<UploadOutcome> {
  const form = new FormData();
  form.append('clientEntryId', p.clientEntryId);
  form.append('durationMs', String(Math.round(p.durationMs)));
  form.append('recordedAt', p.recordedAt);
  form.append('sha256', p.sha256);
  if (p.title) form.append('title', p.title);
  if (p.mood) form.append('mood', String(p.mood));
  if (p.waveform.length) form.append('waveform', JSON.stringify(p.waveform));
  form.append('source', 'web');
  form.append('audio', new File([p.blob], `voice-note.${p.mime.includes('mp4') ? 'm4a' : p.mime.includes('ogg') ? 'ogg' : 'webm'}`, { type: p.mime }));

  let status = 0;
  let body: unknown = null;
  try {
    const res = await authFetch('/journal/voice', { method: 'POST', body: form });
    status = res.status;
    body = await res.json().catch(() => null);
  } catch {
    status = 0; // offline or the connection dropped
  }

  if (status === 200 || status === 201) {
    await removeFromDevice(p.clientEntryId);
    return { status: 'saved', body: body as Extract<UploadOutcome, { status: 'saved' }>['body'] };
  }
  if (isRetryable(status)) {
    const attempts = p.attempts + 1;
    await keepOnDevice({ ...p, attempts, nextAt: Date.now() + backoffMs(attempts) });
    return { status: 'waiting' };
  }
  const message = (body as { error?: { message?: string } } | null)?.error?.message ?? 'The recording could not be saved.';
  await keepOnDevice({ ...p, failed: message });
  return { status: 'failed', message };
}

let flushing: Promise<number> | null = null;

/** Tries every note that is due (or all of them, for Try again). Resolves to how many were saved. */
export function flushPending(userId: string | undefined, opts: { force?: boolean } = {}): Promise<number> {
  if (!userId || typeof indexedDB === 'undefined') return Promise.resolve(0);
  flushing ??= (async () => {
    let saved = 0;
    const list = await listPending(userId);
    for (const p of opts.force ? list.filter((x) => !x.failed) : dueNow(list, Date.now())) {
      if ((await uploadPending(p)).status === 'saved') saved++;
    }
    return saved;
  })().finally(() => {
    flushing = null;
  });
  return flushing;
}
