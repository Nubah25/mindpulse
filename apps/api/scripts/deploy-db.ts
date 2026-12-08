/**
 * Runs during the Vercel production build (where the Neon integration's
 * sensitive variables are available). Safe to run on every deploy:
 *   1. applies pending Prisma migrations
 *   2. loads the demo seed ONLY if the database has no users yet (never wipes real data)
 *   3. sets the staff passwords from STAFF_ADMIN_PASSWORD / STAFF_REVIEWER_PASSWORD, if given
 * Skipped outside Vercel production so preview builds never touch the live database.
 */
import { execSync } from 'node:child_process';
import bcrypt from 'bcryptjs';
import { PrismaClient } from '@prisma/client';

const env = process.env;
if (env.VERCEL_ENV !== 'production' && env.FORCE_DEPLOY_DB !== '1') {
  console.log(`[deploy-db] skipped (VERCEL_ENV=${env.VERCEL_ENV ?? 'unset'})`);
  process.exit(0);
}

// Migrations want a direct (non-pooled) connection.
const direct = env.DATABASE_URL_UNPOOLED || env.DATABASE_URL_POSTGRES_URL_NON_POOLING || env.POSTGRES_URL_NON_POOLING || env.DATABASE_URL;
if (!direct || !/^postgres(ql)?:\/\//.test(direct)) {
  console.error('[deploy-db] no usable database URL found');
  process.exit(1);
}
const childEnv = { ...env, DATABASE_URL: direct, NODE_ENV: 'development' };
const run = (cmd: string) => execSync(cmd, { stdio: 'inherit', env: childEnv, cwd: __dirname + '/..' });

async function main() {
  run('npx prisma migrate deploy');

  const prisma = new PrismaClient({ datasources: { db: { url: direct } } });
  try {
    const users = await prisma.user.count();
    if (users === 0) {
      console.log('[deploy-db] empty database → loading demo seed');
      run('npx tsx prisma/seed.ts');
    } else {
      console.log(`[deploy-db] ${users} users present → seed skipped`);
      // Phase 6: the analytics demo needs a cohort of 10+; add it once (never wipes anything).
      run('npx tsx prisma/seed.ts --cohort-only');
    }

    for (const [email, pw] of [
      ['admin@mindpulse.dev', env.STAFF_ADMIN_PASSWORD],
      ['reviewer@mindpulse.dev', env.STAFF_REVIEWER_PASSWORD],
    ] as const) {
      if (!pw) continue;
      const u = await prisma.user.findUnique({ where: { email } });
      if (u && !(await bcrypt.compare(pw, u.passwordHash))) {
        await prisma.user.update({ where: { email }, data: { passwordHash: await bcrypt.hash(pw, 10) } });
        await prisma.refreshToken.deleteMany({ where: { userId: u.id } });
        console.log(`[deploy-db] staff password updated for ${email}`);
      }
    }
  } finally {
    await prisma.$disconnect();
  }
}

main().catch((e) => {
  console.error('[deploy-db] failed:', e instanceof Error ? e.message : e);
  process.exit(1);
});
