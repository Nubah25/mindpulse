// Game sound stays short and never loops: every audio file in a game folder is a one-shot of at most 1.5 s with no
// loop points. (The games have no background music; the separate Music feature is not a game folder.)
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { extname, join, relative } from 'node:path';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const GAME_FOLDERS = ['packages/games/assets', 'packages/games/lib', 'assets/games'];
const AUDIO = new Set(['.wav', '.ogg', '.mp3', '.m4a', '.aac', '.flac', '.opus']);
const MAX_SECONDS = 1.5;

function files(dir) {
  const abs = join(root, dir);
  try {
    statSync(abs);
  } catch {
    return [];
  }
  return readdirSync(abs, { recursive: true }).map((f) => join(abs, String(f))).filter((f) => statSync(f).isFile());
}

/** Duration and loop points of a PCM WAV file, read from its chunks. */
function readWav(buf) {
  assert.equal(buf.toString('ascii', 0, 4), 'RIFF');
  assert.equal(buf.toString('ascii', 8, 12), 'WAVE');
  let byteRate = 0;
  let dataBytes = 0;
  let loops = 0;
  for (let i = 12; i + 8 <= buf.length; ) {
    const id = buf.toString('ascii', i, i + 4);
    const size = buf.readUInt32LE(i + 4);
    if (id === 'fmt ') byteRate = buf.readUInt32LE(i + 16);
    if (id === 'data') dataBytes = size;
    if (id === 'smpl') loops = buf.readUInt32LE(i + 8 + 28); // number of sample loops
    i += 8 + size + (size % 2);
  }
  return { seconds: dataBytes / byteRate, loops };
}

const audio = GAME_FOLDERS.flatMap(files).filter((f) => AUDIO.has(extname(f).toLowerCase()));

test('game folders contain sound effects', () => {
  assert.ok(audio.length > 0, 'expected the games\' effects in packages/games/assets/sounds');
});

for (const f of audio) {
  const name = relative(root, f).replaceAll('\\', '/');
  test(`${name} is a short one-shot (≤ ${MAX_SECONDS} s, not looped)`, () => {
    assert.equal(extname(f).toLowerCase(), '.wav', `${name}: only WAV can be checked here; add a duration check for this format first`);
    const { seconds, loops } = readWav(readFileSync(f));
    assert.ok(seconds <= MAX_SECONDS, `${name} lasts ${seconds.toFixed(2)} s`);
    assert.equal(loops, 0, `${name} has loop points`);
  });
}

test('the sound service has no way to loop or play music', () => {
  const src = readFileSync(join(root, 'packages/games/lib/src/common/sound.dart'), 'utf8');
  assert.doesNotMatch(src, /ReleaseMode\.loop|setReleaseMode|\bmusic\s*\(/);
});
