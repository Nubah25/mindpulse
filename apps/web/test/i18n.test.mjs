// Every string exists in both languages, and the mobile app ships the same strings as the web.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';

const read = (p) => JSON.parse(fs.readFileSync(new URL(p, import.meta.url), 'utf8'));
const flat = (o, p = '') => Object.entries(o).flatMap(([k, v]) => (v && typeof v === 'object' && !Array.isArray(v) ? flat(v, `${p}${k}.`) : [`${p}${k}`]));
const en = read('../src/i18n/en.json');
const bn = read('../src/i18n/bn.json');

test('every English key has a Bangla translation, and the other way round', () => {
  const e = flat(en), b = flat(bn);
  assert.deepEqual(e.filter((k) => !b.includes(k)), [], 'missing in bn.json');
  assert.deepEqual(b.filter((k) => !e.includes(k)), [], 'missing in en.json');
});

test('no translation is empty, and {{placeholders}} match between languages', () => {
  const get = (o, k) => k.split('.').reduce((n, p) => n[p], o);
  for (const k of flat(en)) {
    const a = get(en, k), b = get(bn, k);
    if (typeof a !== 'string') continue;
    assert.ok(String(b).trim().length > 0, `empty bn: ${k}`);
    const ph = (s) => [...String(s).matchAll(/\{\{(\w+)\}\}/g)].map((m) => m[1]).sort();
    assert.deepEqual(ph(b), ph(a), `placeholders differ: ${k}`);
  }
});

test('the mobile app has the same strings as the web (npm run sync:i18n)', () => {
  for (const l of ['en', 'bn']) {
    assert.deepEqual(read(`../../mobile/assets/i18n/${l}.json`), read(`../src/i18n/${l}.json`), `${l}.json out of sync — run npm run sync:i18n`);
  }
});

// Weekly Progress acceptance: no "Check-In" or "Daily" check-in wording anywhere people can see it.
const OLD_WORDING = /check-?\s?ins?\b|daily (check|routine)|চেক-ইন|দৈনিক/i;
// The one intended mention: the one-time sheet that announces the change.
const ALLOWED_KEYS = new Set(['weeklyProgress.intro_sheet.title']);

test('no check-in or daily check-in wording in any string, in either language', () => {
  const get = (o, k) => k.split('.').reduce((n, p) => n[p], o);
  for (const [lang, table] of [['en', en], ['bn', bn]]) {
    const hits = flat(table).filter((k) => !ALLOWED_KEYS.has(k) && OLD_WORDING.test(String(get(table, k))));
    assert.deepEqual(hits, [], `${lang}.json still says check-in`);
  }
});

test('no check-in wording in text shown by the apps, admin, notifications or the PDF', () => {
  const root = new URL('../../../', import.meta.url);
  const walk = (dir, ext) => fs.readdirSync(new URL(dir, root), { withFileTypes: true }).flatMap((d) =>
    d.isDirectory() ? walk(`${dir}${d.name}/`, ext) : ext.test(d.name) ? [`${dir}${d.name}`] : []);
  const files = [
    ...walk('apps/web/src/', /\.tsx$/),
    ...walk('apps/mobile/lib/', /\.dart$/),
    ...walk('apps/api/src/jobs/', /\.ts$/),
    'apps/api/src/routes/reports.ts', 'apps/api/src/routes/assessments.ts', 'apps/api/src/routes/weeklyProgress.ts', 'apps/api/src/lib/push.ts',
  ];
  const hits = [];
  for (const f of files) {
    const lines = fs.readFileSync(new URL(f, root), 'utf8').split('\n');
    lines.forEach((line, i) => {
      if (/^\s*(\/\/|\*|\/\*)/.test(line)) return; // comments
      // Quoted text and JSX text only; route paths like '/checkin' and identifiers are fine.
      const texts = [...line.matchAll(/'([^']*)'|"([^"]*)"|`([^`]*)`|>([^<>{}]+)</g)].map((m) => m.slice(1).find((x) => x != null));
      if (texts.some((t) => OLD_WORDING.test(t) && !/^\/?[a-z_/]+$/.test(t))) hits.push(`${f}:${i + 1}`);
    });
  }
  assert.deepEqual(hits, []);
});
