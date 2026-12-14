import { describe, expect, it } from 'vitest';
import { DEFAULT_DELAYS_MS, UNREACHABLE, retryWhileUnreachable, type StepResult } from '../../scripts/retry';

// The exact failure from the 13 Dec deploy, when Neon was still waking up.
const NEON_ASLEEP = "Error: P1001: Can't reach database server at `ep-example.neon.tech:5432`\nPlease make sure your database server is running at `ep-example.neon.tech:5432`.";
const BAD_MIGRATION = 'Error: P3018\nA migration failed to apply. New migrations cannot be applied before the error is recovered from.\nDatabase error code: 42601 syntax error at or near "TABL"';

/** A step that gives the scripted results in order. */
function scripted(results: StepResult[]) {
  let calls = 0;
  return { step: () => results[Math.min(calls++, results.length - 1)], calls: () => calls };
}
const noWait = { sleep: async () => {}, log: () => {} };

describe('deploy: retry while the database wakes up', () => {
  it('recognises "can\'t reach the database", not real errors', () => {
    expect(UNREACHABLE.test(NEON_ASLEEP)).toBe(true);
    expect(UNREACHABLE.test('Error: P1002: The database server was reached but timed out.')).toBe(true);
    expect(UNREACHABLE.test('FATAL: the database system is starting up')).toBe(true);
    expect(UNREACHABLE.test(BAD_MIGRATION)).toBe(false);
    expect(UNREACHABLE.test('Error: P1000: Authentication failed against database server')).toBe(false); // wrong password: no point retrying
  });

  it('succeeds once the database is awake, waiting longer each time', async () => {
    const s = scripted([{ ok: false, output: NEON_ASLEEP }, { ok: false, output: NEON_ASLEEP }, { ok: true, output: 'All migrations have been successfully applied.' }]);
    const waits: number[] = [];
    const r = await retryWhileUnreachable(s.step, { sleep: async (ms) => { waits.push(ms); }, log: () => {} });
    expect(r).toMatchObject({ ok: true, attempts: 3 });
    expect(waits).toEqual([5_000, 10_000]);
  });

  it('does not retry a real error (a broken migration fails at once)', async () => {
    const s = scripted([{ ok: false, output: BAD_MIGRATION }]);
    const r = await retryWhileUnreachable(s.step, noWait);
    expect(r).toMatchObject({ ok: false, attempts: 1 });
    expect(s.calls()).toBe(1);
  });

  it('gives up after about a minute if the database never answers', async () => {
    const s = scripted([{ ok: false, output: NEON_ASLEEP }]);
    const r = await retryWhileUnreachable(s.step, noWait);
    expect(r).toMatchObject({ ok: false, attempts: DEFAULT_DELAYS_MS.length + 1 });
    expect(DEFAULT_DELAYS_MS.reduce((a, b) => a + b, 0)).toBe(65_000);
  });

  it('the first try that works ends it (a healthy deploy never waits)', async () => {
    const s = scripted([{ ok: true, output: 'No pending migrations to apply.' }]);
    const r = await retryWhileUnreachable(s.step, { sleep: async () => { throw new Error('should not wait'); }, log: () => {} });
    expect(r).toMatchObject({ ok: true, attempts: 1 });
  });
});
