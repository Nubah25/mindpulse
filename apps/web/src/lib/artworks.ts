/**
 * MoodCanvas's My Gallery on the web: pictures live in this browser (IndexedDB), per person.
 * Only when "Keep my artwork in sync" (the canvasSync game option) is on does a private copy go to the API, and
 * pictures saved on another device come back down. Nothing here ever looks at the pictures.
 *
 * The shape is the game's own (packages/games: Artwork.toJson): { meta, png (base64), state }.
 */
import { api, call } from '../api/client';

export interface ArtworkMeta {
  id: string;
  mode: 'free' | 'coloring';
  title: string;
  createdAt: string;
  updatedAt: string;
  designId?: string | null;
  category?: string | null;
  difficulty?: string | null;
  completed: boolean;
  progress: number;
  thumb?: string | null;
  synced?: boolean;
}

export interface Artwork {
  meta: ArtworkMeta;
  png: string;
  state: Record<string, unknown>;
}

export const artworksSupported = () => typeof indexedDB !== 'undefined';

const STORE = 'art';

function open(userId: string): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(`mindpulse-art-${userId}`, 1);
    req.onupgradeneeded = () => req.result.createObjectStore(STORE, { keyPath: 'meta.id' });
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
}

function run<T>(userId: string, mode: IDBTransactionMode, fn: (s: IDBObjectStore) => IDBRequest<T>): Promise<T> {
  return open(userId).then(
    (db) =>
      new Promise<T>((resolve, reject) => {
        const t = db.transaction(STORE, mode);
        const r = fn(t.objectStore(STORE));
        t.oncomplete = () => {
          db.close();
          resolve(r.result);
        };
        t.onerror = () => reject(t.error);
        t.onabort = () => reject(t.error);
      }),
  );
}

const newest = (a: ArtworkMeta, b: ArtworkMeta) => b.updatedAt.localeCompare(a.updatedAt);

export async function listLocal(userId: string): Promise<ArtworkMeta[]> {
  const all = await run<Artwork[]>(userId, 'readonly', (s) => s.getAll());
  return all.map((a) => a.meta).sort(newest);
}

export const loadLocal = (userId: string, id: string) => run<Artwork | undefined>(userId, 'readonly', (s) => s.get(id)).then((a) => a ?? null);
export const saveLocal = (userId: string, a: Artwork) => run(userId, 'readwrite', (s) => s.put(a));
export const deleteLocal = (userId: string, id: string) => run(userId, 'readwrite', (s) => s.delete(id));

// ───────────── Sync (only while canvasSync is on) ─────────────

async function upload(a: Artwork): Promise<boolean> {
  const m = a.meta;
  try {
    await call(
      api.PUT('/games/mood-canvas/artworks/{id}', {
        params: { path: { id: m.id } },
        body: {
          mode: m.mode,
          title: m.title,
          ...(m.mode === 'coloring' && m.designId ? { designId: m.designId } : {}),
          ...(m.mode === 'coloring' && m.category ? { category: m.category as never } : {}),
          ...(m.mode === 'coloring' && m.difficulty ? { difficulty: m.difficulty as never } : {}),
          completed: m.completed,
          progress: m.progress,
          createdAt: m.createdAt,
          updatedAt: m.updatedAt,
          png: a.png,
          ...(m.thumb ? { thumb: m.thumb } : {}),
          state: a.state,
        },
      }),
    );
    return true;
  } catch {
    return false; // offline, too big for the network, or sync was just turned off: it stays on this device
  }
}

/** Saves on this device, and (sync on) keeps the private server copy up to date. */
export async function saveArtwork(userId: string, a: Artwork, sync: boolean) {
  const synced = sync ? await upload(a) : false;
  await saveLocal(userId, { ...a, meta: { ...a.meta, synced } });
}

export async function deleteArtwork(userId: string, id: string, sync: boolean) {
  await deleteLocal(userId, id);
  if (sync) await call(api.DELETE('/games/mood-canvas/artworks/{id}', { params: { path: { id } } })).catch(() => undefined);
}

/**
 * With sync on: bring down pictures saved on another device (or newer there), and send up the ones this browser
 * has that the server doesn't. Best effort; the gallery always shows what's on this device.
 */
export async function syncAll(userId: string): Promise<void> {
  let remote: ArtworkMeta[];
  try {
    remote = (await call(api.GET('/games/mood-canvas/artworks'))) as ArtworkMeta[];
  } catch {
    return;
  }
  const local = new Map((await listLocal(userId)).map((m) => [m.id, m]));
  for (const r of remote) {
    const l = local.get(r.id);
    if (l && l.updatedAt >= r.updatedAt) continue;
    try {
      const full = (await call(api.GET('/games/mood-canvas/artworks/{id}', { params: { path: { id: r.id } } }))) as ArtworkMeta & { png: string; state: Record<string, unknown> };
      const { png, state, ...meta } = full;
      await saveLocal(userId, { meta: { ...meta, synced: true }, png, state });
    } catch {
      /* try again next time */
    }
  }
  const remoteIds = new Map(remote.map((r) => [r.id, r.updatedAt]));
  for (const l of local.values()) {
    const at = remoteIds.get(l.id);
    if (at && at >= l.updatedAt) continue;
    const a = await loadLocal(userId, l.id);
    if (a) await saveArtwork(userId, a, true);
  }
}

/** Download a picture as a PNG file. */
export function downloadPng(png: string, name: string) {
  const bytes = Uint8Array.from(atob(png), (c) => c.charCodeAt(0));
  const url = URL.createObjectURL(new Blob([bytes], { type: 'image/png' }));
  const a = document.createElement('a');
  a.href = url;
  a.download = `${name.replace(/[^\w.-]+/g, '-')}.png`;
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 10_000);
}

export const pngBlob = (png: string) => new Blob([Uint8Array.from(atob(png), (c) => c.charCodeAt(0))], { type: 'image/png' });
