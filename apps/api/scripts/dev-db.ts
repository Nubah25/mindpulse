/**
 * Dev fallback when Docker isn't available: runs a real PostgreSQL server
 * (embedded-postgres downloads official binaries) on PG_PORT (default 5432).
 * Creates the `mindpulse` and `mindpulse_test` databases. Ctrl+C to stop.
 */
import EmbeddedPostgres from 'embedded-postgres';
import path from 'path';

const port = Number(process.env.PG_PORT ?? 5432);

async function main() {
  const pg = new EmbeddedPostgres({
    databaseDir: path.resolve(__dirname, '../../../.pgdata'),
    user: 'mindpulse',
    password: 'mindpulse',
    port,
    persistent: true,
    initdbFlags: ['--encoding=UTF8', '--locale=C'],
  });
  const fs = await import('fs');
  if (!fs.existsSync(path.resolve(__dirname, '../../../.pgdata/PG_VERSION'))) await pg.initialise();
  await pg.start();
  for (const db of ['mindpulse', 'mindpulse_test']) {
    try { await pg.createDatabase(db); } catch { /* already exists */ }
  }
  console.log(`PostgreSQL running on localhost:${port} (dbs: mindpulse, mindpulse_test)`);
  const stop = async () => { await pg.stop(); process.exit(0); };
  process.on('SIGINT', stop);
  process.on('SIGTERM', stop);
}
main().catch((e) => { console.error(e); process.exit(1); });
