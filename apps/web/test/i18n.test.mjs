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
