/**
 * Scheduled jobs (spec §10). node-cron for the minimum version; each job is a
 * plain async function so it can be called from tests or moved to BullMQ later.
 */
import cron from 'node-cron';
import { retryStorageDeletions } from '../lib/storage';
import { prisma } from '../lib/prisma';
import { addDays, dateOnly, localParts, ymd } from '../lib/time';
import { computeDailyRisk } from '../risk/engine';
import { ensureBundledModelReport, evaluateModel } from '../lib/modelReports';
import { runScanPhotoCleanup } from '../routes/prescriptionScans';
import { runDailyMedicine, runDueNudges, runMedicineReminders, runWeeklyProgressReminders } from './reminders';
import { pruneMusicCache } from '../music/cache';
import { pruneMusicTracks } from '../music/catalog';
import { purgeDeletedPlaylists } from '../routes/music';

/** Nightly risk index at 02:30 in each user's own time zone, for the day that just ended. */
export async function runNightlyRisk(now = new Date()) {
  const patients = await prisma.patientProfile.findMany({
    where: { onboardedAt: { not: null }, user: { status: 'active' } },
    select: { userId: true, timezone: true },
  });
  let computed = 0;
  for (const p of patients) {
    const local = localParts(p.timezone || 'Asia/Dhaka', now);
    if (local.hour !== 2) continue;
    const yesterday = ymd(addDays(dateOnly(local.date), -1));
    try {
      if (await computeDailyRisk(p.userId, yesterday)) computed++;
    } catch (e) {
      console.error(`nightly risk failed for ${p.userId}`, e);
    }
  }
  return computed;
}

export function startJobs() {
  // Every hour at :30 → covers 02:30 local for every time zone with whole-hour offsets.
  cron.schedule('30 * * * *', () => {
    runNightlyRisk()
      .then((n) => n && console.log(`[jobs] nightly risk computed for ${n} user(s)`))
      .catch((e) => console.error('[jobs] nightly risk', e));
  });
  // Every 15 minutes (spec §10): medicine doses, Weekly Progress reminders, the 10:00 monthly notice.
  cron.schedule('*/15 * * * *', () => {
    const now = new Date();
    Promise.all([runMedicineReminders(now), runWeeklyProgressReminders(now), runDueNudges(now)])
      .then(([m, w, d]) => m + w + d && console.log(`[jobs] reminders: ${m} medicine, ${w} weekly progress, ${d} monthly`))
      .catch((e) => console.error('[jobs] reminders', e));
  });
  // Daily 03:00: medicine reminders made 14 days ahead, finished courses completed, old unchecked scan photos (Vercel runs the same through
  // GET /internal/cron/daily).
  cron.schedule('0 3 * * *', () => {
    runDailyMedicine()
      .then((n) => n && console.log(`[jobs] medicine schedules extended for ${n} patient(s)`))
      .catch((e) => console.error('[jobs] daily medicine', e));
    // Photos of scans never checked within 30 days (a notice 3 days before). Counts only: never what was read.
    runScanPhotoCleanup()
      .then((r) => (r.noticed || r.deleted) && console.log(`[jobs] scan photos: ${r.noticed} notice(s), ${r.deleted} deleted`))
      .catch((e) => console.error('[jobs] scan photos', e));
  });
  // Weekly (spec §10): re-evaluate the risk model against real weekly scores → model_reports.
  cron.schedule('0 4 * * 1', () => {
    evaluateModel()
      .then((r) => console.log(`[jobs] model re-evaluated (${r.version})`))
      .catch((e) => console.error('[jobs] model evaluation', e));
  });
  // Hourly: finish deleting any voice recording whose first delete attempt failed.
  cron.schedule('10 * * * *', () => {
    retryStorageDeletions()
      .then((n) => n && console.log(`[jobs] storage deletions retried: ${n} removed`))
      .catch((e) => console.error('[jobs] storage deletions', e));
  });
  // Nightly 03:15: playlists deleted over a day ago, then song references nobody uses any more, and expired
  // shared-cache rows.
  cron.schedule('15 3 * * *', () => {
    purgeDeletedPlaylists()
      .then((d) => Promise.all([d, pruneMusicTracks(), pruneMusicCache()]))
      .then(([d, t, c]) => console.log(`[jobs] music pruned: ${d.count} deleted playlist(s), ${t} unused song reference(s), ${c.count} cache row(s)`))
      .catch((e) => console.error('[jobs] music prune', e));
  });
  ensureBundledModelReport().catch((e) => console.error('[jobs] model report', e));
  console.log('[jobs] scheduled: reminders (every 15 min), nightly risk index (02:30 local), weekly model evaluation (Mon 04:00), storage deletion retries (hourly), music prune (03:15)');
}
