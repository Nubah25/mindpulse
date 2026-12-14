// Synthesises the games' sounds: ambient loops (background music beds) and short, soft effects.
// Everything is generated from code (no third-party recordings), deterministic,
// and crossfaded end→start so each file loops without a click.
//   node tool/gen_sounds.mjs        → assets/sounds/*.wav (16 kHz mono, 16-bit)
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const RATE = 16000;
const SECONDS = 6;
const FADE = Math.round(RATE * 0.5);
const N = RATE * SECONDS;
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
function brown() {
  let y = 0;
  return () => (y = Math.max(-1, Math.min(1, y * 0.995 + white() * 0.04)));
}
/** Band-pass made of a high-pass (x − low) and a low-pass. */
function band(lo, hi) {
  const l = onePole(lo);
  const h = onePole(hi);
  return (x) => h(x - l(x));
}

/** Render N + FADE samples, then fold the tail over the head so the loop is seamless. */
function render(fn) {
  const raw = new Float32Array(N + FADE);
  for (let i = 0; i < raw.length; i++) raw[i] = fn(i, i / RATE);
  const loop = raw.slice(0, N);
  for (let i = 0; i < FADE; i++) {
    const w = i / FADE;
    loop[i] = raw[N + i] * (1 - w) + loop[i] * w;
  }
  let peak = 0;
  for (const v of loop) peak = Math.max(peak, Math.abs(v));
  const g = peak ? 0.6 / peak : 1;
  return loop.map((v) => v * g);
}

function wav(name, samples) {
  const buf = Buffer.alloc(44 + samples.length * 2);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + samples.length * 2, 4); buf.write('WAVE', 8);
  buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(RATE, 24); buf.writeUInt32LE(RATE * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34);
  buf.write('data', 36); buf.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((v, i) => buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, v)) * 32767), 44 + i * 2));
  writeFileSync(join(out, `${name}.wav`), buf);
  console.log(`${name}.wav  ${(buf.length / 1024).toFixed(0)} KB`);
}

/** Short decaying sine "events" (droplets, chirps, clinks) scheduled at random times. */
function events(count, make) {
  const list = Array.from({ length: count }, () => make(rand() * (SECONDS + 0.5)));
  return (t) => list.reduce((s, e) => s + e(t), 0);
}

// Rain: soft low-passed hiss plus scattered droplets.
{
  const lp = onePole(2200);
  const drops = events(70, (at) => {
    const f = 1500 + rand() * 2500, a = 0.15 + rand() * 0.25;
    return (t) => (t < at || t > at + 0.04 ? 0 : a * Math.sin(2 * Math.PI * f * (t - at)) * Math.exp(-(t - at) * 120));
  });
  wav('rain', render((_, t) => lp(white()) * 0.7 + drops(t)));
}
// Stream: band-limited noise with a gentle burble.
{
  const bp = band(300, 2500);
  wav('stream', render((_, t) => bp(white()) * (0.7 + 0.3 * Math.sin(2 * Math.PI * 3.1 * t) * Math.sin(2 * Math.PI * 0.7 * t))));
}
// Waves: one slow swell per loop (period = loop length keeps it seamless).
{
  const b = brown();
  const lp = onePole(900);
  wav('waves', render((_, t) => lp(b()) * (0.15 + 0.85 * Math.pow(Math.sin((Math.PI * t) / SECONDS), 2))));
}
// Wind: brown noise whose brightness rises and falls.
{
  const b = brown();
  const lpA = onePole(250), lpB = onePole(900);
  wav('wind', render((_, t) => { const x = b(); const m = 0.5 + 0.5 * Math.sin((2 * Math.PI * t) / SECONDS); return lpA(x) * (1 - m) + lpB(x) * m; }));
}
// Birds: quiet outdoor bed plus short rising/falling chirps.
{
  const lp = onePole(600);
  const chirps = events(16, (at) => {
    const f0 = 2500 + rand() * 1500, sweep = (rand() - 0.5) * 3000, dur = 0.06 + rand() * 0.08, a = 0.3 + rand() * 0.3;
    return (t) => {
      const u = t - at;
      if (u < 0 || u > dur) return 0;
      return a * Math.sin(2 * Math.PI * (f0 * u + (sweep * u * u) / (2 * dur))) * Math.sin((Math.PI * u) / dur);
    };
  });
  wav('birds', render((_, t) => lp(white()) * 0.15 + chirps(t)));
}
// Café: low murmur of voices plus the odd cup clink.
{
  const bp = band(200, 1100);
  const clinks = events(5, (at) => {
    const f = 3000 + rand() * 1500;
    return (t) => (t < at || t > at + 0.4 ? 0 : 0.18 * Math.sin(2 * Math.PI * f * (t - at)) * Math.exp(-(t - at) * 14));
  });
  wav('cafe', render((_, t) => bp(white()) * (0.6 + 0.4 * Math.abs(Math.sin(2 * Math.PI * 2.3 * t + Math.sin(t)))) + clinks(t)));
}
// Market: busier, brighter crowd with syllable-like movement.
{
  const bp = band(300, 1800);
  wav('market', render((_, t) => bp(white()) * (0.45 + 0.55 * Math.abs(Math.sin(2 * Math.PI * 4.2 * t) * Math.sin(2 * Math.PI * 1.3 * t + 1)))));
}

// ───────────── Short effects (one-shot, no loop) ─────────────
// Soft and short by design: chimes on a pentatonic scale so they always sound pleasant together.

/** Render a one-shot of `seconds`, gently faded in and out, peak-normalised to `level`. */
function oneShot(seconds, fn, level = 0.5) {
  const n = Math.round(RATE * seconds);
  const s = new Float32Array(n);
  for (let i = 0; i < n; i++) s[i] = fn(i / RATE);
  const fadeIn = Math.round(RATE * 0.004);
  const fadeOut = Math.round(RATE * 0.05);
  for (let i = 0; i < fadeIn; i++) s[i] *= i / fadeIn;
  for (let i = 0; i < fadeOut; i++) s[n - 1 - i] *= i / fadeOut;
  let peak = 0;
  for (const v of s) peak = Math.max(peak, Math.abs(v));
  return peak ? s.map((v) => (v * level) / peak) : s;
}
/** A bell-like tone: a sine with a quiet octave, decaying. */
const bell = (f, t, decay = 5) => (Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(2 * Math.PI * 2 * f * t)) * Math.exp(-t * decay);

// Card flip: a very short, soft swish.
{
  const lp = onePole(1800);
  wav('fx_flip', oneShot(0.16, (t) => lp(white()) * Math.sin(Math.PI * (t / 0.16)), 0.35));
}
// A match: two rising chime notes (C5 → G5).
wav('fx_match', oneShot(0.9, (t) => bell(523.25, t) + (t > 0.12 ? bell(783.99, t - 0.12) : 0), 0.45));
// A soft pop (bubble-like).
wav('fx_pop', oneShot(0.14, (t) => Math.sin(2 * Math.PI * (300 + 900 * t) * t) * Math.exp(-t * 30), 0.4));
// Well done: a gentle three-note arpeggio (C5 E5 G5).
wav('fx_finish', oneShot(1.6, (t) => bell(523.25, t, 3) + (t > 0.18 ? bell(659.25, t - 0.18, 3) : 0) + (t > 0.36 ? bell(783.99, t - 0.36, 3) : 0), 0.45));

