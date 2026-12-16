// Peaceful Landscapes, Cute Animals, Stars & Space, Butterflies.
import { Design, W, H, rect, circle, ellipse, petal, blob, curve, line, poly, band, between, arcBand, star, rng } from './shapes.mjs';

const TAU = Math.PI * 2;
const bg = (d) => d.r(rect(0, 0, W, H));
const sun = (d, x, y, r, rays = 0) => {
  if (rays) for (let i = 0; i < rays; i++) d.r(petal(x, y, (i * TAU) / rays, r * 0.6, r * 0.35, r * 1.15, 1));
  d.r(circle(x, y, r));
};
const cloud = (d, x, y, s) => d.r(blob([[x - 50 * s, y + 10 * s], [x - 40 * s, y - 15 * s], [x - 10 * s, y - 25 * s], [x + 20 * s, y - 28 * s], [x + 48 * s, y - 8 * s], [x + 52 * s, y + 12 * s]], 0.8));
const pine = (d, x, base, h) => {
  d.r(rect(x - 6, base - 14, 12, 18));
  d.r(poly([[x, base - h], [x + h * 0.32, base - 12], [x - h * 0.32, base - 12]]));
};

export function landscapes() {
  const out = [];
  {
    const d = bg(new Design('land-hills', 'Rolling hills', 'landscapes', 'simple'));
    sun(d, 300, 90, 40);
    cloud(d, 110, 90, 1);
    d.r(band((x) => 230 + 30 * Math.sin(x / 70), H));
    d.r(band((x) => 285 + 25 * Math.sin(x / 55 + 2), H));
    d.r(band((x) => 340 + 15 * Math.sin(x / 45 + 1), H));
    out.push(d);
  }
  {
    const d = bg(new Design('land-mountain-lake', 'Mountain lake', 'landscapes', 'medium'));
    sun(d, 90, 80, 30);
    cloud(d, 290, 70, 0.8);
    d.r(poly([[0, 250], [90, 120], [150, 200], [230, 90], [330, 210], [400, 150], [400, 260], [0, 260]]));
    d.r(poly([[210, 116], [230, 90], [252, 120], [240, 128], [230, 118], [220, 130]]));
    d.r(poly([[75, 142], [90, 120], [106, 145], [92, 150]]));
    d.r(band((x) => 255 + 4 * Math.sin(x / 30), H));
    for (let i = 0; i < 4; i++) d.l(curve([[60 + i * 80, 300 + i * 18], [90 + i * 80, 296 + i * 18], [120 + i * 80, 300 + i * 18]]));
    for (const x of [30, 360, 330]) pine(d, x, 262, 70);
    out.push(d);
  }
  {
    const d = bg(new Design('land-sunset-sea', 'Sunset over the sea', 'landscapes', 'simple'));
    for (let i = 0; i < 4; i++) d.r(between((x) => i * 50 + 5 * Math.sin(x / 60 + i), (x) => (i + 1) * 50 + 5 * Math.sin(x / 60 + i + 1)));
    d.r(arcBand(200, 240, 0.1, 70, Math.PI, TAU, 16));
    d.r(band((x) => 240 + 6 * Math.sin(x / 40), H));
    d.r(band((x) => 300 + 8 * Math.sin(x / 35 + 1), H));
    d.r(band((x) => 355 + 8 * Math.sin(x / 30 + 2), H));
    out.push(d);
  }
  {
    const d = bg(new Design('land-forest', 'Quiet forest', 'landscapes', 'medium'));
    sun(d, 330, 70, 32);
    d.r(band((x) => 260 + 20 * Math.sin(x / 80), H));
    const r = rng(4);
    for (let i = 0; i < 9; i++) pine(d, 25 + i * 44 + r() * 10, 300 + r() * 40, 110 + r() * 60);
    d.r(band((x) => 345 + 10 * Math.sin(x / 50), H));
    out.push(d);
  }
  {
    const d = bg(new Design('land-rice-fields', 'Green rice fields', 'landscapes', 'detailed'));
    sun(d, 80, 70, 30, 10);
    cloud(d, 280, 60, 0.9);
    for (let i = 0; i < 7; i++) d.r(between((x) => 150 + i * 36 + 10 * Math.sin(x / 70 + i), (x) => 186 + i * 36 + 10 * Math.sin(x / 70 + i + 0.6)));
    for (let i = 0; i < 7; i++) for (let k = 0; k < 10; k++) d.l(line([20 + k * 40, 170 + i * 36], [24 + k * 40, 160 + i * 36]));
    d.r(poly([[300, 150], [345, 115], [390, 150]])).r(rect(310, 150, 70, 35));
    d.r(rect(335, 160, 20, 25));
    out.push(d);
  }
  {
    const d = bg(new Design('land-countryside', 'Little house in the country', 'landscapes', 'medium'));
    sun(d, 330, 70, 30, 12);
    cloud(d, 100, 70, 0.9);
    d.r(band((x) => 240 + 20 * Math.sin(x / 90), H));
    d.r(poly([[180, 400], [215, 270], [235, 270], [260, 400]]));
    d.r(rect(150, 190, 110, 85)).r(poly([[140, 195], [205, 135], [270, 195]]));
    d.r(rect(190, 225, 30, 50)).r(rect(160, 210, 22, 22)).r(rect(230, 210, 22, 22));
    d.r(rect(235, 140, 16, 35));
    for (const x of [60, 340]) {
      d.r(rect(x - 6, 230, 12, 50));
      d.r(circle(x, 215, 32));
    }
    out.push(d);
  }
  {
    const d = bg(new Design('land-night-village', 'Night village', 'landscapes', 'medium'));
    d.r(circle(320, 80, 34));
    d.r(circle(336, 70, 30));
    for (const [x, y, s] of [[60, 60, 10], [140, 40, 7], [220, 90, 8], [100, 130, 6], [260, 40, 6]]) d.r(star(x, y, s));
    d.r(band((x) => 250 + 15 * Math.sin(x / 80), H));
    for (const [x, w, h] of [[40, 70, 70], [130, 80, 90], [230, 70, 65], [310, 70, 80]]) {
      d.r(rect(x, 300 - h, w, h + 20));
      d.r(poly([[x - 8, 302 - h], [x + w / 2, 260 - h], [x + w + 8, 302 - h]]));
      d.r(rect(x + w / 2 - 10, 300 - h / 2, 20, 20));
    }
    out.push(d);
  }
  {
    const d = bg(new Design('land-desert', 'Desert dunes', 'landscapes', 'simple'));
    sun(d, 290, 100, 45);
    d.r(band((x) => 230 + 30 * Math.sin(x / 90 + 1), H));
    d.r(band((x) => 290 + 25 * Math.sin(x / 70 + 3), H));
    d.r(band((x) => 345 + 15 * Math.sin(x / 50), H));
    d.r(blob([[95, 300], [95, 200], [110, 185], [125, 200], [125, 300]], 0.6));
    d.r(blob([[95, 250], [70, 250], [65, 215], [78, 210], [82, 235], [95, 235]], 0.5));
    out.push(d);
  }
  return out;
}

/** A cute face: eyes, cheeks and a smile, drawn as line art (cheeks are fillable). */
function face(d, x, y, s) {
  d.r(circle(x - 22 * s, y, 7 * s)).r(circle(x + 22 * s, y, 7 * s));
  d.r(ellipse(x - 36 * s, y + 18 * s, 9 * s, 6 * s)).r(ellipse(x + 36 * s, y + 18 * s, 9 * s, 6 * s));
  d.l(curve([[x - 10 * s, y + 18 * s], [x, y + 25 * s], [x + 10 * s, y + 18 * s]]));
}

export function animals() {
  const out = [];
  {
    const d = bg(new Design('animal-cat', 'Sleepy cat', 'animals', 'simple'));
    d.r(ellipse(200, 300, 120, 70));
    d.r(poly([[120, 150], [135, 70], [180, 125]])).r(poly([[280, 150], [265, 70], [220, 125]]));
    d.r(circle(200, 180, 85));
    d.r(poly([[135, 135], [140, 95], [165, 128]])).r(poly([[265, 135], [260, 95], [235, 128]]));
    face(d, 200, 175, 1.1);
    for (const s of [-1, 1]) for (const k of [0, 12]) d.l(line([200 + s * 50, 195 + k], [200 + s * 95, 188 + k * 1.5]));
    d.r(blob([[300, 330], [350, 310], [370, 270], [360, 250], [340, 290], [300, 310]], 0.8));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-bunny', 'Bunny', 'animals', 'simple'));
    d.r(band((x) => 345 + 8 * Math.sin(x / 40), H));
    d.r(ellipse(170, 90, 22, 70, -0.15)).r(ellipse(230, 90, 22, 70, 0.15));
    d.r(ellipse(170, 95, 10, 50, -0.15)).r(ellipse(230, 95, 10, 50, 0.15));
    d.r(ellipse(200, 290, 85, 70));
    d.r(circle(200, 190, 70));
    face(d, 200, 185, 0.9);
    d.r(circle(275, 320, 20));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-bear', 'Teddy bear', 'animals', 'medium'));
    d.r(ellipse(200, 300, 95, 85));
    d.r(ellipse(200, 310, 55, 50));
    for (const s of [-1, 1]) {
      d.r(ellipse(200 + s * 95, 280, 28, 45, s * 0.5));
      d.r(ellipse(200 + s * 60, 370, 35, 25));
      d.r(circle(200 + s * 60, 372, 13));
      d.r(circle(200 + s * 65, 90, 32)).r(circle(200 + s * 65, 90, 16));
    }
    d.r(circle(200, 160, 85));
    d.r(ellipse(200, 190, 35, 26));
    d.r(ellipse(200, 178, 12, 8));
    face(d, 200, 150, 1);
    out.push(d);
  }
  {
    const d = bg(new Design('animal-owl', 'Wise owl', 'animals', 'medium'));
    d.r(rect(40, 330, 320, 22, 10));
    d.r(blob([[120, 330], [110, 200], [140, 110], [200, 95], [260, 110], [290, 200], [280, 330]], 0.9));
    d.r(ellipse(200, 260, 55, 65));
    for (let i = 0; i < 3; i++) for (let k = 0; k < 3 - (i === 2 ? 1 : 0); k++) d.l(curve([[175 + k * 22 + i * 10, 232 + i * 24], [182 + k * 22 + i * 10, 240 + i * 24], [189 + k * 22 + i * 10, 232 + i * 24]]));
    for (const s of [-1, 1]) {
      d.r(circle(200 + s * 38, 160, 34)).r(circle(200 + s * 38, 160, 14));
      d.r(blob([[200 + s * 85, 180], [200 + s * 110, 240], [200 + s * 85, 310], [200 + s * 72, 250]], 0.8));
      d.r(poly([[200 + s * 50, 112], [200 + s * 72, 80], [200 + s * 78, 125]]));
    }
    d.r(poly([[190, 185], [210, 185], [200, 205]]));
    for (const x of [175, 225]) d.r(ellipse(x, 333, 12, 7));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-fish', 'Happy fish', 'animals', 'simple'));
    d.r(poly([[300, 200], [370, 140], [360, 200], [370, 260]]));
    d.r(ellipse(200, 200, 120, 80));
    d.r(petal(190, 130, -1.9, 50, 40, 0, 0.3));
    d.r(petal(190, 270, 1.9, 45, 35, 0, 0.3));
    for (const x of [200, 240]) d.l(curve([[x, 135], [x - 18, 200], [x, 265]]));
    d.r(circle(130, 185, 16)).r(circle(130, 185, 6));
    d.l(curve([[95, 215], [108, 225], [122, 218]]));
    for (const [x, y, r] of [[60, 80, 12], [40, 130, 8], [75, 40, 6]]) d.r(circle(x, y, r));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-chick', 'Little chick', 'animals', 'simple'));
    d.r(band((x) => 330 + 6 * Math.sin(x / 50), H));
    d.r(circle(200, 230, 100));
    d.r(petal(120, 230, 2.6, 50, 40, 0, 0.5)).r(petal(280, 230, 0.55, 50, 40, 0, 0.5));
    d.r(poly([[185, 200], [215, 200], [200, 222]]));
    d.r(circle(165, 180, 9)).r(circle(235, 180, 9));
    d.r(petal(200, 132, -1.57, 30, 14, 0, 0.6)).r(petal(200, 132, -1.2, 26, 12, 0, 0.6));
    for (const x of [170, 230]) d.r(poly([[x - 15, 340], [x, 325], [x + 15, 340], [x, 334]]));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-penguin', 'Penguin', 'animals', 'medium'));
    d.r(band((x) => 340 + 5 * Math.sin(x / 30), H));
    d.r(ellipse(200, 220, 95, 130));
    d.r(ellipse(200, 245, 65, 100));
    d.r(ellipse(200, 140, 50, 40));
    for (const s of [-1, 1]) {
      d.r(petal(200 + s * 88, 200, Math.PI / 2 + s * -0.35, 100, 40, 0, 0.6));
      d.r(ellipse(200 + s * 35, 350, 30, 12));
      d.r(circle(200 + s * 20, 135, 8));
    }
    d.r(poly([[188, 155], [212, 155], [200, 172]]));
    d.r(rect(140, 100, 120, 16, 8)).r(circle(200, 90, 12));
    out.push(d);
  }
  {
    const d = bg(new Design('animal-turtle', 'Slow turtle', 'animals', 'detailed'));
    d.r(band((x) => 330 + 6 * Math.sin(x / 50), H));
    d.r(circle(320, 230, 38));
    d.r(circle(306, 222, 6));
    d.l(curve([[320, 245], [332, 250], [342, 242]]));
    for (const x of [130, 250]) d.r(ellipse(x, 300, 26, 32));
    d.r(petal(80, 280, Math.PI, 40, 18, 0, 0.8));
    d.r(arcBand(190, 280, 0.1, 120, Math.PI, TAU, 16));
    const hexes = [[190, 220], [150, 240], [230, 240], [110, 265], [270, 265], [190, 260], [150, 275], [230, 275]];
    for (const [x, y] of hexes) {
      const pts = [];
      for (let i = 0; i < 6; i++) pts.push([x + Math.cos((i * TAU) / 6) * 18, y + Math.sin((i * TAU) / 6) * 15]);
      d.r(poly(pts));
    }
    d.r(rect(70, 272, 240, 14, 7));
    out.push(d);
  }
  return out;
}

export function space() {
  const out = [];
  const stars = (d, seed, n, avoid = () => false) => {
    const r = rng(seed);
    for (let i = 0; i < n; i++) {
      const x = 20 + r() * 360, y = 20 + r() * 360;
      if (avoid(x, y)) continue;
      d.r(star(x, y, 6 + r() * 6, 4 + Math.floor(r() * 2), 0.45));
    }
  };
  {
    const d = bg(new Design('space-planet', 'Ringed planet', 'space', 'simple'));
    stars(d, 1, 10, (x, y) => Math.hypot(x - 200, y - 200) < 170);
    d.r(ellipse(200, 205, 175, 40, -0.2));
    d.r(ellipse(200, 205, 125, 22, -0.2));
    d.r(circle(200, 195, 95));
    d.r(between((x) => 160 + 10 * Math.sin(x / 20), (x) => 185 + 10 * Math.sin(x / 20), 115, 285, 12));
    out.push(d);
  }
  {
    const d = bg(new Design('space-moon', 'Moon and stars', 'space', 'simple'));
    d.r(circle(190, 190, 120));
    d.r(circle(250, 160, 105));
    for (const [x, y, r] of [[110, 230, 16], [150, 290, 10], [95, 170, 9]]) d.r(circle(x, y, r));
    for (const [x, y, s] of [[320, 300, 22], [350, 60, 14], [60, 60, 12], [300, 370, 10], [60, 340, 15]]) d.r(star(x, y, s));
    out.push(d);
  }
  {
    const d = bg(new Design('space-rocket', 'Little rocket', 'space', 'medium'));
    stars(d, 3, 9, (x) => x > 110 && x < 290);
    d.r(blob([[200, 50], [240, 110], [245, 270], [155, 270], [160, 110]], 0.7));
    d.r(circle(200, 150, 26)).r(circle(200, 150, 16));
    for (const s of [-1, 1]) d.r(poly([[200 + s * 44, 210], [200 + s * 85, 300], [200 + s * 45, 280]]));
    d.r(rect(165, 265, 70, 18, 6));
    d.r(petal(200, 285, Math.PI / 2, 80, 55, 0, 0.9)).r(petal(200, 285, Math.PI / 2, 50, 30, 0, 0.9));
    d.r(rect(176, 210, 48, 12, 6));
    out.push(d);
  }
  {
    const d = bg(new Design('space-system', 'Our solar system', 'space', 'detailed'));
    d.r(circle(0, 200, 85));
    for (let i = 0; i < 6; i++) d.l(curve([[85 + i * 50, 30], [100 + i * 50, 200], [85 + i * 50, 370]]));
    const ps = [[115, 120, 10], [160, 260, 14], [210, 150, 15], [260, 280, 11], [305, 110, 30], [360, 250, 24]];
    for (const [x, y, r] of ps) d.r(circle(x, y, r));
    d.r(ellipse(305, 110, 46, 9, -0.3));
    stars(d, 9, 14, (x, y) => ps.some(([px, py, pr]) => Math.hypot(x - px, y - py) < pr + 18) || x < 100);
    out.push(d);
  }
  {
    const d = bg(new Design('space-ufo', 'Friendly visitor', 'space', 'simple'));
    stars(d, 5, 8, (x, y) => y > 120 && y < 330);
    d.r(poly([[160, 245], [240, 245], [300, 380], [100, 380]]));
    d.r(arcBand(200, 200, 0.1, 55, Math.PI, TAU, 14));
    d.r(ellipse(200, 215, 130, 35));
    for (const x of [130, 175, 225, 270]) d.r(circle(x, 215, 9));
    out.push(d);
  }
  {
    const d = bg(new Design('space-galaxy', 'Swirling galaxy', 'space', 'medium'));
    for (let arm = 0; arm < 4; arm++) {
      for (let k = 0; k < 5; k++) {
        const a = (arm * TAU) / 4 + k * 0.55;
        const r1 = 30 + k * 32;
        d.r(arcBand(200, 200, r1, r1 + 26, a, a + 0.9, 8));
      }
    }
    d.r(circle(200, 200, 30));
    stars(d, 6, 10, (x, y) => Math.hypot(x - 200, y - 200) < 200);
    out.push(d);
  }
  {
    const d = bg(new Design('space-comet', 'Shooting star', 'space', 'simple'));
    d.r(petal(270, 130, Math.PI * 0.78, 300, 70, 0, 0.9));
    d.r(petal(270, 130, Math.PI * 0.78, 220, 34, 0, 0.9));
    d.r(star(270, 130, 50, 5, 0.5));
    stars(d, 8, 8, (x, y) => Math.hypot(x - 180, y - 220) < 150);
    out.push(d);
  }
  {
    const d = bg(new Design('space-constellation', 'Starry night', 'space', 'medium'));
    const pts = [[70, 90], [140, 60], [200, 110], [270, 80], [330, 140], [250, 200], [300, 280], [180, 300], [100, 250]];
    for (let i = 0; i < pts.length - 1; i++) d.l(line(pts[i], pts[i + 1]));
    for (const [x, y] of pts) d.r(star(x, y, 16, 5, 0.45));
    d.r(circle(80, 350, 30)).r(circle(92, 344, 26));
    out.push(d);
  }
  return out;
}

export function butterflies() {
  const out = [];
  const shapes = [
    ['butterfly-classic', 'Classic butterfly', 'simple', 0, 0],
    ['butterfly-round', 'Round-wing butterfly', 'simple', 1, 0],
    ['butterfly-swallow', 'Swallowtail', 'medium', 2, 6],
    ['butterfly-dotty', 'Dotty butterfly', 'medium', 0, 8],
    ['butterfly-garden', 'Butterfly in the garden', 'medium', 1, 4],
    ['butterfly-lace', 'Lace wings', 'detailed', 2, 14],
    ['butterfly-pair', 'Two butterflies', 'medium', 3, 2],
    ['butterfly-moth', 'Gentle moth', 'detailed', 4, 12],
  ];
  for (const [id, title, diff, kind, spots] of shapes) {
    const d = bg(new Design(id, title, 'butterflies', diff));
    const one = (cx, cy, s) => {
      for (const side of [-1, 1]) {
        const X = (x) => cx + side * x * s, Y = (y) => cy + y * s;
        const up = kind === 1 ? [[8, -5], [50, -95], [130, -110], [150, -40], [100, 0]] : kind === 4 ? [[8, -5], [80, -80], [150, -70], [140, -10], [60, 5]] : [[8, -5], [40, -110], [140, -130], [150, -60], [90, -5]];
        const low = kind === 2 ? [[8, 5], [70, 20], [110, 80], [70, 150], [55, 100], [20, 70]] : kind === 1 ? [[8, 5], [90, 20], [110, 80], [40, 100]] : [[8, 5], [80, 15], [115, 70], [70, 110], [25, 70]];
        d.r(blob(up.map(([x, y]) => [X(x), Y(y)]), 0.8));
        d.r(blob(low.map(([x, y]) => [X(x), Y(y)]), 0.8));
        d.r(blob([[X(40), Y(-30)], [X(70), Y(-80)], [X(115), Y(-85)], [X(100), Y(-35)]], 0.8));
        for (let i = 0; i < spots / 2; i++) {
          const a = i / Math.max(1, spots / 2 - 1);
          d.r(circle(X(60 + a * 70), Y(i % 2 ? 40 + a * 20 : -100 + a * 50), (6 + (i % 3) * 3) * s));
        }
      }
      d.r(ellipse(cx, cy, 9 * s, 70 * s));
      d.r(circle(cx, cy - 75 * s, 12 * s));
      for (const side of [-1, 1]) d.l(curve([[cx + side * 4 * s, cy - 84 * s], [cx + side * 15 * s, cy - 115 * s], [cx + side * 30 * s, cy - 125 * s]]));
    };
    if (kind === 3) {
      one(130, 160, 0.6);
      one(280, 270, 0.55);
    } else if (id === 'butterfly-garden') {
      d.r(band((x) => 345 + 8 * Math.sin(x / 40), H));
      for (const x of [60, 340]) {
        for (let i = 0; i < 6; i++) d.r(petal(x, 330, (i * TAU) / 6, 24, 16, 6, 0.2));
        d.r(circle(x, 330, 8));
      }
      one(200, 190, 0.95);
    } else one(200, 215, 1.15);
    out.push(d);
  }
  return out;
}

void ellipse;
void line;
void star;
void W;
