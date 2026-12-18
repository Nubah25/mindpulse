// Builds MoodCanvas's coloring designs: original line art drawn by the MindPulse team from simple shapes
// (tool/designs/*.mjs), released under CC0 1.0. Each design is an SVG where every fillable area is its own closed
// <path> with an id (inside <g id="regions">), with the line-art details in <g id="lines"> on top.
//   node tool/make_designs.mjs [--sheet out.html]
// Writes assets/mood_canvas/designs/<id>.svg and assets/mood_canvas/index.json (bundled in the game, so every design
// colors offline), and apps/api/prisma/mood-canvas-designs.json (the server's starting designs).
import { mkdirSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { nature, mandalas } from './designs/nature.mjs';
import { landscapes, animals, space, butterflies } from './designs/scenes.mjs';
import { cozy, ocean, happy, inspirational } from './designs/cozy.mjs';
import { moreFlowers, moreAnimals, moreSpace, moreButterflies, moreCozy, moreOcean, moreHappy, moreWords } from './designs/more.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const out = join(root, 'assets', 'mood_canvas');
const dir = join(out, 'designs');
mkdirSync(dir, { recursive: true });
for (const f of readdirSync(dir)) rmSync(join(dir, f));

export const CATEGORIES = ['flowers', 'landscapes', 'animals', 'space', 'butterflies', 'cozy', 'ocean', 'happy', 'mandala', 'inspirational'];
const designs = [
  ...nature(), ...moreFlowers(), ...landscapes(), ...animals(), ...moreAnimals(), ...space(), ...moreSpace(), ...butterflies(), ...moreButterflies(),
  ...cozy(), ...moreCozy(), ...ocean(), ...moreOcean(), ...happy(), ...moreHappy(), ...mandalas(), ...inspirational(), ...moreWords(),
];

const ids = new Set();
const index = [];
const server = [];
for (const d of designs) {
  if (ids.has(d.id)) throw new Error(`duplicate id ${d.id}`);
  ids.add(d.id);
  if (!CATEGORIES.includes(d.category)) throw new Error(`${d.id}: unknown category ${d.category}`);
  // Each design sits in the category its id names (flowers-…, animal-…), except the nature scenes (Landscapes).
  const svg = d.svg();
  writeFileSync(join(dir, `${d.id}.svg`), svg);
  const entry = { id: d.id, title: d.title, category: d.category, difficulty: d.difficulty, regions: d.regions.length, source: 'MindPulse team', licence: 'CC0-1.0' };
  index.push(entry);
  server.push({ ...entry, svg });
}
writeFileSync(join(out, 'index.json'), JSON.stringify({ version: 1, designs: index }, null, 1) + '\n');
writeFileSync(join(root, '..', '..', 'apps', 'api', 'prisma', 'mood-canvas-designs.json'), JSON.stringify(server) + '\n');

const counts = Object.fromEntries(CATEGORIES.map((c) => [c, designs.filter((d) => d.category === c).length]));
console.log(`${designs.length} designs`, counts);
for (const [c, n] of Object.entries(counts)) if (n < 10) throw new Error(`${c} has only ${n} designs (at least 10)`);

const sheet = process.argv.indexOf('--sheet');
if (sheet > 0) {
  const tiles = designs
    .map((d) => `<figure><div>${d.svg().replace(/fill="#FFFFFF"/, `fill="#FFFFFF"`)}</div><figcaption>${d.id} · ${d.difficulty} · ${d.regions.length}</figcaption></figure>`)
    .join('\n');
  writeFileSync(process.argv[sheet + 1], `<!doctype html><style>body{display:flex;flex-wrap:wrap;gap:8px;font:11px sans-serif;margin:8px}figure{margin:0;width:190px}svg{width:190px;height:190px;border:1px solid #ccc}</style>${tiles}`);
}
