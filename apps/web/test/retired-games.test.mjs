// The nine games retired by the Games revamp must leave nothing behind: no code, route, string, test or asset
// (file name or content) mentions them, in any app. Only the migration that retires them (it must name them)
// and the docs (history) may. Their past sessions stay in the database, labelled "Retired game".
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const self = 'apps/web/test/retired-games.test.mjs';

/** Ids and names (English and Bangla) of the retired games. */
const RETIRED = [
  'breathsync', 'breath sync', 'thought_cloud_sorter', 'thought cloud', 'lantern_drift', 'lantern drift', 'tiny_steps_garden',
  'tiny steps garden', 'perspective_lens', 'perspective lens', 'grounding_54321', 'grounding 5-4-3-2-1', 'gratitude_constellation',
  'gratitude constellation', 'echo_dialogue', 'echo dialogue', 'soundscape_weaver', 'soundscape weaver',
  'ব্রেথসিংক', 'চিন্তার মেঘ', 'ভাসমান লণ্ঠন', 'ছোট পদক্ষেপের বাগান', 'দৃষ্টিভঙ্গির লেন্স', 'কৃতজ্ঞতার নক্ষত্রমণ্ডল', 'প্রতিধ্বনি সংলাপ', 'শব্দের বুনন',
];
const ALLOWED = [/^apps\/api\/prisma\/migrations\//, /^docs\//, new RegExp(`^${self}$`)];
const BINARY = /\.(png|jpe?g|gif|webp|ico|wav|mp3|ogg|ttf|otf|woff2?|apk|jar|keystore|jks|pdf|zip)$/i;

const files = execFileSync('git', ['ls-files'], { cwd: root, encoding: 'utf8' }).split('\n').filter(Boolean).filter((f) => !ALLOWED.some((r) => r.test(f)));

test('no file is named after a retired game', () => {
  const named = files.filter((f) => RETIRED.some((r) => f.toLowerCase().replace(/[-_ ]/g, '').includes(r.replace(/[-_ ]/g, ''))));
  assert.deepEqual(named, []);
});

test('no code, route, string, test or asset mentions a retired game', () => {
  const hits = [];
  for (const f of files) {
    if (BINARY.test(f)) continue;
    let text;
    try {
      text = readFileSync(join(root, f), 'utf8').toLowerCase();
    } catch {
      continue; // deleted in the working tree
    }
    for (const r of RETIRED) if (text.includes(r)) hits.push(`${f}: ${r}`);
  }
  assert.deepEqual(hits, []);
});
