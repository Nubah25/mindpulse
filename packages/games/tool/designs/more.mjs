// More designs, so every category has at least ten: Flowers (5), and two each for Animals, Stars & Space,
// Butterflies, Cozy Scenes, Ocean & Beach, Cute & Happy and Kind words. Original line art from simple shapes.
import { Design, W, H, rect, circle, ellipse, petal, blob, curve, line, poly, band, star, heart, rng } from './shapes.mjs';

const TAU = Math.PI * 2;
const bg = (d) => d.r(rect(0, 0, W, H));

/** A flower head: one ring of petals and a centre. */
function bloom(d, cx, cy, size, petals, tip = 0.3, a0 = 0) {
  for (let i = 0; i < petals; i++) d.r(petal(cx, cy, a0 + (i * TAU) / petals, size, size * 0.55, size * 0.15, tip));
  d.r(circle(cx, cy, size * 0.32));
}

function leaf(d, x, y, a, len) {
  d.r(petal(x, y, a, len, len * 0.45, 0, 0.8));
  d.l(line([x, y], [x + Math.cos(a) * len * 0.85, y + Math.sin(a) * len * 0.85]));
}

/** A simple butterfly: two wings a side, a body and feelers. */
function butterfly(d, cx, cy, s, tilt = 0) {
  const R = ([x, y]) => {
    const c = Math.cos(tilt), sn = Math.sin(tilt);
    return [cx + (x * c - y * sn) * s, cy + (x * sn + y * c) * s];
  };
  for (const side of [-1, 1]) {
    d.r(blob([[6, -4], [40, -70], [95, -80], [100, -30], [55, 0]].map(([x, y]) => R([side * x, y])), 0.8));
    d.r(blob([[6, 4], [60, 12], [80, 55], [40, 75], [15, 40]].map(([x, y]) => R([side * x, y])), 0.8));
    d.r(circle(...R([side * 62, -42]), 11 * s));
  }
  const [bx, by] = R([0, 0]);
  d.r(ellipse(bx, by, 7 * s, 48 * s, tilt));
  for (const side of [-1, 1]) d.l(curve([R([side * 3, -46]), R([side * 12, -70]), R([side * 24, -80])]));
}

/** A smiling face (eyes, cheeks and a smile). */
function smile(d, x, y, s) {
  d.r(circle(x - 20 * s, y, 6 * s)).r(circle(x + 20 * s, y, 6 * s));
  d.r(ellipse(x - 33 * s, y + 16 * s, 8 * s, 5 * s)).r(ellipse(x + 33 * s, y + 16 * s, 8 * s, 5 * s));
  d.l(curve([[x - 12 * s, y + 16 * s], [x, y + 24 * s], [x + 12 * s, y + 16 * s]]));
}

export function moreFlowers() {
  const out = [];
  // Water lily on a pond (medium)
  {
    const d = bg(new Design('flowers-lotus', 'Water lily', 'flowers', 'medium'));
    d.r(band((x) => 230 + 6 * Math.sin(x / 45), H));
    for (const [x, y, rx] of [[95, 320, 70], [320, 300, 55], [210, 365, 60]]) {
      d.r(`M${x} ${y} L${x + rx} ${y - 8} C${x + rx} ${y + 30} ${x + rx * 0.4} ${y + 38} ${x} ${y + 36} C${x - rx * 0.6} ${y + 36} ${x - rx} ${y + 20} ${x - rx} ${y} C${x - rx} ${y - 25} ${x - rx * 0.4} ${y - 34} ${x} ${y - 34} Z`);
    }
    for (let i = 0; i < 7; i++) d.r(petal(200, 250, -Math.PI / 2 + (i - 3) * 0.42, 95, 42, 0, 0.75));
    for (let i = 0; i < 5; i++) d.r(petal(200, 250, -Math.PI / 2 + (i - 2) * 0.38, 70, 34, 0, 0.75));
    d.r(ellipse(200, 250, 26, 12));
    for (const y of [270, 285]) d.l(curve([[150, y], [200, y + 6], [250, y]]));
    out.push(d);
  }
  // Two roses (simple)
  {
    const d = bg(new Design('flowers-roses', 'Two roses', 'flowers', 'simple'));
    for (const [x, y, s] of [[140, 150, 1], [265, 190, 0.85]]) {
      d.l(curve([[x, y + 60 * s], [x + 10, y + 150 * s], [x - 5, 380]]));
      leaf(d, x + 4, y + 140 * s, -0.5, 50 * s);
      leaf(d, x + 2, y + 175 * s, -2.6, 45 * s);
      d.r(blob([[x - 62 * s, y - 10 * s], [x - 40 * s, y - 55 * s], [x, y - 68 * s], [x + 42 * s, y - 55 * s], [x + 62 * s, y - 10 * s], [x + 35 * s, y + 50 * s], [x - 35 * s, y + 50 * s]], 0.9));
      d.l(curve([[x - 25 * s, y - 5 * s], [x - 10 * s, y - 30 * s], [x + 15 * s, y - 25 * s], [x + 20 * s, y], [x, y + 15 * s], [x - 15 * s, y]]));
      d.l(curve([[x - 45 * s, y + 5 * s], [x - 35 * s, y + 35 * s], [x, y + 45 * s], [x + 35 * s, y + 30 * s], [x + 48 * s, y]]));
    }
    out.push(d);
  }
  // Flower wreath (detailed)
  {
    const d = bg(new Design('flowers-wreath', 'Flower wreath', 'flowers', 'detailed'));
    const n = 12;
    for (let i = 0; i < n; i++) {
      const a = (i * TAU) / n;
      leaf(d, 200 + Math.cos(a + 0.15) * 120, 200 + Math.sin(a + 0.15) * 120, a + Math.PI / 2, 42);
    }
    for (let i = 0; i < n; i++) {
      const a = (i * TAU) / n;
      bloom(d, 200 + Math.cos(a) * 130, 200 + Math.sin(a) * 130, i % 2 ? 24 : 30, i % 3 === 0 ? 6 : 5, 0.15, a);
    }
    d.r(heart(200, 205, 40));
    out.push(d);
  }
  // Flower in a pot (simple)
  {
    const d = bg(new Design('flowers-pot', 'Flower in a pot', 'flowers', 'simple'));
    d.r(rect(0, 345, W, 55));
    d.l(curve([[200, 260], [195, 200], [200, 150]]));
    leaf(d, 198, 225, -2.5, 60);
    leaf(d, 200, 205, -0.6, 60);
    bloom(d, 200, 115, 55, 7, 0.1);
    d.r(poly([[130, 270], [270, 270], [250, 350], [150, 350]]));
    d.r(rect(120, 255, 160, 28, 8));
    out.push(d);
  }
  // Wildflower meadow (medium)
  {
    const d = bg(new Design('flowers-meadow', 'Wildflower meadow', 'flowers', 'medium'));
    d.r(band((x) => 250 + 15 * Math.sin(x / 70), H));
    d.r(band((x) => 310 + 10 * Math.sin(x / 50 + 1), H));
    const r = rng(23);
    for (const [x, y] of [[60, 200], [130, 170], [205, 205], [280, 160], [345, 195], [100, 275], [250, 270], [175, 300], [320, 290]]) {
      d.l(line([x, y + 15], [x + (r() - 0.5) * 12, y + 70]));
      bloom(d, x, y, 18 + r() * 10, 5 + Math.floor(r() * 3), 0.2, r());
    }
    for (let i = 0; i < 14; i++) d.l(line([20 + i * 27, 392], [26 + i * 27, 365]));
    out.push(d);
  }
  return out;
}

export function moreAnimals() {
  const out = [];
  // Little elephant (simple)
  {
    const d = bg(new Design('animal-elephant', 'Little elephant', 'animals', 'simple'));
    d.r(band((x) => 345 + 6 * Math.sin(x / 40), H));
    for (const x of [140, 190, 250, 300]) d.r(rect(x - 20, 290, 40, 65, 12));
    d.r(ellipse(220, 260, 120, 80));
    d.r(ellipse(110, 190, 55, 70, -0.2));
    d.r(circle(140, 200, 72));
    d.r(blob([[85, 225], [70, 280], [60, 330], [85, 335], [95, 290], [110, 245]], 0.8));
    d.r(circle(125, 185, 7));
    d.l(curve([[340, 250], [360, 270], [355, 295]]));
    out.push(d);
  }
  // Sitting fox (medium)
  {
    const d = bg(new Design('animal-fox', 'Sitting fox', 'animals', 'medium'));
    d.r(band((x) => 350 + 5 * Math.sin(x / 35), H));
    d.r(blob([[250, 340], [330, 320], [370, 250], [350, 200], [320, 260], [270, 300]], 0.9));
    d.r(blob([[330, 240], [352, 205], [365, 230], [350, 262]], 0.8));
    d.r(blob([[140, 345], [130, 260], [160, 200], [240, 200], [270, 260], [260, 345]], 0.9));
    d.r(ellipse(200, 285, 38, 55));
    d.r(poly([[135, 120], [150, 50], [190, 105]])).r(poly([[265, 120], [250, 50], [210, 105]]));
    d.r(poly([[148, 110], [153, 72], [176, 103]])).r(poly([[252, 110], [247, 72], [224, 103]]));
    d.r(blob([[125, 125], [200, 95], [275, 125], [255, 175], [200, 215], [145, 175]], 0.9));
    d.r(blob([[160, 170], [200, 160], [240, 170], [200, 212]], 0.8));
    d.r(circle(172, 145, 7)).r(circle(228, 145, 7));
    d.r(ellipse(200, 195, 10, 7));
    out.push(d);
  }
  return out;
}

export function moreSpace() {
  const out = [];
  // Telescope on a hill (simple)
  {
    const d = bg(new Design('space-telescope', 'Looking at the stars', 'space', 'simple'));
    d.r(band((x) => 320 - 40 * Math.sin((x / W) * Math.PI), H));
    d.l(line([200, 290], [160, 345])).l(line([200, 290], [240, 345])).l(line([200, 290], [200, 340]));
    d.r(poly([[150, 270], [290, 175], [305, 200], [165, 295]]));
    d.r(rect(290, 165, 30, 45, 6));
    d.r(circle(200, 285, 12));
    for (const [x, y, s] of [[70, 70, 20], [150, 120, 14], [250, 60, 18], [340, 110, 14], [60, 180, 12]]) d.r(star(x, y, s));
    d.r(circle(345, 50, 26));
    out.push(d);
  }
  // Planet parade (medium)
  {
    const d = bg(new Design('space-planets', 'Planet parade', 'space', 'medium'));
    d.r(circle(90, 110, 55));
    for (const [x, y, r] of [[70, 95, 10], [105, 130, 8], [110, 85, 6]]) d.r(circle(x, y, r));
    d.r(ellipse(290, 150, 95, 22, -0.25));
    d.r(circle(290, 150, 48));
    d.l(curve([[248, 140], [290, 150], [335, 138]]));
    d.r(circle(140, 290, 70));
    for (const y of [265, 290, 315]) d.l(curve([[75 + Math.abs(y - 290) * 0.4, y], [140, y + 8], [205 - Math.abs(y - 290) * 0.4, y]]));
    d.r(circle(305, 310, 35));
    for (const [x, y, s] of [[210, 60, 12], [360, 60, 10], [40, 220, 10], [240, 220, 9], [370, 230, 11], [230, 370, 10]]) d.r(star(x, y, s));
    out.push(d);
  }
  return out;
}

export function moreButterflies() {
  const out = [];
  // Butterfly on a flower (medium)
  {
    const d = bg(new Design('butterfly-on-flower', 'Butterfly on a flower', 'butterflies', 'medium'));
    d.l(curve([[200, 400], [195, 330], [200, 280]]));
    leaf(d, 198, 350, -2.5, 55);
    leaf(d, 200, 330, -0.6, 55);
    bloom(d, 200, 255, 45, 8, 0.15);
    butterfly(d, 200, 120, 1.05);
    out.push(d);
  }
  // Three little butterflies (simple)
  {
    const d = bg(new Design('butterfly-trio', 'Three little butterflies', 'butterflies', 'simple'));
    butterfly(d, 110, 120, 0.7, -0.3);
    butterfly(d, 290, 170, 0.75, 0.25);
    butterfly(d, 170, 300, 0.7, 0.1);
    for (const [x, y] of [[250, 300], [330, 330], [60, 260]]) d.l(curve([[x, y], [x + 10, y - 8], [x + 20, y], [x + 30, y - 8]]));
    out.push(d);
  }
  return out;
}

export function moreCozy() {
  const out = [];
  // Plants on the windowsill (medium)
  {
    const d = bg(new Design('cozy-windowsill', 'Plants on the windowsill', 'cozy', 'medium'));
    d.r(rect(60, 40, 280, 250, 10));
    d.r(rect(78, 58, 115, 105, 4)).r(rect(207, 58, 115, 105, 4)).r(rect(78, 177, 115, 95, 4)).r(rect(207, 177, 115, 95, 4));
    d.r(rect(30, 290, 340, 26, 6));
    for (const [x, kind] of [[110, 0], [200, 1], [290, 2]]) {
      d.r(poly([[x - 30, 245], [x + 30, 245], [x + 22, 290], [x - 22, 290]]));
      if (kind === 0) for (const a of [-2.2, -1.6, -1.0]) leaf(d, x, 245, a, 55);
      else if (kind === 1) {
        d.r(blob([[x - 18, 245], [x - 22, 190], [x, 165], [x + 22, 190], [x + 18, 245]], 0.8));
        d.l(line([x, 175], [x, 240]));
      } else for (const a of [-2.6, -2.0, -1.2, -0.6]) leaf(d, x, 245, a, 40);
    }
    out.push(d);
  }
  // Teapot and cups (simple)
  {
    const d = bg(new Design('cozy-teapot', 'Teapot and cups', 'cozy', 'simple'));
    d.r(rect(0, 320, W, 80));
    d.r(blob([[110, 310], [85, 250], [110, 190], [200, 175], [290, 190], [315, 250], [290, 310]], 0.9));
    d.r(blob([[285, 225], [355, 180], [365, 195], [305, 260]], 0.8));
    d.r(blob([[112, 220], [60, 215], [55, 275], [100, 280], [95, 260], [75, 255], [78, 235], [110, 240]], 0.7));
    d.r(ellipse(200, 180, 55, 14));
    d.r(circle(200, 160, 14));
    d.r(heart(200, 250, 24));
    for (const x of [50, 350]) {
      d.r(poly([[x - 28, 330], [x + 28, 330], [x + 20, 375], [x - 20, 375]]));
      d.r(ellipse(x, 380, 40, 9));
    }
    out.push(d);
  }
  return out;
}

export function moreOcean() {
  const out = [];
  // Starfish on the sand (simple)
  {
    const d = bg(new Design('ocean-starfish', 'Starfish on the sand', 'ocean', 'simple'));
    d.r(band((x) => 120 + 12 * Math.sin(x / 50), H));
    d.r(band((x) => 95 + 10 * Math.sin(x / 40 + 2), 140));
    d.r(star(150, 240, 80, 5, 0.45, -Math.PI / 2 + 0.2));
    for (const [x, y] of [[150, 215], [130, 245], [170, 250], [150, 270]]) d.r(circle(x, y, 6));
    d.r(star(310, 320, 45, 5, 0.45, -Math.PI / 2 - 0.3));
    d.r(blob([[280, 200], [300, 165], [335, 160], [355, 190], [320, 215]], 0.9));
    for (let i = 0; i < 4; i++) d.l(line([300 + i * 2, 205], [295 + i * 15, 170]));
    out.push(d);
  }
  // Jellyfish (medium)
  {
    const d = bg(new Design('ocean-jellyfish', 'Floating jellyfish', 'ocean', 'medium'));
    for (const [x, y, s] of [[140, 130, 1], [290, 210, 0.75]]) {
      d.r(`M${x - 70 * s} ${y} C${x - 70 * s} ${y - 80 * s} ${x + 70 * s} ${y - 80 * s} ${x + 70 * s} ${y} C${x + 50 * s} ${y + 12 * s} ${x + 25 * s} ${y - 4 * s} ${x} ${y + 10 * s} C${x - 25 * s} ${y - 4 * s} ${x - 50 * s} ${y + 12 * s} ${x - 70 * s} ${y} Z`);
      smile(d, x, y - 25 * s, 0.7 * s);
      for (let i = 0; i < 5; i++) {
        const tx = x - 48 * s + i * 24 * s;
        d.l(curve([[tx, y + 6 * s], [tx + 10 * s, y + 50 * s], [tx - 8 * s, y + 95 * s], [tx + 6 * s, y + 140 * s]]));
      }
    }
    for (const [x, y, r] of [[60, 300, 12], [80, 340, 8], [350, 80, 10], [330, 50, 6], [210, 360, 9]]) d.r(circle(x, y, r));
    out.push(d);
  }
  return out;
}

export function moreHappy() {
  const out = [];
  // Smiling cloud (simple)
  {
    const d = bg(new Design('happy-cloud', 'Smiling cloud', 'happy', 'simple'));
    d.r(blob([[70, 210], [80, 150], [140, 120], [200, 95], [270, 115], [325, 150], [335, 210], [200, 230]], 0.9));
    smile(d, 200, 165, 1.1);
    for (const [x, y] of [[110, 280], [170, 310], [230, 290], [290, 320], [150, 360], [260, 365]]) {
      d.r(`M${x} ${y - 22} C${x + 6} ${y - 10} ${x + 14} ${y} ${x + 14} ${y + 8} C${x + 14} ${y + 16} ${x + 8} ${y + 22} ${x} ${y + 22} C${x - 8} ${y + 22} ${x - 14} ${y + 16} ${x - 14} ${y + 8} C${x - 14} ${y} ${x - 6} ${y - 10} ${x} ${y - 22} Z`);
    }
    out.push(d);
  }
  // Donuts (simple)
  {
    const d = bg(new Design('happy-donuts', 'Sprinkle donuts', 'happy', 'simple'));
    const r = rng(41);
    for (const [x, y, s] of [[130, 140, 1], [270, 260, 1.1], [100, 310, 0.7]]) {
      d.r(circle(x, y, 75 * s));
      d.r(blob([[x - 70 * s, y - 5 * s], [x - 50 * s, y - 55 * s], [x, y - 70 * s], [x + 50 * s, y - 55 * s], [x + 70 * s, y - 5 * s], [x + 55 * s, y + 35 * s], [x + 20 * s, y + 45 * s], [x - 20 * s, y + 55 * s], [x - 60 * s, y + 35 * s]], 0.9));
      d.r(circle(x, y, 22 * s));
      for (let i = 0; i < 7; i++) {
        const a = r() * TAU, rr = (35 + r() * 20) * s;
        const px = x + Math.cos(a) * rr, py = y + Math.sin(a) * rr * 0.8;
        d.l(line([px, py], [px + 8 * s, py + 4 * s]));
      }
    }
    out.push(d);
  }
  return out;
}

export function moreWords() {
  const out = [];
  const phrases = [
    ['words-keep-going', 'Keep going', ['Keep', 'going'], 'medium'],
    ['words-proud', 'Proud of you', ['Proud of', 'you'], 'simple'],
  ];
  phrases.forEach(([id, title, lines, diff], k) => {
    const d = bg(new Design(id, title, 'inspirational', diff));
    if (k === 0) {
      d.r(blob([[40, 200], [80, 110], [200, 80], [320, 110], [360, 200], [320, 290], [200, 320], [80, 290]], 0.9));
      for (let i = 0; i < 8; i++) {
        const a = (i * TAU) / 8 + 0.4;
        d.r(petal(200 + Math.cos(a) * 165, 200 + Math.sin(a) * 165, a + Math.PI / 2, 36, 18, 0, 0.8));
      }
    } else {
      d.r(rect(45, 115, 310, 170, 40));
      for (const [x, y] of [[40, 50], [360, 50], [40, 350], [360, 350], [200, 40], [200, 360]]) d.r(star(x, y, 22));
    }
    d.r(rect(85, 150, 230, 100, 18));
    lines.forEach((t, i) => d.t(t, 200, 192 + i * 40, 34));
    out.push(d);
  });
  return out;
}

void heart;
