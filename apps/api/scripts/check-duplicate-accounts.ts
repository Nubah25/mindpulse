/**
 * Read-only: lists accounts whose emails differ only in capitals or spaces ("Test@x.com" and "test@x.com"),
 * with how much each one holds, so a person can decide what to do. It never changes, merges or deletes
 * anything. Emails are shown masked (t***@x.com).
 *
 *   DATABASE_URL=... npx tsx scripts/check-duplicate-accounts.ts
 */
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const mask = (email: string) => {
  const [name, domain] = email.trim().split('@');
  return `${name.slice(0, 1)}***@${domain ?? ''}`;
};

async function main() {
  const groups = await prisma.$queryRaw<{ email: string; ids: string[] }[]>`
    SELECT lower(trim(email)) AS email, array_agg(id::text ORDER BY created_at) AS ids
    FROM users GROUP BY lower(trim(email)) HAVING count(*) > 1`;
  const odd = await prisma.$queryRaw<{ n: bigint }[]>`SELECT count(*) AS n FROM users WHERE email <> lower(trim(email))`;
  console.log(`Emails not stored in lower case without spaces: ${Number(odd[0]?.n ?? 0)}`);
  if (groups.length === 0) {
    console.log('No duplicate accounts: every email belongs to one account.');
    return;
  }
  console.log(`${groups.length} email(s) with more than one account:`);
  for (const g of groups) {
    console.log(`\n${mask(g.email)}`);
    for (const id of g.ids) {
      const [user, safebox, oldSafebox, library, playlists, journals, checkIns] = await Promise.all([
        prisma.user.findUnique({ where: { id }, select: { createdAt: true, role: true } }),
        prisma.safeboxItem.count({ where: { userId: id, deletedAt: null } }),
        prisma.safeboxItemMeta.count({ where: { userId: id } }),
        prisma.favoriteTrack.count({ where: { userId: id } }),
        prisma.playlist.count({ where: { userId: id } }),
        prisma.journalEntry.count({ where: { userId: id } }),
        prisma.checkin.count({ where: { userId: id } }),
      ]);
      console.log(`  account ${id.slice(0, 8)}… (${user?.role}, made ${user?.createdAt.toISOString().slice(0, 10)}): `
        + `Safe Box ${safebox} (+${oldSafebox} titles), library ${library}, playlists ${playlists}, journal ${journals}, check-ins ${checkIns}`);
    }
  }
}

main().finally(() => prisma.$disconnect());
