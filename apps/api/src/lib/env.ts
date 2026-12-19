import 'dotenv/config';
import { z } from 'zod';

const schema = z.object({
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().default(4000),
  DATABASE_URL: z.string().url(),
  JWT_SECRET: z.string().min(16),
  JWT_REFRESH_SECRET: z.string().min(16),
  ACCESS_TOKEN_TTL: z.string().default('15m'),
  REFRESH_TOKEN_TTL_DAYS: z.coerce.number().default(30),
  ENCRYPTION_KEY: z.string().refine((k) => Buffer.from(k, 'base64').length === 32, 'ENCRYPTION_KEY must be 32 bytes base64'),
  // Safe Box content (notes, links, photos, voice notes). Required in production; see lib/crypto.ts.
  SAFEBOX_ENCRYPTION_KEY: z.string().optional().refine((k) => !k || Buffer.from(k, 'base64').length === 32, 'SAFEBOX_ENCRYPTION_KEY must be 32 bytes base64'),
  WEB_ORIGIN: z.string().default('http://localhost:5173'),
  GEMINI_API_KEY: z.string().optional().default(''),
  /** Vercel Cron sends it as a bearer token; the daily job refuses to run without it. */
  CRON_SECRET: z.string().optional().default(''),
  GEMINI_MODEL: z.string().optional().default(''),
  // Voice notes: the longest recording, in seconds (the apps read it from GET /journal/settings).
  VOICE_JOURNAL_MAX_SECONDS: z.coerce.number().int().min(10).max(300).default(60),
  // Where recordings are kept: postgres (default; works on Vercel) or local (STORAGE_DIR, a Docker volume).
  STORAGE_DRIVER: z.enum(['postgres', 'local']).default('postgres'),
  STORAGE_DIR: z.string().optional(),
});

export const env = schema
  .refine((e) => e.NODE_ENV !== 'production' || !!e.SAFEBOX_ENCRYPTION_KEY, { message: 'SAFEBOX_ENCRYPTION_KEY is required in production', path: ['SAFEBOX_ENCRYPTION_KEY'] })
  .parse(process.env);
