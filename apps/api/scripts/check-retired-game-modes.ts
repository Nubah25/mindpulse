/**
 * Retired game modes stay retired (run in CI through test/unit/retiredGameModes.test.ts, or on its own:
 * `npm run check:retired-modes -w apps/api`). MindWord's Daily Word, Candy Bloom's Zen Garden and Fresh Slash's
 * Release and Zen Orchard were removed: no code, route, asset or translation for them may come back.
 *
 * A line may still name one when it says it is retired or no longer offered (the redirects for old links, the
 * readable labels for old sessions in history and "Download my data"). Tests are not scanned: they check that old
 * links and old rows still work.
 */
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const repo = join(__dirname, '..', '..', '..');

/** Where the apps' code, routes, assets and translations live. */
const ROOTS = [
  'packages/games/lib',
  'packages/games/assets',
  'apps/mobile/lib',
  'apps/mobile/assets/i18n',
  'apps/web/src',
  'apps/api/src',
  'apps/api/prisma/seed-data.ts',
];
const EXTENSIONS = /\.(dart|ts|tsx|json|txt|svg)$/;

const PATTERNS: [RegExp, string][] = [
  [/daily[ _-]?word/i, 'Daily Word'],
  [/zen[ _-]?garden/i, 'Zen Garden'],
  [/zen[ _-]?orchard/i, 'Zen Orchard'],
  [/SlashMode\.(release|zen)\b/, "Fresh Slash's Release or Zen mode"],
  [/release (mode|round)/i, "Fresh Slash's Release mode"],
  [/guesses\.txt/, "Daily Word's guess list"],
  [/games\.modes\.(mindword\.daily|candy_bloom\.zen|fresh_slash\.(release|zen))\b/, 'a translation for a retired mode'],
];
/** A line that says the mode is gone may name it. */
const ALLOWED = /retired|no longer offered/i;

function files(path: string): string[] {
  if (!existsSync(path)) return [];
  if (statSync(path).isFile()) return [path];
  return readdirSync(path).flatMap((f) => (f === 'node_modules' || f.startsWith('.') ? [] : files(join(path, f))));
}

export function checkRetiredGameModes(): string[] {
  const problems: string[] = [];
  for (const root of ROOTS) {
    for (const file of files(join(repo, root))) {
      if (!EXTENSIONS.test(file)) continue;
      const rel = relative(repo, file).replace(/\\/g, '/');
      readFileSync(file, 'utf8')
        .split('\n')
        .forEach((line, i) => {
          if (ALLOWED.test(line)) return;
          for (const [re, what] of PATTERNS) if (re.test(line)) problems.push(`${rel}:${i + 1}: ${what}: ${line.trim().slice(0, 120)}`);
        });
    }
  }

  // Translations: no mode names for the retired modes, in either language, on either app.
  for (const f of ['apps/web/src/i18n/en.json', 'apps/web/src/i18n/bn.json', 'apps/mobile/assets/i18n/en.json', 'apps/mobile/assets/i18n/bn.json']) {
    const modes = (JSON.parse(readFileSync(join(repo, f), 'utf8')) as { games?: { modes?: Record<string, Record<string, string>> } }).games?.modes ?? {};
    for (const [game, mode] of [['mindword', 'daily'], ['candy_bloom', 'zen'], ['fresh_slash', 'release'], ['fresh_slash', 'zen']]) {
      if (modes[game]?.[mode] !== undefined) problems.push(`${f}: games.modes.${game}.${mode} is a retired mode`);
    }
  }
  return problems;
}

if (require.main === module) {
  const problems = checkRetiredGameModes();
  if (problems.length) {
    console.error(`Retired game modes: ${problems.length} problem(s)\n  ${problems.join('\n  ')}`);
    process.exit(1);
  }
  console.log('Retired game modes: none left');
}
