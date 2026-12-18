/**
 * App-level AES-256-GCM encryption for sensitive columns (journal text,
 * transcripts, chat content, game free text). Format: "enc:v1:<iv>:<tag>:<ciphertext>" (base64).
 */
import crypto from 'crypto';

const PREFIX = 'enc:v1:';

function key(): Buffer {
  const k = Buffer.from(process.env.ENCRYPTION_KEY ?? '', 'base64');
  if (k.length !== 32) throw new Error('ENCRYPTION_KEY must be 32 bytes (base64)');
  return k;
}

export function encrypt(plain: string): string;
export function encrypt(plain: string | null | undefined): string | null;
export function encrypt(plain: string | null | undefined): string | null {
  if (plain == null) return null;
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', key(), iv);
  const ct = Buffer.concat([cipher.update(plain, 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return `${PREFIX}${iv.toString('base64')}:${tag.toString('base64')}:${ct.toString('base64')}`;
}

export function decrypt(stored: string): string;
export function decrypt(stored: string | null | undefined): string | null;
export function decrypt(stored: string | null | undefined): string | null {
  if (stored == null) return null;
  if (!stored.startsWith(PREFIX)) throw new Error('Value is not encrypted');
  const [iv, tag, ct] = stored.slice(PREFIX.length).split(':').map((p) => Buffer.from(p, 'base64'));
  const decipher = crypto.createDecipheriv('aes-256-gcm', key(), iv);
  decipher.setAuthTag(tag);
  return Buffer.concat([decipher.update(ct), decipher.final()]).toString('utf8');
}

export const sha256 = (s: string) => crypto.createHash('sha256').update(s).digest('hex');

/** Binary AES-256-GCM (stored files): iv (12) | tag (16) | ciphertext. */
export function encryptBytes(plain: Buffer, k: Buffer = key()): Buffer {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', k, iv);
  const ct = Buffer.concat([cipher.update(plain), cipher.final()]);
  return Buffer.concat([iv, cipher.getAuthTag(), ct]);
}

export function decryptBytes(stored: Buffer, k: Buffer = key()): Buffer {
  const decipher = crypto.createDecipheriv('aes-256-gcm', k, stored.subarray(0, 12));
  decipher.setAuthTag(stored.subarray(12, 28));
  return Buffer.concat([decipher.update(stored.subarray(28)), decipher.final()]);
}

/**
 * Safe Box content has its own key (SAFEBOX_ENCRYPTION_KEY, server only), so it can be rotated or kept apart from
 * everything else. In production it must be set; in development and tests it is derived from ENCRYPTION_KEY.
 */
export function safeboxKey(): Buffer {
  const raw = process.env.SAFEBOX_ENCRYPTION_KEY;
  if (raw) {
    const k = Buffer.from(raw, 'base64');
    if (k.length !== 32) throw new Error('SAFEBOX_ENCRYPTION_KEY must be 32 bytes (base64)');
    return k;
  }
  if (process.env.NODE_ENV === 'production') throw new Error('SAFEBOX_ENCRYPTION_KEY is not set');
  return Buffer.from(crypto.hkdfSync('sha256', key(), Buffer.alloc(0), 'mindpulse-safebox', 32));
}

export const encryptSafebox = (plain: string) => encryptBytes(Buffer.from(plain, 'utf8'), safeboxKey()).toString('base64');
export const decryptSafebox = (stored: string) => decryptBytes(Buffer.from(stored, 'base64'), safeboxKey()).toString('utf8');

export const sha256Bytes = (b: Buffer) => crypto.createHash('sha256').update(b).digest('hex');
