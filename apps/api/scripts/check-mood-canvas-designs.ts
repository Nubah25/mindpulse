/**
 * MoodCanvas design data check (run in CI through test/unit/moodCanvasData.test.ts, or on its own:
 * `npm run check:designs -w apps/api`). Fails when any built-in design has no category or an unknown one, sits in
 * a category that has too few designs, repeats an id or an artwork, has no picture file, or has a picture the game
 * can't read (the picker draws each thumbnail from that picture, so an unreadable one is a missing thumbnail).
 * It also keeps the three copies of the category list in step: the API's, the game's and the design builder's.
 */
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { MOOD_CANVAS_CATEGORIES, checkDesignSvg } from '../src/lib/moodCanvas';

const repo = join(__dirname, '..', '..', '..');
const games = join(repo, 'packages', 'games');

/** Every category has at least this many designs, all bundled with the game (so they colour offline). */
export const MIN_PER_CATEGORY = 10;
export const MIN_BUNDLED_PER_CATEGORY = 3;

interface Entry {
  id: string;
  title: string;
  category?: string;
  difficulty: string;
  regions: number;
  svg?: string;
}

/** A picture file, with Windows line endings (from a checkout) read as plain newlines. */
const readSvg = (file: string) => readFileSync(file, 'utf8').replace(/\r\n/g, '\n');

export function checkMoodCanvasDesigns(): string[] {
  const problems: string[] = [];
  const known = new Set<string>(MOOD_CANVAS_CATEGORIES);

  // The category list: the same in the API, the game (catalog.dart) and the design builder.
  const dart = readFileSync(join(games, 'lib', 'src', 'games', 'mood_canvas', 'catalog.dart'), 'utf8');
  const block = dart.slice(dart.indexOf('const designCategories'), dart.indexOf('};', dart.indexOf('const designCategories')));
  const dartKeys = [...block.matchAll(/^\s+'([a-z_]+)': \(/gm)].map((m) => m[1]);
  const builder = readFileSync(join(games, 'tool', 'make_designs.mjs'), 'utf8').match(/export const CATEGORIES = \[([^\]]*)\]/)?.[1] ?? '';
  const builderKeys = [...builder.matchAll(/'([a-z_]+)'/g)].map((m) => m[1]);
  for (const [name, keys] of [['the game (catalog.dart)', dartKeys], ['the design builder (make_designs.mjs)', builderKeys]] as const) {
    if ([...keys].sort().join() !== [...known].sort().join()) problems.push(`${name} lists the categories ${keys.join(', ')}; the API lists ${[...known].join(', ')}`);
  }

  const index = (JSON.parse(readFileSync(join(games, 'assets', 'mood_canvas', 'index.json'), 'utf8')) as { designs: Entry[] }).designs;
  const seed = JSON.parse(readFileSync(join(repo, 'apps', 'api', 'prisma', 'mood-canvas-designs.json'), 'utf8')) as Entry[];
  const dir = join(games, 'assets', 'mood_canvas', 'designs');

  const ids = new Set<string>();
  const artwork = new Map<string, string>();
  const perCategory = new Map<string, number>();
  for (const e of index) {
    if (ids.has(e.id)) problems.push(`${e.id}: listed twice`);
    ids.add(e.id);
    if (!e.category) problems.push(`${e.id}: no category`);
    else if (!known.has(e.category)) problems.push(`${e.id}: unknown category "${e.category}"`);
    else perCategory.set(e.category, (perCategory.get(e.category) ?? 0) + 1);

    const file = join(dir, `${e.id}.svg`);
    if (!existsSync(file)) {
      problems.push(`${e.id}: no picture file (designs/${e.id}.svg), so no thumbnail`);
      continue;
    }
    const svg = readSvg(file);
    const check = checkDesignSvg(svg);
    if (!check.ok) problems.push(`${e.id}: the picture can't be coloured: ${check.problems.join('; ')}`);
    if (check.regions !== e.regions) problems.push(`${e.id}: the index says ${e.regions} areas, the picture has ${check.regions}`);
    if (check.category !== e.category) problems.push(`${e.id}: the picture says category "${check.category}", the index "${e.category}"`);
    const body = svg.replace(/<svg[^>]*>/, '');
    const twin = artwork.get(body);
    if (twin) problems.push(`${e.id}: the same artwork as ${twin}`);
    artwork.set(body, e.id);
  }
  for (const f of readdirSync(dir)) if (!ids.has(f.replace(/\.svg$/, ''))) problems.push(`designs/${f}: not in the index`);

  for (const c of known) {
    const n = perCategory.get(c) ?? 0;
    if (n < MIN_PER_CATEGORY) problems.push(`${c}: only ${n} designs (at least ${MIN_PER_CATEGORY})`);
    if (n < MIN_BUNDLED_PER_CATEGORY) problems.push(`${c}: only ${n} bundled for offline use (at least ${MIN_BUNDLED_PER_CATEGORY})`);
  }

  // The server's starting designs are exactly the bundled ones.
  const seedById = new Map(seed.map((s) => [s.id, s]));
  if (seed.length !== index.length) problems.push(`the server has ${seed.length} built-in designs, the game ${index.length}`);
  for (const e of index) {
    const s = seedById.get(e.id);
    if (!s) problems.push(`${e.id}: missing from prisma/mood-canvas-designs.json`);
    else {
      if (s.category !== e.category || s.title !== e.title || s.difficulty !== e.difficulty || s.regions !== e.regions) problems.push(`${e.id}: the server's copy differs from the game's`);
      if (existsSync(join(dir, `${e.id}.svg`)) && s.svg?.replace(/\r\n/g, '\n') !== readSvg(join(dir, `${e.id}.svg`))) problems.push(`${e.id}: the server's picture differs from the game's`);
    }
  }
  return problems;
}

if (require.main === module) {
  const problems = checkMoodCanvasDesigns();
  if (problems.length) {
    console.error(`MoodCanvas designs: ${problems.length} problem(s)\n  ${problems.join('\n  ')}`);
    process.exit(1);
  }
  console.log('MoodCanvas designs: all good');
}
