import { execSync } from 'child_process';
import path from 'path';

/** Apply migrations to the test database once per run (skipped for unit-only runs). */
export default function setup() {
  if (process.argv.some((a) => a.includes('test/unit'))) return;
  const url = (process.env.DATABASE_URL ?? '').replace(/\/mindpulse(\?|$)/, '/mindpulse_test$1');
  const dbUrl = process.env.TEST_DATABASE_URL ?? url;
  if (!dbUrl.includes('_test')) throw new Error(`Refusing to run integration tests against ${dbUrl}`);
  execSync('npx prisma migrate deploy', {
    cwd: path.resolve(__dirname, '..'),
    env: { ...process.env, DATABASE_URL: dbUrl },
    stdio: 'pipe',
  });
}
