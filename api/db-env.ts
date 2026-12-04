/**
 * The Vercel ↔ Neon integration stores the connection strings under its own
 * names (here with a `DATABASE_URL_` prefix) and marks them sensitive, so they
 * can't be copied into DATABASE_URL by hand. Prefer the integration's variables
 * whenever they exist. Must be imported before anything that reads env or Prisma.
 */
const pooled = process.env.DATABASE_URL_POSTGRES_PRISMA_URL || process.env.DATABASE_URL_DATABASE_URL || process.env.POSTGRES_PRISMA_URL;
if (pooled) process.env.DATABASE_URL = pooled;

export {};
