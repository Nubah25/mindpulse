/**
 * Safe Box storage for the web (spec §7.5): the item itself lives only on this
 * device, in IndexedDB, encrypted with AES-GCM. The key is a non-extractable
 * CryptoKey that never leaves the browser. The server only receives a title and
 * kind (via /safebox/meta) so Companion and Emergency Support can point to it.
 */
export type SafeboxKind = 'photo' | 'voice' | 'playlist' | 'note';

export interface SafeboxItem {
  id: string;
  kind: SafeboxKind;
  title: string;
  caption?: string;
  /** photo / voice: the file; playlist: URL as text; note: the note as text */
  blob?: Blob;
  text?: string;
  durationSec?: number;
  createdAt: string;
}

interface StoredItem {
  id: string;
  kind: SafeboxKind;
  createdAt: string;
  iv: Uint8Array<ArrayBuffer>;
  cipher: ArrayBuffer;
}

const STORE = 'items';
const KEYS = 'keys';

/** "open.spotify.com/…" is a link too, as on the phone. */
export function safeboxLink(s: string) {
  const v = s.trim();
  return !v || v.includes('://') ? v : `https://${v}`;
}

export function isSafeboxLink(s: string) {
  try {
    const u = new URL(s);
    return (u.protocol === 'http:' || u.protocol === 'https:') && u.hostname.includes('.');
  } catch {
    return false;
  }
}

export const safeboxSupported = () => typeof indexedDB !== 'undefined' && !!globalThis.crypto?.subtle;

function open(userId: string): Promise<IDBDatabase> {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(`mindpulse-safebox-${userId}`, 1);
    req.onupgradeneeded = () => {
      req.result.createObjectStore(STORE, { keyPath: 'id' });
      req.result.createObjectStore(KEYS);
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
}

function tx<T>(db: IDBDatabase, store: string, mode: IDBTransactionMode, fn: (s: IDBObjectStore) => IDBRequest<T>): Promise<T> {
  return new Promise((resolve, reject) => {
    const r = fn(db.transaction(store, mode).objectStore(store));
    r.onsuccess = () => resolve(r.result);
    r.onerror = () => reject(r.error);
  });
}

async function key(db: IDBDatabase): Promise<CryptoKey> {
  const existing = await tx<CryptoKey | undefined>(db, KEYS, 'readonly', (s) => s.get('main'));
  if (existing) return existing;
  const k = await crypto.subtle.generateKey({ name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt']);
  await tx(db, KEYS, 'readwrite', (s) => s.put(k, 'main'));
  return k;
}

/** Everything except the id/kind/date is encrypted, title included. */
async function seal(k: CryptoKey, item: SafeboxItem): Promise<StoredItem> {
  const meta = new TextEncoder().encode(
    JSON.stringify({ title: item.title, caption: item.caption, text: item.text, durationSec: item.durationSec, mime: item.blob?.type }),
  );
  const bytes = item.blob ? new Uint8Array(await item.blob.arrayBuffer()) : new Uint8Array();
  const packed = new Uint8Array(4 + meta.length + bytes.length);
  new DataView(packed.buffer).setUint32(0, meta.length);
  packed.set(meta, 4);
  packed.set(bytes, 4 + meta.length);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const cipher = await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, k, packed);
  return { id: item.id, kind: item.kind, createdAt: item.createdAt, iv, cipher };
}

async function unseal(k: CryptoKey, s: StoredItem): Promise<SafeboxItem> {
  const plain = new Uint8Array(await crypto.subtle.decrypt({ name: 'AES-GCM', iv: s.iv }, k, s.cipher));
  const len = new DataView(plain.buffer).getUint32(0);
  const meta = JSON.parse(new TextDecoder().decode(plain.slice(4, 4 + len)));
  const bytes = plain.slice(4 + len);
  return {
    id: s.id,
    kind: s.kind,
    createdAt: s.createdAt,
    title: meta.title,
    caption: meta.caption,
    text: meta.text,
    durationSec: meta.durationSec,
    blob: meta.mime ? new Blob([bytes], { type: meta.mime }) : undefined,
  };
}

export async function listItems(userId: string): Promise<SafeboxItem[]> {
  const db = await open(userId);
  const k = await key(db);
  const rows = await tx<StoredItem[]>(db, STORE, 'readonly', (s) => s.getAll());
  const items = await Promise.all(rows.map((r) => unseal(k, r).catch(() => null)));
  return items.filter((x): x is SafeboxItem => !!x).sort((a, b) => b.createdAt.localeCompare(a.createdAt));
}

export async function putItem(userId: string, item: SafeboxItem) {
  const db = await open(userId);
  const k = await key(db);
  const sealed = await seal(k, item);
  await tx(db, STORE, 'readwrite', (s) => s.put(sealed));
}

export async function deleteItem(userId: string, id: string) {
  const db = await open(userId);
  await tx(db, STORE, 'readwrite', (s) => s.delete(id));
}
