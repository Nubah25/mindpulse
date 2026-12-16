/**
 * Private file storage for voice-note recordings.
 *
 * STORAGE_DRIVER picks where files live:
 * - `postgres` (default): encrypted rows in `stored_files`. Works on Vercel, which has no disk to keep files on.
 * - `local`: encrypted files under STORAGE_DIR. docker-compose mounts a named volume there, so recordings survive
 *   `docker compose down && up --build`. The folder is never served publicly.
 *
 * Either way the bytes are encrypted at rest with ENCRYPTION_KEY, and `get` returns exactly what `put` was given.
 * Keys are random (`journal/{userId}/{uuid}.{ext}`) and never contain a filename, title or email.
 * A deletion that fails is queued in `storage_deletions` and retried until it succeeds.
 */
import fs from 'fs/promises';
import path from 'path';
import { decryptBytes, encryptBytes } from './crypto';
import { prisma } from './prisma';

export interface StorageService {
  put(key: string, bytes: Buffer, meta: { mimeType: string; userId: string | null }): Promise<void>;
  /** The file's bytes, or null when there is no such file. */
  get(key: string): Promise<Buffer | null>;
  /** Removes the file. Removing a file that isn't there is fine. */
  delete(key: string): Promise<void>;
}

class PostgresStorage implements StorageService {
  async put(key: string, bytes: Buffer, meta: { mimeType: string; userId: string | null }) {
    await prisma.storedFile.create({ data: { key, userId: meta.userId, mimeType: meta.mimeType, sizeBytes: bytes.length, data: new Uint8Array(encryptBytes(bytes)) } });
  }

  async get(key: string) {
    const row = await prisma.storedFile.findUnique({ where: { key }, select: { data: true } });
    return row ? decryptBytes(Buffer.from(row.data)) : null;
  }

  async delete(key: string) {
    await prisma.storedFile.deleteMany({ where: { key } });
  }
}

class LocalDiskStorage implements StorageService {
  constructor(private readonly root: string) {}

  private file(key: string) {
    const full = path.resolve(this.root, key);
    if (!full.startsWith(path.resolve(this.root) + path.sep)) throw new Error('Invalid storage key');
    return full;
  }

  async put(key: string, bytes: Buffer) {
    const f = this.file(key);
    await fs.mkdir(path.dirname(f), { recursive: true });
    // Write then rename, so a crash never leaves half a file under the real key.
    const tmp = `${f}.${process.pid}.tmp`;
    await fs.writeFile(tmp, encryptBytes(bytes), { mode: 0o600 });
    await fs.rename(tmp, f);
  }

  async get(key: string) {
    try {
      return decryptBytes(await fs.readFile(this.file(key)));
    } catch (e) {
      if ((e as NodeJS.ErrnoException).code === 'ENOENT') return null;
      throw e;
    }
  }

  async delete(key: string) {
    await fs.rm(this.file(key), { force: true });
  }
}

let instance: StorageService | null = null;

export function storage(): StorageService {
  if (!instance) {
    instance = process.env.STORAGE_DRIVER === 'local' ? new LocalDiskStorage(process.env.STORAGE_DIR || path.resolve('storage-data')) : new PostgresStorage();
  }
  return instance;
}

/** For tests: a fresh local-disk store in a given folder. */
export const localDiskStorage = (root: string): StorageService => new LocalDiskStorage(root);

/** Deletes a file now, or queues it for another try. Never throws. */
export async function deleteStored(key: string | null | undefined) {
  if (!key) return;
  try {
    await storage().delete(key);
  } catch {
    await prisma.storageDeletion.upsert({ where: { key }, create: { key, attempts: 1, lastTriedAt: new Date() }, update: { attempts: { increment: 1 }, lastTriedAt: new Date() } }).catch(() => undefined);
  }
}

/** Tries every queued deletion again (the hourly job, and after each journal delete). */
export async function retryStorageDeletions(limit = 100) {
  const queued = await prisma.storageDeletion.findMany({ orderBy: { createdAt: 'asc' }, take: limit });
  for (const { key } of queued) {
    try {
      await storage().delete(key);
      await prisma.storageDeletion.delete({ where: { key } });
    } catch {
      await prisma.storageDeletion.update({ where: { key }, data: { attempts: { increment: 1 }, lastTriedAt: new Date() } }).catch(() => undefined);
    }
  }
  return queued.length;
}
