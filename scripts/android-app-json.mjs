#!/usr/bin/env node
// Writes app.json for the download page (…/download/app.json). The Android app reads it to offer updates:
// it compares `build` with its own, downloads `apk`, and checks the file against `sha256` before installing.
//   node scripts/android-app-json.mjs <MindPulse.apk> <build> <commit> ["What's new"] > app.json
import { createHash } from 'node:crypto';
import { readFileSync, statSync } from 'node:fs';

const [apk, build, commit, notes] = process.argv.slice(2);
if (!apk || !build || !commit) {
  console.error('usage: node scripts/android-app-json.mjs <apk> <build> <commit> ["notes"]');
  process.exit(1);
}
const bytes = readFileSync(apk);
const pkg = JSON.parse(readFileSync(new URL('../package.json', import.meta.url), 'utf8'));
const out = {
  version: pkg.version ?? '1.0.0',
  build: Number(build),
  commit,
  apk: 'MindPulse.apk',
  sizeBytes: statSync(apk).size,
  sha256: createHash('sha256').update(bytes).digest('hex'),
  builtAt: new Date().toISOString(),
  ...(notes ? { notes } : {}),
};
if (!Number.isInteger(out.build) || out.build < 1) {
  console.error('build must be a positive whole number');
  process.exit(1);
}
process.stdout.write(JSON.stringify(out) + '\n');
