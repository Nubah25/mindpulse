// The five game logos are the same everywhere: each master in assets/games/logos has an identical copy in the app's
// games package and in the web portal (npm run sync:logos), and nothing else is in those folders.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const MASTER = 'assets/games/logos';
const COPIES = ['packages/games/assets/logos', 'apps/web/public/game-logos'];
const LOGOS = ['echoes-of-joy', 'mindword', 'candy-bloom', 'fresh-slash', 'moodcanvas'];

const list = (dir) => readdirSync(join(root, dir)).filter((f) => f.endsWith('.svg')).sort();

test('every game has a logo in the master folder', () => {
  for (const l of LOGOS) assert.ok(list(MASTER).includes(`${l}.svg`), `${l}.svg is missing from ${MASTER}`);
});

for (const dir of COPIES) {
  test(`${dir} matches ${MASTER} exactly (run npm run sync:logos)`, () => {
    assert.deepEqual(list(dir), list(MASTER));
    for (const f of list(MASTER)) {
      assert.ok(readFileSync(join(root, dir, f)).equals(readFileSync(join(root, MASTER, f))), `${dir}/${f} differs from the master`);
    }
  });
}

test('logo SVGs use unique ids, so several can sit on one page', () => {
  const seen = new Map();
  for (const f of list(MASTER)) {
    for (const [, id] of readFileSync(join(root, MASTER, f), 'utf8').matchAll(/id="([^"]+)"/g)) {
      assert.ok(!seen.has(id), `id "${id}" is in both ${seen.get(id)} and ${f}`);
      seen.set(id, f);
    }
  }
});
