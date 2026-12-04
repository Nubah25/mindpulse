/**
 * Vercel serverless entry: the same Express app the local API server runs
 * (apps/api/src/app.ts), without the listener or the in-process nightly job.
 * vercel.json rewrites /api/v1/* here; Express sees the original URL.
 */
import './db-env'; // first: points DATABASE_URL at the Neon integration's variable
import { createApp } from '../apps/api/src/app';

export default createApp();
