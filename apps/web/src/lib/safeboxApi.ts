/**
 * Safe Box on the server: the same items on the phone and the web. The server keeps the content encrypted and only
 * gives it back to its owner. Items made in this browser before this change are still in IndexedDB (lib/safebox.ts);
 * `moveBrowserItems` sends them up once, keeping each local copy until the server has confirmed it.
 */
import { ApiError, api, authFetch, call, type Schemas } from '../api/client';
import { deleteItem as deleteLocal, listItems as listLocal, safeboxSupported, type SafeboxKind } from './safebox';

export type SafeboxEntry = Schemas['SafeboxContent'];

/** Vercel accepts request bodies up to about 4.5 MB. */
export const MAX_FILE_BYTES = 4 * 1024 * 1024;
/** Photos are made smaller first, like the phone does. */
const PHOTO_EDGE = 2048;

export const listSafebox = () => call(api.GET('/safebox/items')).then((p) => p.items);

export interface SafeboxDraft {
  id: string;
  kind: SafeboxKind;
  title: string;
  text?: string;
  caption?: string;
  durationSec?: number;
  createdAt?: string;
}

/** Create or update; then, if there is one, send the file. Resolves only when the server has both. */
export async function saveSafebox(d: SafeboxDraft, file?: Blob | null): Promise<SafeboxEntry> {
  let item = await call(
    api.PUT('/safebox/items/{itemId}', {
      params: { path: { itemId: d.id } },
      body: { kind: d.kind, title: d.title, text: d.text ?? null, caption: d.caption ?? null, durationSec: d.durationSec != null ? Math.round(d.durationSec) : null, ...(d.createdAt && { createdAt: d.createdAt }) },
    }),
  );
  if (file && !item.deleted) item = await uploadFile(d.id, d.kind === 'photo' ? await smallerPhoto(file) : file);
  return item;
}

async function uploadFile(id: string, file: Blob): Promise<SafeboxEntry> {
  if (file.size > MAX_FILE_BYTES) throw new ApiError(413, 'too_large', 'too_large');
  const res = await authFetch(`/safebox/items/${encodeURIComponent(id)}/file`, {
    method: 'POST',
    headers: { 'Content-Type': file.type || 'application/octet-stream' },
    body: file,
  });
  const json = await res.json().catch(() => null);
  if (!res.ok) throw new ApiError(res.status, json?.error?.code ?? 'error', json?.error?.message ?? 'error');
  return json as SafeboxEntry;
}

export const deleteSafebox = (id: string) => call(api.DELETE('/safebox/items/{itemId}', { params: { path: { itemId: id } } }));

/** The photo or voice note, for its owner only. */
export async function safeboxFile(id: string): Promise<Blob> {
  const res = await authFetch(`/safebox/items/${encodeURIComponent(id)}/file`);
  if (!res.ok) throw new ApiError(res.status, 'file', 'file');
  return res.blob();
}

/** A photo no bigger than 2048 px on its longest side, as JPEG, unless it is already small. */
export async function smallerPhoto(file: Blob): Promise<Blob> {
  if (typeof createImageBitmap !== 'function' || file.type === 'image/gif') return file;
  let bmp: ImageBitmap;
  try {
    bmp = await createImageBitmap(file);
  } catch {
    return file; // the server says so if it can't be used
  }
  const scale = Math.min(1, PHOTO_EDGE / Math.max(bmp.width, bmp.height));
  if (scale === 1 && file.size <= 1.5 * 1024 * 1024) {
    bmp.close();
    return file;
  }
  const canvas = document.createElement('canvas');
  canvas.width = Math.round(bmp.width * scale);
  canvas.height = Math.round(bmp.height * scale);
  canvas.getContext('2d')!.drawImage(bmp, 0, 0, canvas.width, canvas.height);
  bmp.close();
  const out = await new Promise<Blob | null>((r) => canvas.toBlob(r, 'image/jpeg', 0.85));
  return out ?? file;
}

export interface MoveResult {
  moved: number;
  /** Still only in this browser: they stay, marked, and are tried again later. */
  waiting: string[];
}

/**
 * Items saved in this browser before the Safe Box was kept with the account. Each is sent with its own id (so a
 * repeat never makes a copy) and removed from the browser only after the server has it.
 */
export async function moveBrowserItems(userId: string, onServer: Set<string>): Promise<MoveResult> {
  if (!safeboxSupported()) return { moved: 0, waiting: [] };
  const local = await listLocal(userId).catch(() => []);
  let moved = 0;
  const waiting: string[] = [];
  for (const it of local) {
    try {
      if (!onServer.has(it.id)) {
        await saveSafebox({ id: it.id, kind: it.kind, title: it.title, text: it.text, caption: it.caption, durationSec: it.durationSec, createdAt: it.createdAt }, it.blob);
      }
      await deleteLocal(userId, it.id);
      moved++;
    } catch {
      waiting.push(it.id);
    }
  }
  return { moved, waiting };
}

export const browserItems = (userId: string) => (safeboxSupported() ? listLocal(userId).catch(() => []) : Promise.resolve([]));
