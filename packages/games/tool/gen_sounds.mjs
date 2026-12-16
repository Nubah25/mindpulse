// Synthesises the games' sound effects. The games have no background music: only short, soft sounds that answer
// something the person just did. Everything is generated from code (no third-party recordings) and deterministic.
//   node tool/gen_sounds.mjs        → assets/sounds/*.wav (16 kHz mono, 16-bit)
//
// Rules (checked in CI by apps/web/test/game-audio.test.mjs): every file ≤ 0.8 s, never looped, loudness about
// −20 dB (RMS, an approximation of −20 LUFS for sounds this short) with peaks below −6 dBFS.
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 16000;
const out = join(dirname(fileURLToPath(import.meta.url)), '..', 'assets', 'sounds');
mkdirSync(out, { recursive: true });

let seed = 299;
const rand = () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;
const white = () => rand() * 2 - 1;

function onePole(cut) {
  const a = Math.exp((-2 * Math.PI * cut) / RATE);
  let y = 0;
  return (x) => (y = (1 - a) * x + a * y);
}

const TARGET_RMS = 10 ** (-20 / 20); // ≈ −20 dB
const MAX_PEAK = 10 ** (-6.5 / 20); // below −6 dBFS

/**
 * Render a one-shot of `seconds`, gently faded in and out, then levelled to the loudness and peak limits.
 * `quieter` (dB) sits a sound below the usual level (MindWord's wrong-letter tap is meant to be barely there).
 */
function oneShot(seconds, fn, quieter = 0) {
  const n = Math.round(RATE * seconds);
  const s = new Float32Array(n);
  for (let i = 0; i < n; i++) s[i] = fn(i / RATE);
  const fadeIn = Math.round(RATE * 0.004);
  const fadeOut = Math.round(RATE * 0.05);
  for (let i = 0; i < fadeIn; i++) s[i] *= i / fadeIn;
  for (let i = 0; i < fadeOut; i++) s[n - 1 - i] *= i / fadeOut;
  let peak = 0;
  let sq = 0;
  for (const v of s) {
    peak = Math.max(peak, Math.abs(v));
    sq += v * v;
  }
  const rms = Math.sqrt(sq / n);
  const g = Math.min(TARGET_RMS / rms, MAX_PEAK / peak) * 10 ** (-quieter / 20);
  return s.map((v) => v * g);
}

function wav(name, samples) {
  const buf = Buffer.alloc(44 + samples.length * 2);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + samples.length * 2, 4); buf.write('WAVE', 8);
  buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(RATE, 24); buf.writeUInt32LE(RATE * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34);
  buf.write('data', 36); buf.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((v, i) => buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2));
  writeFileSync(join(out, `${name}.wav`), buf);
  console.log(`${name}.wav  ${(buf.length / 1024).toFixed(1)} KB  ${(samples.length / RATE).toFixed(2)} s`);
}

/** A bell-like tone: a sine with a quiet octave, decaying. Notes come from a pentatonic scale, so they always agree. */
const bell = (f, t, decay = 6) => (t < 0 ? 0 : (Math.sin(2 * Math.PI * f * t) + 0.25 * Math.sin(2 * Math.PI * 2 * f * t)) * Math.exp(-t * decay));

// Card flip: a light paper "flick" — a very short burst of soft, filtered noise.
{
  const lp = onePole(2400);
  wav('fx_flip', oneShot(0.12, (t) => lp(white()) * Math.sin(Math.PI * (t / 0.12)) ** 2));
}
// A match: one soft chime (G5).
wav('fx_match', oneShot(0.55, (t) => bell(783.99, t, 7)));
// A soft pop (bubble-like), for games that need one.
wav('fx_pop', oneShot(0.12, (t) => Math.sin(2 * Math.PI * (300 + 900 * t) * t) * Math.exp(-t * 30)));
// Board finished: a gentle two-note chime (E5 → A5).
wav('fx_finish', oneShot(0.8, (t) => bell(659.25, t, 5) + bell(880, t - 0.16, 5)));

// MindWord
// A soft key tap: a tiny, muted wooden click.
{
  const lp = onePole(1800);
  wav('fx_tap', oneShot(0.06, (t) => (lp(white()) * 0.6 + Math.sin(2 * Math.PI * 520 * t) * 0.4) * Math.exp(-t * 90)));
}
// A wrong letter: the same kind of tap, lower and 10 dB quieter. Never a buzzer.
{
  const lp = onePole(900);
  wav('fx_soft', oneShot(0.06, (t) => (lp(white()) * 0.5 + Math.sin(2 * Math.PI * 330 * t) * 0.5) * Math.exp(-t * 80), 10));
}
// A word solved: three rising notes from the pentatonic scale (C5, E5, G5), close together.
wav('fx_solve', oneShot(0.8, (t) => bell(523.25, t, 6) + bell(659.25, t - 0.09, 6) + bell(783.99, t - 0.18, 5)));
// A hint: a light sparkle, a few quick high notes that fade.
wav('fx_sparkle', oneShot(0.5, (t) => [0, 0.05, 0.1, 0.15].reduce((a, d, i) => a + bell([1567.98, 1760, 2093, 2349.3][i], t - d, 14) * 0.6, 0)));

// Candy Bloom
// A swap: a soft "swish", filtered noise that rises and falls.
{
  const lp = onePole(1400);
  wav('fx_swish', oneShot(0.16, (t) => lp(white()) * Math.sin(Math.PI * (t / 0.16)) ** 3, 3));
}
// A cascade: one chime per step, each a note higher on the pentatonic scale (C5 D5 E5 G5 A5); step 5 and beyond
// stay on the top note. One note, quick to decay, so quick cascades don't pile up.
['fx_bloom1', 'fx_bloom2', 'fx_bloom3', 'fx_bloom4', 'fx_bloom5'].forEach((name, i) =>
  wav(name, oneShot(0.4, (t) => bell([523.25, 587.33, 659.25, 783.99, 880][i], t, 9))),
);
// A special piece: a soft shimmer, two close high notes with a slow wobble.
wav('fx_shimmer', oneShot(0.6, (t) => (bell(1318.5, t, 6) + bell(1975.5, t - 0.04, 7) * 0.5) * (1 + 0.3 * Math.sin(2 * Math.PI * 9 * t))));
// A garden finished: a gentle rising arpeggio that settles (C5 E5 G5 C6).
wav('fx_garden', oneShot(0.8, (t) => bell(523.25, t, 5) + bell(659.25, t - 0.1, 5) + bell(783.99, t - 0.2, 5) + bell(1046.5, t - 0.3, 4)));

// Fresh Slash
// A fast swipe: a light airy whoosh, band-limited noise that sweeps up then fades. Quiet: it plays often.
{
  const lp = onePole(2600);
  const hp = onePole(500);
  wav('fx_whoosh', oneShot(0.18, (t) => {
    const x = lp(white());
    return (x - hp(x)) * Math.sin(Math.PI * (t / 0.18)) ** 2;
  }, 6));
}
// A slice: a short juicy "plip", a soft noise splash over a quick falling tone. Three variations so it never
// sounds like a machine.
[[620, 2200], [560, 2000], [690, 2400]].forEach(([f, cut], i) => {
  const lp = onePole(cut);
  wav(`fx_slice${i + 1}`, oneShot(0.14, (t) =>
    (lp(white()) * 0.55 * Math.exp(-t * 38)) + Math.sin(2 * Math.PI * (f - 1200 * t) * t) * 0.6 * Math.exp(-t * 26), 2));
});
// A juicy combo: a bright sparkle, quick rising high notes (pentatonic).
wav('fx_combo', oneShot(0.5, (t) => [0, 0.045, 0.09].reduce((a, d, i) => a + bell([1318.5, 1567.98, 2093][i], t - d, 11) * 0.7, 0)));
// End of a round: a calm, low two-note chime (G4 → C5) that settles.
wav('fx_round', oneShot(0.8, (t) => bell(392, t, 4) + bell(523.25, t - 0.2, 4)));
