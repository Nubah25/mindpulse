// Shape helpers for MoodCanvas's coloring designs (tool/make_designs.mjs). Every fillable shape is one closed path
// (M … Z) made of lines and cubic curves; the designs are drawn by the team from these simple parts.

export const W = 400;
export const H = 400;

const f = (n) => (Math.round(n * 10) / 10).toString();
const pt = ([x, y]) => `${f(x)} ${f(y)}`;

/** A seeded random generator (mulberry32), so the designs come out the same every build. */
export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export const rot = ([x, y], [cx, cy], a) => {
  const c = Math.cos(a), s = Math.sin(a);
  return [cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c];
};

/** A closed polygon. */
export const poly = (pts) => `M${pts.map(pt).join(' L')} Z`;

/** A smooth closed curve through the points (Catmull-Rom turned into cubics). */
export function blob(pts, tension = 1) {
  const n = pts.length;
  let d = `M${pt(pts[0])}`;
  for (let i = 0; i < n; i++) {
    const p0 = pts[(i - 1 + n) % n], p1 = pts[i], p2 = pts[(i + 1) % n], p3 = pts[(i + 2) % n];
    const c1 = [p1[0] + ((p2[0] - p0[0]) / 6) * tension, p1[1] + ((p2[1] - p0[1]) / 6) * tension];
    const c2 = [p2[0] - ((p3[0] - p1[0]) / 6) * tension, p2[1] - ((p3[1] - p1[1]) / 6) * tension];
    d += ` C${pt(c1)} ${pt(c2)} ${pt(p2)}`;
  }
  return d + ' Z';
}

/** An open smooth curve through the points (for line art). */
export function curve(pts) {
  let d = `M${pt(pts[0])}`;
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[Math.max(0, i - 1)], p1 = pts[i], p2 = pts[i + 1], p3 = pts[Math.min(pts.length - 1, i + 2)];
    const c1 = [p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6];
    const c2 = [p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6];
    d += ` C${pt(c1)} ${pt(c2)} ${pt(p2)}`;
  }
  return d;
}

export const line = (a, b) => `M${pt(a)} L${pt(b)}`;

/** An ellipse (four cubics), optionally turned by `a` radians. */
export function ellipse(cx, cy, rx, ry = rx, a = 0) {
  const k = 0.5523;
  const P = (x, y) => rot([cx + x, cy + y], [cx, cy], a);
  return `M${pt(P(rx, 0))} C${pt(P(rx, ry * k))} ${pt(P(rx * k, ry))} ${pt(P(0, ry))} C${pt(P(-rx * k, ry))} ${pt(P(-rx, ry * k))} ${pt(P(-rx, 0))} C${pt(P(-rx, -ry * k))} ${pt(P(-rx * k, -ry))} ${pt(P(0, -ry))} C${pt(P(rx * k, -ry))} ${pt(P(rx, -ry * k))} ${pt(P(rx, 0))} Z`;
}
export const circle = (cx, cy, r) => ellipse(cx, cy, r, r);

/** A rounded rectangle. */
export function rect(x, y, w, h, r = 0) {
  if (r <= 0) return poly([[x, y], [x + w, y], [x + w, y + h], [x, y + h]]);
  const k = 0.5523 * r;
  return `M${pt([x + r, y])} L${pt([x + w - r, y])} C${pt([x + w - r + k, y])} ${pt([x + w, y + r - k])} ${pt([x + w, y + r])} L${pt([x + w, y + h - r])} C${pt([x + w, y + h - r + k])} ${pt([x + w - r + k, y + h])} ${pt([x + w - r, y + h])} L${pt([x + r, y + h])} C${pt([x + r - k, y + h])} ${pt([x, y + h - r + k])} ${pt([x, y + h - r])} L${pt([x, y + r])} C${pt([x, y + r - k])} ${pt([x + r - k, y])} ${pt([x + r, y])} Z`;
}

/** A petal from (cx, cy) pointing at angle `a`: `len` long, `wid` wide, `tip` sharpness (0 round … 1 pointed). */
export function petal(cx, cy, a, len, wid, start = 0, tip = 0.5) {
  const P = (x, y) => rot([cx + x, cy + y], [cx, cy], a);
  const s = start, e = start + len;
  const w = wid / 2;
  const t = 1 - tip;
  return `M${pt(P(s, 0))} C${pt(P(s + len * 0.15, -w))} ${pt(P(e - len * 0.3 * t - len * 0.05, -w * (0.6 + 0.4 * t)))} ${pt(P(e, 0))} C${pt(P(e - len * 0.3 * t - len * 0.05, w * (0.6 + 0.4 * t)))} ${pt(P(s + len * 0.15, w))} ${pt(P(s, 0))} Z`;
}

/** A star with `n` points. */
export function star(cx, cy, r, n = 5, inner = 0.45, a0 = -Math.PI / 2) {
  const pts = [];
  for (let i = 0; i < n * 2; i++) {
    const a = a0 + (i * Math.PI) / n;
    const rr = i % 2 === 0 ? r : r * inner;
    pts.push([cx + Math.cos(a) * rr, cy + Math.sin(a) * rr]);
  }
  return poly(pts);
}

/** A heart, point down. */
export function heart(cx, cy, s) {
  return `M${pt([cx, cy + s * 0.9])} C${pt([cx - s * 0.2, cy + s * 0.65])} ${pt([cx - s, cy + s * 0.25])} ${pt([cx - s, cy - s * 0.25])} C${pt([cx - s, cy - s * 0.85])} ${pt([cx - s * 0.2, cy - s * 0.9])} ${pt([cx, cy - s * 0.4])} C${pt([cx + s * 0.2, cy - s * 0.9])} ${pt([cx + s, cy - s * 0.85])} ${pt([cx + s, cy - s * 0.25])} C${pt([cx + s, cy + s * 0.25])} ${pt([cx + s * 0.2, cy + s * 0.65])} ${pt([cx, cy + s * 0.9])} Z`;
}

/** A ring segment between radii r1 < r2 from angle a1 to a2 (an annulus slice), as a closed path. */
export function arcBand(cx, cy, r1, r2, a1, a2, steps = 8) {
  const pts = [];
  for (let i = 0; i <= steps; i++) {
    const a = a1 + ((a2 - a1) * i) / steps;
    pts.push([cx + Math.cos(a) * r2, cy + Math.sin(a) * r2]);
  }
  for (let i = steps; i >= 0; i--) {
    const a = a1 + ((a2 - a1) * i) / steps;
    pts.push([cx + Math.cos(a) * r1, cy + Math.sin(a) * r1]);
  }
  return poly(pts);
}

/** The band under a wavy line y(x) down to `bottom` (hills, waves, sky layers). */
export function band(yAt, bottom, x0 = 0, x1 = W, steps = 24) {
  const top = [];
  for (let i = 0; i <= steps; i++) {
    const x = x0 + ((x1 - x0) * i) / steps;
    top.push([x, yAt(x)]);
  }
  return `${curve(top)} L${pt([x1, bottom])} L${pt([x0, bottom])} Z`;
}

/** The band between two wavy lines. */
export function between(yTop, yBottom, x0 = 0, x1 = W, steps = 24) {
  const top = [], bot = [];
  for (let i = 0; i <= steps; i++) {
    const x = x0 + ((x1 - x0) * i) / steps;
    top.push([x, yTop(x)]);
    bot.push([x, yBottom(x)]);
  }
  bot.reverse();
  const b = curve(bot).replace(/^M/, ' L');
  return `${curve(top)}${b} Z`;
}

/** A design in progress: fillable regions in drawing order (later ones sit on top), and line art. */
export class Design {
  constructor(id, title, category, difficulty) {
    Object.assign(this, { id, title, category, difficulty, regions: [], lines: [], texts: [] });
  }
  /** A fillable area. Returns this for chaining. */
  r(d) {
    this.regions.push(d);
    return this;
  }
  /** A line-art detail (not fillable). */
  l(d) {
    this.lines.push(d);
    return this;
  }
  /** Text in the line art (inspirational designs). */
  t(text, x, y, size, opts = {}) {
    this.texts.push({ text, x, y, size, ...opts });
    return this;
  }
  svg() {
    const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');
    const regions = this.regions.map((d, i) => `    <path id="r${i + 1}" d="${d}"/>`).join('\n');
    const lines = this.lines.map((d) => `    <path d="${d}"/>`).join('\n');
    const texts = this.texts
      .map((t) => `    <text x="${f(t.x)}" y="${f(t.y)}" font-size="${t.size}" text-anchor="middle" font-weight="${t.weight ?? 700}" fill="#3B3A4A" stroke="none">${esc(t.text)}</text>`)
      .join('\n');
    return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" data-title="${esc(this.title)}" data-category="${this.category}" data-difficulty="${this.difficulty}">
  <g id="regions" fill="#FFFFFF" stroke="#3B3A4A" stroke-width="2.5" stroke-linejoin="round">
${regions}
  </g>
  <g id="lines" fill="none" stroke="#3B3A4A" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
${lines}
${texts}
  </g>
</svg>
`;
  }
}
