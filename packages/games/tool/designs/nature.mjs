// Flowers, a few nature scenes (filed under Landscapes), and Mandala & Patterns.
import { Design, W, H, rect, circle, ellipse, petal, blob, curve, line, poly, band, arcBand, star, heart, rng } from './shapes.mjs';

const TAU = Math.PI * 2;
const bg = (d) => d.r(rect(0, 0, W, H));

/** A flower head: petals (one or two rings) and a centre. */
function flower(d, cx, cy, size, petals, opts = {}) {
  const { rings = 1, tip = 0.4, width = 0.55, offset = 0 } = opts;
  for (let ring = rings - 1; ring >= 0; ring--) {
    const len = size * (1 - ring * 0.0) * (ring === 0 ? 1 : 1.25);
    const a0 = offset + (ring % 2 === 1 ? Math.PI / petals : 0);
    for (let i = 0; i < petals; i++) d.r(petal(cx, cy, a0 + (i * TAU) / petals, len, len * width, size * 0.15, tip));
  }
  d.r(circle(cx, cy, size * 0.32));
}

function leaf(d, x, y, a, len) {
  d.r(petal(x, y, a, len, len * 0.45, 0, 0.8));
  d.l(line([x, y], [x + Math.cos(a) * len * 0.85, y + Math.sin(a) * len * 0.85]));
}

function stem(d, x0, y0, x1, y1, bend = 20) {
  d.l(curve([[x0, y0], [(x0 + x1) / 2 + bend, (y0 + y1) / 2], [x1, y1]]));
}

export function nature() {
  const out = [];

  // 1 Daisy (simple)
  {
    const d = bg(new Design('flowers-daisy', 'Happy daisy', 'flowers', 'simple'));
    d.r(band((x) => 330 + 8 * Math.sin(x / 50), H));
    stem(d, 200, 330, 200, 215, -15);
    leaf(d, 195, 290, -2.5, 60);
    leaf(d, 203, 270, -0.5, 55);
    flower(d, 200, 160, 70, 10, { tip: 0.1, width: 0.45 });
    out.push(d);
  }
  // 2 Tulips (simple)
  {
    const d = bg(new Design('flowers-tulips', 'Three tulips', 'flowers', 'simple'));
    d.r(band((x) => 340 + 6 * Math.sin(x / 40), H));
    for (const [x, h] of [[120, 190], [200, 150], [280, 200]]) {
      stem(d, x, 340, x, h + 45, x === 200 ? 0 : 12);
      d.r(blob([[x - 32, h], [x - 18, h + 18], [x, h - 5], [x + 18, h + 18], [x + 32, h], [x + 28, h + 45], [x, h + 58], [x - 28, h + 45]], 0.8));
      leaf(d, x, 320, x < 200 ? -2.2 : -0.9, 55);
    }
    out.push(d);
  }
  // 3 Sunflower (medium)
  {
    const d = bg(new Design('flowers-sunflower', 'Sunflower', 'flowers', 'medium'));
    d.r(circle(330, 70, 40));
    stem(d, 200, 400, 200, 260, 10);
    leaf(d, 200, 340, -2.6, 75);
    leaf(d, 203, 310, -0.4, 70);
    for (let i = 0; i < 16; i++) d.r(petal(200, 170, (i * TAU) / 16 + 0.1, 95, 34, 40, 0.7));
    for (let i = 0; i < 16; i++) d.r(petal(200, 170, (i * TAU) / 16 + 0.1 + TAU / 32, 80, 28, 40, 0.7));
    d.r(circle(200, 170, 50));
    for (let i = 0; i < 8; i++) d.l(curve([[200, 170], [200 + Math.cos(i * 0.8) * 25, 170 + Math.sin(i * 0.8) * 25], [200 + Math.cos(i * 0.8 + 0.4) * 48, 170 + Math.sin(i * 0.8 + 0.4) * 48]]));
    out.push(d);
  }
  // 4 Layered bloom (medium)
  {
    const d = bg(new Design('flowers-bloom', 'Layered bloom', 'flowers', 'medium'));
    for (let ring = 0; ring < 3; ring++) {
      const n = 6 + ring * 2;
      for (let i = 0; i < n; i++) d.r(petal(200, 200, (i * TAU) / n + ring * 0.3, 150 - ring * 40, 90 - ring * 18, 10, 0.2));
    }
    d.r(circle(200, 200, 28));
    for (let i = 0; i < 8; i++) leaf(d, 200 + Math.cos(i * 0.785 + 0.39) * 170, 200 + Math.sin(i * 0.785 + 0.39) * 170, i * 0.785 + 0.39 + Math.PI / 2, 30);
    out.push(d);
  }
  // 5 Bouquet in a vase (medium)
  {
    const d = bg(new Design('flowers-vase', 'Flowers in a vase', 'flowers', 'medium'));
    d.r(rect(0, 330, W, 70));
    for (const [x, y, s, n] of [[150, 120, 38, 6], [250, 110, 40, 8], [200, 80, 36, 5], [120, 190, 30, 7], [285, 185, 32, 6]]) {
      stem(d, 200, 260, x, y, 0);
      flower(d, x, y, s, n, { tip: 0.2 });
    }
    leaf(d, 200, 250, -2.4, 50);
    leaf(d, 200, 250, -0.7, 50);
    d.r(blob([[160, 250], [240, 250], [250, 290], [235, 340], [165, 340], [150, 290]], 0.9));
    d.r(rect(155, 245, 90, 14, 6));
    out.push(d);
  }
  // 6 Mushrooms (simple)
  {
    const d = bg(new Design('nature-mushrooms', 'Mushroom family', 'landscapes', 'simple'));
    d.r(band((x) => 320 + 10 * Math.sin(x / 60), H));
    for (const [x, s] of [[130, 0.8], [220, 1.1], [305, 0.65]]) {
      d.r(rect(x - 22 * s, 250 - 40 * s, 44 * s, 80 * s + 40, 14 * s));
      d.r(blob([[x - 80 * s, 250 - 40 * s], [x - 60 * s, 250 - 100 * s], [x, 250 - 125 * s], [x + 60 * s, 250 - 100 * s], [x + 80 * s, 250 - 40 * s], [x, 250 - 30 * s]], 0.9));
      for (const [dx, dy, r] of [[-35, -75, 12], [10, -95, 14], [40, -60, 10]]) d.r(circle(x + dx * s, 250 + dy * s, r * s));
    }
    for (let i = 0; i < 9; i++) d.l(line([30 + i * 42, 335], [36 + i * 42, 318]));
    out.push(d);
  }
  // 7 Leafy branch (detailed)
  {
    const d = bg(new Design('nature-branch', 'Leafy branch', 'landscapes', 'detailed'));
    d.l(curve([[30, 360], [120, 280], [200, 210], [290, 120], [370, 40]]));
    const r = rng(7);
    for (let i = 0; i < 14; i++) {
      const t = i / 13;
      const x = 30 + t * 340, y = 360 - t * 320;
      const side = i % 2 === 0 ? -1 : 1;
      leaf(d, x, y, -0.75 + side * (1.1 + r() * 0.3), 45 + r() * 25);
    }
    for (const [x, y] of [[90, 120], [320, 300], [60, 60], [340, 220]]) flower(d, x, y, 22, 5, { tip: 0.1 });
    out.push(d);
  }
  // 8 A tree (medium)
  {
    const d = bg(new Design('nature-tree', 'Shady tree', 'landscapes', 'medium'));
    d.r(band((x) => 330 + 12 * Math.sin(x / 70), H));
    d.r(poly([[185, 340], [192, 220], [170, 180], [185, 178], [200, 205], [215, 175], [230, 180], [208, 222], [215, 340]]));
    const r = rng(8);
    const pts = [];
    for (let i = 0; i < 12; i++) {
      const a = (i * TAU) / 12;
      pts.push([200 + Math.cos(a) * (120 + r() * 25), 140 + Math.sin(a) * (95 + r() * 15)]);
    }
    d.r(blob(pts));
    for (let i = 0; i < 7; i++) d.r(circle(140 + r() * 120, 95 + r() * 90, 10));
    d.r(circle(80, 345, 18)).r(circle(320, 350, 14));
    out.push(d);
  }
  return out;
}

export function mandalas() {
  const out = [];
  const specs = [
    ['mandala-sun', 'Sun mandala', 'simple', [[8, 60, 0.4], [8, 120, 0.6]]],
    ['mandala-lotus', 'Lotus mandala', 'medium', [[8, 55, 0.6], [8, 100, 0.5], [16, 150, 0.8]]],
    ['mandala-star', 'Star mandala', 'medium', [[6, 60, 0.9], [12, 110, 0.7], [12, 160, 0.4]]],
    ['mandala-bloom', 'Blooming mandala', 'detailed', [[10, 50, 0.5], [10, 90, 0.6], [20, 130, 0.7], [20, 170, 0.5]]],
    ['mandala-waves', 'Wave mandala', 'detailed', [[12, 45, 0.3], [12, 85, 0.3], [24, 125, 0.6], [24, 165, 0.6]]],
    ['mandala-gem', 'Gem mandala', 'medium', [[6, 70, 1], [6, 120, 1], [12, 170, 0.9]]],
    ['mandala-lace', 'Lace mandala', 'detailed', [[16, 60, 0.4], [16, 100, 0.5], [32, 140, 0.6], [32, 175, 0.3]]],
    ['mandala-calm', 'Calm circles', 'simple', [[6, 70, 0.2], [12, 140, 0.3]]],
    ['mandala-kolam', 'Kolam pattern', 'detailed', [[8, 55, 0.5], [16, 95, 0.4], [16, 135, 0.8], [32, 175, 0.5]]],
    ['mandala-heart', 'Heart mandala', 'medium', [[8, 70, 0.3], [8, 130, 0.5]]],
  ];
  for (const [id, title, diff, rings] of specs) {
    const d = bg(new Design(id, title, 'mandala', diff));
    // Rings from the outside in, so inner rings sit on top.
    for (let ri = rings.length - 1; ri >= 0; ri--) {
      const [n, rad, tip] = rings[ri];
      const inner = ri === 0 ? 20 : rings[ri - 1][1] * 0.75;
      const len = rad - inner;
      const off = ri % 2 === 1 ? Math.PI / n : 0;
      if (ri === rings.length - 1) d.r(circle(200, 200, rad * 0.98));
      for (let i = 0; i < n; i++) {
        const a = off + (i * TAU) / n - Math.PI / 2;
        d.r(petal(200, 200, a, len, Math.min(len * 0.8, ((TAU * (inner + len / 2)) / n) * 0.95), inner, tip));
      }
      if (id === 'mandala-waves' || id === 'mandala-kolam') {
        for (let i = 0; i < n; i++) {
          const a = off + ((i + 0.5) * TAU) / n - Math.PI / 2;
          d.r(circle(200 + Math.cos(a) * (inner + len * 0.75), 200 + Math.sin(a) * (inner + len * 0.75), Math.max(3, len * 0.09)));
        }
      }
    }
    if (id === 'mandala-heart') for (let i = 0; i < 8; i++) {
      const a = (i * TAU) / 8 - Math.PI / 2 + Math.PI / 8;
      d.r(heart(200 + Math.cos(a) * 160, 200 + Math.sin(a) * 160, 16));
    }
    if (id === 'mandala-gem' || id === 'mandala-star') d.r(star(200, 200, 28, 6, 0.5));
    else d.r(circle(200, 200, 20));
    if (id === 'mandala-lace' || id === 'mandala-bloom') {
      for (let i = 0; i < 4; i++) {
        const [x, y] = [[30, 30], [370, 30], [30, 370], [370, 370]][i];
        d.r(circle(x, y, 18));
        for (let k = 0; k < 6; k++) d.r(petal(x, y, (k * TAU) / 6, 18, 12, 18, 0.5));
      }
    }
    if (id === 'mandala-calm') for (let i = 0; i < 3; i++) d.r(arcBand(200, 200, 150 + i * 0, 185, (i * TAU) / 3, ((i + 1) * TAU) / 3 - 0.05, 12));
    void ellipse;
    void H;
    out.push(d);
  }
  return out;
}
