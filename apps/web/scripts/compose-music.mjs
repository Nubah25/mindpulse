// Composes the MindPulse bundled tracks from scratch — original works, released under CC0 — and encodes
// them to MP3 (22.05 kHz mono, 48 kbps). Deterministic: the same script always writes the same music.
//
//   npm i --no-save @breezystack/lamejs
//   node apps/web/scripts/compose-music.mjs apps/web/public/music && cp apps/web/public/music/*.mp3 apps/mobile/assets/music/
import fs from 'fs';
import path from 'path';
import { Mp3Encoder } from '@breezystack/lamejs';

const SR = 22050;
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });

let seed = 7;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const hz = (m) => 440 * 2 ** ((m - 69) / 12);

function track(seconds) {
  return new Float32Array(Math.floor(seconds * SR));
}
function env(t, dur, a, r) {
  if (t < 0 || t > dur + r) return 0;
  const up = a > 0 ? Math.min(1, t / a) : 1;
  const down = t > dur ? 1 - (t - dur) / r : 1;
  return up * Math.max(0, down);
}
/** Soft keys: sine + decaying harmonics. */
function keys(buf, start, midi, dur, vol = 0.18, bright = 1) {
  const f = hz(midi), s0 = Math.floor(start * SR), n = Math.floor((dur + 1.5) * SR);
  for (let i = 0; i < n && s0 + i < buf.length; i++) {
    const t = i / SR;
    const e = env(t, dur, 0.008, 1.2) * Math.exp(-t * 1.6);
    const v = Math.sin(2 * Math.PI * f * t) + 0.35 * bright * Math.exp(-t * 4) * Math.sin(4 * Math.PI * f * t) + 0.12 * bright * Math.exp(-t * 7) * Math.sin(6 * Math.PI * f * t);
    buf[s0 + i] += vol * e * v;
  }
}
/** Pad: detuned sines, slow attack and release. */
function pad(buf, start, midis, dur, vol = 0.07, attack = 2, release = 2.5) {
  const s0 = Math.floor(start * SR), n = Math.floor((dur + release) * SR);
  for (const m of midis) {
    const f = hz(m);
    const ph = rnd() * 6.28;
    for (let i = 0; i < n && s0 + i < buf.length; i++) {
      const t = i / SR;
      const e = env(t, dur, attack, release);
      buf[s0 + i] += (vol / midis.length) * 2 * e * (Math.sin(2 * Math.PI * f * 0.997 * t + ph) + Math.sin(2 * Math.PI * f * 1.003 * t) + 0.3 * Math.sin(2 * Math.PI * f * 2 * t));
    }
  }
}
function bass(buf, start, midi, dur, vol = 0.22) {
  const f = hz(midi), s0 = Math.floor(start * SR), n = Math.floor((dur + 0.3) * SR);
  for (let i = 0; i < n && s0 + i < buf.length; i++) {
    const t = i / SR;
    buf[s0 + i] += vol * env(t, dur, 0.01, 0.25) * (Math.sin(2 * Math.PI * f * t) + 0.25 * Math.sin(4 * Math.PI * f * t));
  }
}
function kick(buf, start, vol = 0.5) {
  const s0 = Math.floor(start * SR);
  let ph = 0;
  for (let i = 0; i < 0.35 * SR && s0 + i < buf.length; i++) {
    const t = i / SR;
    ph += (2 * Math.PI * (45 + 90 * Math.exp(-t * 30))) / SR;
    buf[s0 + i] += vol * Math.exp(-t * 9) * Math.sin(ph);
  }
}
function hat(buf, start, vol = 0.05, decay = 40) {
  const s0 = Math.floor(start * SR);
  let prev = 0;
  for (let i = 0; i < 0.12 * SR && s0 + i < buf.length; i++) {
    const w = rnd() * 2 - 1, hp = w - prev; prev = w; // crude high-pass
    buf[s0 + i] += vol * Math.exp(-(i / SR) * decay) * hp;
  }
}
/** Schroeder reverb. */
function reverb(buf, mix = 0.3, size = 1) {
  const combs = [1116, 1188, 1277, 1356].map((d) => ({ d: Math.floor((d * size * SR) / 44100), b: null, i: 0 }));
  const aps = [556, 341].map((d) => ({ d: Math.floor((d * SR) / 44100), b: null, i: 0 }));
  combs.forEach((c) => (c.b = new Float32Array(c.d)));
  aps.forEach((a) => (a.b = new Float32Array(a.d)));
  const wet = new Float32Array(buf.length);
  for (let n = 0; n < buf.length; n++) {
    let s = 0;
    for (const c of combs) { const y = c.b[c.i]; c.b[c.i] = buf[n] + y * 0.8; c.i = (c.i + 1) % c.d; s += y; }
    s /= 4;
    for (const a of aps) { const y = a.b[a.i]; const x = s + y * 0.5; a.b[a.i] = x; s = y - x * 0.5; a.i = (a.i + 1) % a.d; }
    wet[n] = s;
  }
  for (let n = 0; n < buf.length; n++) buf[n] = buf[n] * (1 - mix) + wet[n] * mix * 1.6;
}
function finish(buf, name) {
  reverb(buf, 0.32);
  // fade in/out + normalise
  const fi = 1.5 * SR, fo = 5 * SR;
  let peak = 0;
  for (let i = 0; i < buf.length; i++) {
    if (i < fi) buf[i] *= i / fi;
    if (i > buf.length - fo) buf[i] *= (buf.length - i) / fo;
    peak = Math.max(peak, Math.abs(buf[i]));
  }
  const g = 0.8 / peak;
  const pcm = new Int16Array(buf.length);
  for (let i = 0; i < buf.length; i++) pcm[i] = Math.max(-32767, Math.min(32767, Math.tanh(buf[i] * g) * 32767));
  const enc = new Mp3Encoder(1, SR, 48);
  const parts = [];
  for (let i = 0; i < pcm.length; i += 1152) { const p = enc.encodeBuffer(pcm.subarray(i, i + 1152)); if (p.length) parts.push(Buffer.from(p)); }
  parts.push(Buffer.from(enc.flush()));
  const file = path.join(out, `${name}.mp3`);
  fs.writeFileSync(file, Buffer.concat(parts));
  console.log(name, (fs.statSync(file).size / 1024).toFixed(0) + ' KB', (buf.length / SR).toFixed(0) + ' s');
}

// Chord helpers (MIDI root + intervals).
const ch = (root, ...iv) => iv.map((x) => root + x);
const maj7 = (r) => ch(r, 0, 4, 7, 11), min7 = (r) => ch(r, 0, 3, 7, 10), add9 = (r) => ch(r, 0, 4, 7, 14), m9 = (r) => ch(r, 0, 3, 7, 14);

// 1. Still Water — sleep: drone + very slow pads, sparse high notes.
{
  const b = track(84);
  const prog = [m9(45), maj7(41), add9(48), ch(43, 0, 5, 7, 14)];
  for (let k = 0; k < 10; k++) pad(b, k * 8, prog[k % 4], 8.5, 0.09, 3, 4);
  for (let k = 0; k < 10; k++) bass(b, k * 8, prog[k % 4][0] - 12, 7.5, 0.1);
  const pent = [69, 72, 74, 76, 79, 81];
  for (let t = 4; t < 78; t += 5 + rnd() * 4) keys(b, t, pent[Math.floor(rnd() * pent.length)], 2, 0.07, 0.3);
  finish(b, 'still-water');
}
// 2. Slow Breath — anxious: pad swells at 6 breaths a minute (10 s), gentle plucks.
{
  const b = track(80);
  const prog = [add9(50), maj7(46), add9(53), maj7(48)];
  for (let k = 0; k < 8; k++) pad(b, k * 10, prog[k % 4], 5, 0.1, 4.5, 5); // in for 4–5 s, out for 5 s
  const notes = [62, 64, 66, 69, 71, 74];
  for (let k = 0; k < 8; k++) for (let j = 0; j < 4; j++) keys(b, k * 10 + 1 + j * 2.2, notes[(k + j * 2) % notes.length], 1.5, 0.08, 0.4);
  finish(b, 'slow-breath');
}
// 3. Soft Morning — low: slow piano, I–vi–IV–V in C, 60 bpm.
{
  const b = track(80);
  const prog = [ch(48, 0, 7, 16, 19), ch(45, 0, 7, 15, 19), ch(41, 0, 7, 16, 19), ch(43, 0, 7, 16, 17)];
  const mel = [[76, 74, 72, 74], [72, 71, 69, 71], [69, 72, 74, 72], [71, 74, 76, 74]];
  for (let k = 0; k < 19; k++) {
    const t = k * 4, c = prog[k % 4];
    c.forEach((m, i) => keys(b, t + i * 0.06, m, 3.5, 0.11, 0.6));
    if (k >= 2) mel[k % 4].forEach((m, i) => keys(b, t + i + 0.02 * rnd(), m, 0.9, 0.13, 0.8));
  }
  finish(b, 'soft-morning');
}
// 4. Small Light — low → lift: same progression, arpeggios, brighter, 84 bpm.
{
  const b = track(80);
  const beat = 60 / 84;
  const prog = [ch(48, 0, 7, 12, 16, 19, 24), ch(45, 0, 7, 12, 15, 19, 24), ch(41, 0, 7, 12, 16, 21, 24), ch(43, 0, 7, 11, 14, 19, 23)];
  for (let bar = 0; bar * 4 * beat < 76; bar++) {
    const c = prog[bar % 4], t0 = bar * 4 * beat;
    bass(b, t0, c[0] - 12, 4 * beat * 0.95, 0.12);
    pad(b, t0, c.slice(2, 5), 4 * beat, 0.04, 0.8, 1);
    for (let s = 0; s < 8; s++) keys(b, t0 + s * beat * 0.5, c[[1, 2, 3, 4, 5, 4, 3, 2][s]] + 12, 0.6, 0.08, 1);
    if (bar >= 4) kick(b, t0, 0.25), kick(b, t0 + 2 * beat, 0.2);
  }
  finish(b, 'small-light');
}
// 5. Desk Lamp — neutral/focus: lo-fi 75 bpm, 7th chords, soft drums.
{
  const b = track(82);
  const beat = 60 / 75;
  const prog = [min7(50), ch(43, 0, 4, 10, 14), maj7(48), min7(45)];
  for (let bar = 0; bar * 4 * beat < 78; bar++) {
    const c = prog[bar % 4], t0 = bar * 4 * beat;
    c.forEach((m, i) => keys(b, t0 + 0.03 * i, m + 12, 3.4 * beat, 0.07, 0.5));
    bass(b, t0, c[0] - 12, 1.5 * beat, 0.16);
    bass(b, t0 + 2.5 * beat, c[0] - 12 + 7, 1.2 * beat, 0.12);
    kick(b, t0, 0.35); kick(b, t0 + 2.5 * beat, 0.25);
    for (let s = 0; s < 8; s++) hat(b, t0 + s * beat * 0.5 + (s % 2 ? 0.04 : 0), s % 2 ? 0.025 : 0.04);
    hat(b, t0 + beat, 0.09, 18); hat(b, t0 + 3 * beat, 0.09, 18); // soft snare-ish
  }
  finish(b, 'desk-lamp');
}
// 6. Let It Out — angry: driving minor pulse 120 bpm that settles in the last third.
{
  const b = track(76);
  const beat = 0.5;
  const prog = [57, 53, 48, 55]; // Am F C G roots
  for (let bar = 0; bar * 4 * beat < 72; bar++) {
    const r = prog[bar % 4], t0 = bar * 4 * beat, calm = bar >= 24;
    for (let s = 0; s < 8; s++) bass(b, t0 + s * beat * 0.5, r - 24, beat * 0.4, calm ? 0.1 : 0.2);
    const chord = r === 57 || r === 52 ? ch(r, 0, 3, 7) : ch(r, 0, 4, 7);
    pad(b, t0, chord, 4 * beat, calm ? 0.06 : 0.09, 0.05, 0.4);
    if (!calm) for (let s = 0; s < 4; s++) kick(b, t0 + s * beat, 0.45);
    else kick(b, t0, 0.3);
    if (!calm) for (let s = 0; s < 8; s++) hat(b, t0 + s * beat * 0.5, 0.05);
    if (!calm) hat(b, t0 + beat, 0.12, 15), hat(b, t0 + 3 * beat, 0.12, 15);
  }
  finish(b, 'let-it-out');
}
// 7. Sunny Steps — happy: bright major 112 bpm, arpeggios, claps.
{
  const b = track(76);
  const beat = 60 / 112;
  const prog = [ch(55, 0, 4, 7, 12), ch(52, 0, 3, 7, 12), ch(48, 0, 4, 7, 12), ch(50, 0, 4, 7, 12)];
  for (let bar = 0; bar * 4 * beat < 72; bar++) {
    const c = prog[bar % 4], t0 = bar * 4 * beat;
    for (let s = 0; s < 8; s++) keys(b, t0 + s * beat * 0.5, c[[0, 1, 2, 3, 2, 1, 2, 3][s]] + 12, 0.4, 0.08, 1);
    bass(b, t0, c[0] - 12, beat * 0.8, 0.16); bass(b, t0 + 1.5 * beat, c[0] - 12, beat * 0.4, 0.12); bass(b, t0 + 2 * beat, c[0] - 5, beat * 0.8, 0.14);
    for (let s = 0; s < 4; s++) kick(b, t0 + s * beat, 0.35);
    hat(b, t0 + beat, 0.13, 16); hat(b, t0 + 3 * beat, 0.13, 16);
    for (let s = 0; s < 8; s++) hat(b, t0 + s * beat * 0.5 + beat * 0.25, 0.03);
  }
  finish(b, 'sunny-steps');
}
// 8. Open Window — gentle lift 92 bpm.
{
  const b = track(78);
  const beat = 60 / 92;
  const prog = [add9(53), add9(48), ch(50, 0, 3, 7, 10), ch(46, 0, 4, 7, 14)];
  const mel = [77, 76, 72, 74, 76, 79, 77, 74];
  for (let bar = 0; bar * 4 * beat < 74; bar++) {
    const c = prog[bar % 4], t0 = bar * 4 * beat;
    pad(b, t0, c.map((m) => m + 12), 4 * beat, 0.05, 0.5, 1);
    bass(b, t0, c[0] - 12, 2 * beat, 0.15); bass(b, t0 + 2 * beat, c[0] - 12, 1.5 * beat, 0.12);
    if (bar >= 2) for (let s = 0; s < 4; s++) keys(b, t0 + s * beat, mel[(bar * 2 + s) % mel.length], beat * 0.9, 0.1, 0.8);
    kick(b, t0, 0.3); kick(b, t0 + 2 * beat, 0.25);
    for (let s = 0; s < 4; s++) hat(b, t0 + s * beat + beat * 0.5, 0.035);
  }
  finish(b, 'open-window');
}
