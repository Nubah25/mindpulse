/**
 * Safe Box (spec §7.5). One account has one Safe Box on every device:
 *
 * - `/safebox/items`: the items themselves. Note text, links, captions and files are encrypted at rest with
 *   SAFEBOX_ENCRYPTION_KEY; titles stay readable so Companion and Emergency Support can name them. The id comes from the
 *   device that made the item, so a retry never makes a copy, and a deletion is kept (deleted_at) so it reaches the
 *   other devices.
 * - `/safebox/meta`: the title-and-kind list older app versions use. Every item above keeps a matching row there, so
 *   Companion, Emergency Support and older apps go on working unchanged.
 */
import crypto from 'crypto';
import express, { Router } from 'express';
import { z } from 'zod';
import type { SafeboxItem } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { decryptBytes, decryptSafebox, encryptBytes, encryptSafebox, safeboxKey } from '../lib/crypto';
import { deleteStored, retryStorageDeletions, storage } from '../lib/storage';

export const safeboxRouter = Router();
safeboxRouter.use('/safebox', requireAuth, requireRole('patient'));

// ───────────── Titles only (older app versions) ─────────────

const select = { id: true, localItemId: true, kind: true, title: true, createdAt: true } as const;

safeboxRouter.get(
  '/safebox/meta',
  asyncHandler(async (req, res) => {
    res.json(await prisma.safeboxItemMeta.findMany({ where: { userId: req.user!.id }, orderBy: { createdAt: 'desc' }, select }));
  }),
);

safeboxRouter.post(
  '/safebox/meta',
  asyncHandler(async (req, res) => {
    const body = z
      .object({
        localItemId: z.string().trim().min(1).max(80),
        kind: z.enum(['photo', 'voice', 'playlist', 'note']),
        title: z.string().trim().min(1).max(120),
      })
      .parse(req.body);
    const userId = req.user!.id;
    const row = await prisma.safeboxItemMeta.upsert({
      where: { userId_localItemId: { userId, localItemId: body.localItemId } },
      create: { userId, ...body },
      update: { kind: body.kind, title: body.title },
      select,
    });
    // An older app renaming an item that is also stored in full keeps the two in step.
    await prisma.safeboxItem.updateMany({ where: { id: body.localItemId, userId, deletedAt: null }, data: { title: body.title } });
    res.status(201).json(row);
  }),
);

safeboxRouter.delete(
  '/safebox/meta/:id',
  asyncHandler(async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    const row = await prisma.safeboxItemMeta.findUnique({ where: { id } });
    if (!row || row.userId !== req.user!.id) throw new HttpError(404, 'Not found', 'not_found');
    await prisma.safeboxItemMeta.delete({ where: { id } });
    // An older app deleting an item deletes it everywhere.
    const full = await prisma.safeboxItem.findFirst({ where: { id: row.localItemId, userId: row.userId, deletedAt: null } });
    if (full) await softDelete(full);
    res.status(204).end();
  }),
);

// ───────────── Items with their content ─────────────

export const SAFEBOX_LIMITS = {
  title: 120,
  text: 2000,
  caption: 140,
  durationSec: 300,
  /** Vercel accepts request bodies up to about 4.5 MB; the apps make photos smaller before sending. */
  fileBytes: 4 * 1024 * 1024,
} as const;

const PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/heic'];
const AUDIO_TYPES = ['audio/mp4', 'audio/m4a', 'audio/x-m4a', 'audio/aac', 'audio/mpeg', 'audio/mp3', 'audio/wav', 'audio/x-wav', 'audio/wave', 'audio/webm', 'audio/ogg', 'audio/opus', 'audio/3gpp', 'audio/3gp', 'audio/amr', 'audio/flac', 'audio/x-flac'];

const itemId = z.string().regex(/^[A-Za-z0-9-]{8,64}$/, 'Not a Safe Box item id');
const notFound = () => new HttpError(404, 'Not found', 'not_found');

export const isSafeboxLink = (s: string | null | undefined) => {
  try {
    const u = new URL(s ?? '');
    return (u.protocol === 'https:' || u.protocol === 'http:') && u.hostname.includes('.');
  } catch {
    return false;
  }
};

const itemInput = z.object({
  kind: z.enum(['photo', 'voice', 'playlist', 'note']),
  title: z.string().trim().min(1).max(SAFEBOX_LIMITS.title),
  text: z.string().trim().max(SAFEBOX_LIMITS.text).nullish(),
  caption: z.string().trim().max(SAFEBOX_LIMITS.caption).nullish(),
  durationSec: z.number().int().min(0).max(SAFEBOX_LIMITS.durationSec).nullish(),
  /** When the item was first made (on the device), so the order is the same everywhere. */
  createdAt: z.coerce.date().optional(),
}).superRefine((v, ctx) => {
  if (v.kind === 'note' && !v.text) ctx.addIssue({ code: 'custom', path: ['text'], message: 'A note needs its text' });
  if (v.kind === 'playlist' && !isSafeboxLink(v.text)) ctx.addIssue({ code: 'custom', path: ['text'], message: 'A playlist needs a web link' });
});

type Body = { text?: string | null; caption?: string | null; durationSec?: number | null };

function readBody(row: SafeboxItem): Body {
  if (!row.body) return {};
  try {
    return JSON.parse(decryptSafebox(row.body)) as Body;
  } catch {
    return {}; // one damaged row never breaks the list
  }
}

export function safeboxItemDto(row: SafeboxItem) {
  const gone = !!row.deletedAt;
  const body = gone ? {} : readBody(row);
  return {
    id: row.id,
    kind: row.kind,
    title: gone ? '' : row.title,
    text: body.text ?? null,
    caption: body.caption ?? null,
    durationSec: body.durationSec ?? null,
    hasFile: !gone && !!row.fileKey,
    fileMime: gone ? null : row.fileMime,
    fileSize: gone ? null : row.fileSize,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
    deleted: gone,
  };
}

async function own(userId: string, id: string) {
  const row = await prisma.safeboxItem.findUnique({ where: { id } });
  // 404, never 403: another person's item doesn't exist as far as this account can tell.
  return row && row.userId === userId ? row : null;
}

async function softDelete(row: SafeboxItem) {
  await prisma.$transaction([
    prisma.safeboxItem.update({ where: { id: row.id }, data: { deletedAt: new Date(), title: '', body: null, fileKey: null, fileMime: null, fileSize: null } }),
    prisma.safeboxItemMeta.deleteMany({ where: { userId: row.userId, localItemId: row.id } }),
  ]);
  await deleteStored(row.fileKey);
  void retryStorageDeletions().catch(() => undefined);
}

/** Everything, newest first. With `updatedSince`: only what changed after it, deletions included. */
safeboxRouter.get(
  '/safebox/items',
  asyncHandler(async (req, res) => {
    const { updatedSince } = z.object({ updatedSince: z.coerce.date().optional() }).parse(req.query);
    const rows = await prisma.safeboxItem.findMany({
      where: { userId: req.user!.id, ...(updatedSince ? { updatedAt: { gt: updatedSince } } : { deletedAt: null }) },
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
    });
    res.set('Cache-Control', 'private, no-store');
    res.json({ items: rows.map(safeboxItemDto), serverTime: new Date().toISOString() });
  }),
);

/** Create or update. Safe to repeat. */
safeboxRouter.put(
  '/safebox/items/:id',
  asyncHandler(async (req, res) => {
    const id = itemId.parse(req.params.id);
    const v = itemInput.parse(req.body);
    const userId = req.user!.id;
    const existing = await prisma.safeboxItem.findUnique({ where: { id } });
    if (existing && existing.userId !== userId) throw notFound();
    // Deleted on another device: the deletion stands, and this device is told so it can drop its copy.
    if (existing?.deletedAt) return void res.status(200).json(safeboxItemDto(existing));
    if (existing && existing.kind !== v.kind) throw new HttpError(409, "An item can't change what kind it is", 'kind_mismatch');
    const body = encryptSafebox(JSON.stringify({ text: v.text || null, caption: v.caption || null, durationSec: v.durationSec ?? null }));
    const createdAt = v.createdAt && v.createdAt.getTime() <= Date.now() + 5 * 60_000 ? v.createdAt : new Date();
    const [row] = await prisma.$transaction([
      prisma.safeboxItem.upsert({
        where: { id },
        create: { id, userId, kind: v.kind, title: v.title, body, createdAt },
        update: { title: v.title, body },
      }),
      prisma.safeboxItemMeta.upsert({
        where: { userId_localItemId: { userId, localItemId: id } },
        create: { userId, localItemId: id, kind: v.kind, title: v.title, createdAt: existing?.createdAt ?? createdAt },
        update: { kind: v.kind, title: v.title },
      }),
    ]);
    res.status(existing ? 200 : 201).json(safeboxItemDto(row));
  }),
);

/** The photo or voice note, as the raw request body (Content-Type: its type). Replaces an earlier one. */
safeboxRouter.post(
  '/safebox/items/:id/file',
  express.raw({ type: () => true, limit: SAFEBOX_LIMITS.fileBytes }),
  asyncHandler(async (req, res) => {
    const id = itemId.parse(req.params.id);
    const userId = req.user!.id;
    const row = await own(userId, id);
    if (!row) throw notFound();
    if (row.deletedAt) return void res.status(200).json(safeboxItemDto(row));
    const mime = (req.header('content-type') ?? '').split(';')[0].trim().toLowerCase();
    const allowed = row.kind === 'photo' ? PHOTO_TYPES : row.kind === 'voice' ? AUDIO_TYPES : [];
    if (!allowed.length) throw new HttpError(400, 'Only photos and voice notes have a file', 'no_file_for_kind');
    if (!allowed.includes(mime)) {
      throw new HttpError(415, row.kind === 'photo' ? 'Choose a photo (JPG, PNG, WebP or GIF).' : 'Choose an audio file (M4A, MP3, WAV, WebM or OGG).', 'unsupported_type');
    }
    const bytes = req.body as Buffer;
    if (!Buffer.isBuffer(bytes) || !bytes.length) throw new HttpError(400, 'The file is empty', 'empty_file');
    const key = `safebox/${userId}/${crypto.randomUUID()}`;
    await storage().put(key, encryptBytes(bytes, safeboxKey()), { mimeType: 'application/octet-stream', userId });
    const updated = await prisma.safeboxItem.update({ where: { id }, data: { fileKey: key, fileMime: mime, fileSize: bytes.length } });
    await deleteStored(row.fileKey);
    res.status(201).json(safeboxItemDto(updated));
  }),
);

/** The file, only to its owner. */
safeboxRouter.get(
  '/safebox/items/:id/file',
  asyncHandler(async (req, res) => {
    const id = itemId.parse(req.params.id);
    const row = await own(req.user!.id, id);
    if (!row || row.deletedAt || !row.fileKey) throw notFound();
    const stored = await storage().get(row.fileKey);
    if (!stored) throw notFound();
    const bytes = decryptBytes(stored, safeboxKey());
    res.set({ 'Content-Type': row.fileMime ?? 'application/octet-stream', 'Content-Length': String(bytes.length), 'Cache-Control': 'private, no-store' });
    res.end(bytes);
  }),
);

/** Safe to repeat: an item that is already gone, or never reached the server, is fine. */
safeboxRouter.delete(
  '/safebox/items/:id',
  asyncHandler(async (req, res) => {
    const id = itemId.parse(req.params.id);
    const userId = req.user!.id;
    const row = await own(userId, id);
    if (row && !row.deletedAt) await softDelete(row);
    // Older apps may know the item only by its title.
    await prisma.safeboxItemMeta.deleteMany({ where: { userId, localItemId: id } });
    res.status(204).end();
  }),
);
