/**
 * Retrying a deploy step while the database is waking up. Neon suspends an idle database and the first
 * connection can fail for a few seconds (Prisma P1001 "Can't reach database server"), which used to fail
 * the whole deploy. Only connection problems are retried; a real error (e.g. a broken migration) fails at once.
 */

/** Prisma / Postgres messages that mean "not reachable yet", not "something is wrong". */
export const UNREACHABLE = /\bP1001\b|\bP1002\b|\bP1017\b|Can't reach database server|Timed out (fetching|trying)|ECONNRESET|ECONNREFUSED|ETIMEDOUT|Connection terminated unexpectedly|the database system is starting up/i;

/** Waits before each retry: about a minute in total, enough for a suspended Neon database to start. */
export const DEFAULT_DELAYS_MS = [5_000, 10_000, 20_000, 30_000];

export interface StepResult {
  ok: boolean;
  /** Everything the step printed (used to tell a connection problem from a real error). */
  output: string;
}

/**
 * Runs `step` until it succeeds, retrying only when its output looks like an unreachable database.
 * Returns the last result; the caller decides what a failure means.
 */
export async function retryWhileUnreachable(
  step: () => StepResult | Promise<StepResult>,
  { delays = DEFAULT_DELAYS_MS, sleep = (ms: number) => new Promise<void>((r) => setTimeout(r, ms)), log = console.log } = {},
): Promise<StepResult & { attempts: number }> {
  for (let attempt = 1; ; attempt++) {
    const r = await step();
    if (r.ok) return { ...r, attempts: attempt };
    const wait = delays[attempt - 1];
    if (wait === undefined || !UNREACHABLE.test(r.output)) return { ...r, attempts: attempt };
    log(`[deploy-db] database not reachable yet (attempt ${attempt} of ${delays.length + 1}) — retrying in ${wait / 1000} s`);
    await sleep(wait);
  }
}
