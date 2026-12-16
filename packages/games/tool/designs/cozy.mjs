// Cozy Scenes, Ocean & Beach, Cute & Happy Designs, Inspirational Designs.
import { Design, W, H, rect, circle, ellipse, petal, blob, curve, line, poly, band, between, arcBand, star, heart, rng } from './shapes.mjs';

const TAU = Math.PI * 2;
const bg = (d) => d.r(rect(0, 0, W, H));
const steam = (d, x, y) => {
  for (const dx of [-18, 0, 18]) d.l(curve([[x + dx, y], [x + dx + 8, y - 20], [x + dx - 6, y - 40], [x + dx + 4, y - 60]]));
};

export function cozy() {
  const out = [];
  {
    const d = bg(new Design('cozy-tea', 'Cup of tea', 'cozy', 'simple'));
    d.r(ellipse(200, 320, 150, 28));
    d.r(blob([[115, 200], [285, 200], [270, 300], [130, 300]], 0.4));
    d.r(ellipse(200, 200, 85, 16));
    d.r(blob([[280, 225], [325, 225], [325, 265], [272, 280], [276, 262], [305, 255], [305, 238], [280, 240]], 0.5));
    d.r(heart(200, 250, 22));
    steam(d, 200, 175);
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-window', 'Rainy window', 'cozy', 'medium'));
    d.r(rect(70, 50, 260, 260, 10));
    for (const [x, y] of [[85, 65], [205, 65], [85, 185], [205, 185]]) d.r(rect(x, y, 110, 110));
    const r = rng(2);
    for (let i = 0; i < 14; i++) {
      const x = 95 + r() * 220, y = 75 + r() * 210;
      d.l(line([x, y], [x - 4, y + 12]));
    }
    d.r(rect(50, 310, 300, 22, 6));
    d.r(blob([[160, 310], [240, 310], [232, 360], [168, 360]], 0.4));
    for (let i = 0; i < 5; i++) d.r(petal(200, 310, -Math.PI / 2 + (i - 2) * 0.45, 55, 24, 0, 0.6));
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-candle', 'Candle and book', 'cozy', 'simple'));
    d.r(rect(40, 310, 320, 30, 6));
    d.r(rect(70, 270, 170, 40, 6)).r(rect(85, 235, 150, 35, 6));
    d.l(line([80, 290], [230, 290])).l(line([95, 252], [225, 252]));
    d.r(rect(270, 190, 55, 120, 8));
    d.r(petal(297, 190, -Math.PI / 2, 55, 30, 4, 0.9)).r(petal(297, 190, -Math.PI / 2, 35, 15, 4, 0.9));
    d.r(ellipse(297, 312, 45, 10));
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-armchair', 'Reading corner', 'cozy', 'medium'));
    d.r(rect(0, 330, W, 70));
    d.r(rect(70, 150, 200, 130, 30));
    d.r(rect(50, 220, 50, 90, 18)).r(rect(240, 220, 50, 90, 18));
    d.r(rect(95, 250, 150, 50, 12));
    d.r(rect(70, 300, 14, 30)).r(rect(256, 300, 14, 30));
    d.r(ellipse(170, 205, 40, 28));
    d.r(rect(320, 140, 8, 190)).r(poly([[290, 140], [358, 140], [345, 90], [303, 90]]));
    d.r(ellipse(324, 330, 30, 8));
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-bookshelf', 'Bookshelf', 'cozy', 'detailed'));
    d.r(rect(50, 40, 300, 330, 6));
    const r = rng(5);
    for (let s = 0; s < 4; s++) {
      const y = 60 + s * 78;
      d.r(rect(62, y, 276, 70));
      let x = 70;
      while (x < 320) {
        const w = 14 + Math.floor(r() * 16), h = 40 + Math.floor(r() * 24);
        if (x + w > 330) break;
        if (r() < 0.15 && x + 40 < 330) {
          d.r(circle(x + 18, y + 52, 14));
          x += 40;
          continue;
        }
        d.r(rect(x, y + 70 - h, w, h, 2));
        x += w + 2;
      }
    }
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-cookies', 'Cocoa and cookies', 'cozy', 'medium'));
    d.r(ellipse(200, 330, 170, 40));
    d.r(rect(110, 170, 120, 140, 18));
    d.r(blob([[228, 200], [275, 200], [280, 255], [228, 275], [232, 255], [258, 248], [258, 220], [230, 220]], 0.5));
    d.r(ellipse(170, 172, 60, 12));
    for (const [x, y] of [[150, 165], [175, 160], [195, 168]]) d.r(circle(x, y, 9));
    steam(d, 170, 150);
    for (const [x, y] of [[290, 320], [330, 300]]) {
      d.r(circle(x, y, 26));
      for (const [dx, dy] of [[-8, -6], [6, 4], [10, -10], [-6, 10]]) d.r(circle(x + dx, y + dy, 4));
    }
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-blanket', 'Warm quilt', 'cozy', 'detailed'));
    for (let i = 0; i < 6; i++) for (let k = 0; k < 6; k++) {
      const x = 30 + k * 57, y = 30 + i * 57;
      d.r(rect(x, y, 57, 57));
      if ((i + k) % 2 === 0) d.r(heart(x + 28, y + 30, 14));
      else d.r(star(x + 28, y + 30, 16, 4, 0.5, 0));
    }
    out.push(d);
  }
  {
    const d = bg(new Design('cozy-house', 'Home sweet home', 'cozy', 'simple'));
    d.r(band((x) => 330 + 6 * Math.sin(x / 50), H));
    d.r(rect(110, 180, 180, 150));
    d.r(poly([[90, 190], [200, 90], [310, 190]]));
    d.r(rect(180, 250, 40, 80, 4));
    d.r(rect(130, 210, 36, 36)).r(rect(234, 210, 36, 36));
    d.r(heart(200, 150, 16));
    d.r(rect(250, 100, 22, 50));
    out.push(d);
  }
  return out;
}

export function ocean() {
  const out = [];
  const fish = (d, x, y, s, dir = 1) => {
    d.r(poly([[x + dir * 30 * s, y], [x + dir * 52 * s, y - 16 * s], [x + dir * 52 * s, y + 16 * s]]));
    d.r(ellipse(x, y, 34 * s, 20 * s));
    d.r(circle(x - dir * 16 * s, y - 4 * s, 4 * s));
  };
  {
    const d = bg(new Design('ocean-waves', 'Gentle waves', 'ocean', 'simple'));
    d.r(circle(310, 80, 40));
    for (let i = 0; i < 5; i++) d.r(band((x) => 170 + i * 45 + 14 * Math.sin(x / 35 + i * 1.3), H));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-shells', 'Seashells', 'ocean', 'medium'));
    d.r(band((x) => 120 + 10 * Math.sin(x / 50), H));
    const shell = (x, y, s) => {
      for (let i = 0; i < 7; i++) d.r(petal(x, y + 50 * s, -Math.PI / 2 + (i - 3) * 0.28, 95 * s, 28 * s, 0, 0.1));
      d.r(rect(x - 16 * s, y + 42 * s, 32 * s, 16 * s, 6 * s));
    };
    shell(130, 200, 1);
    shell(285, 250, 0.75);
    for (let k = 0; k < 4; k++) d.r(circle(260 + k * 24, 140 + (k % 2) * 10, 10 - k));
    d.r(star(80, 330, 26, 5, 0.45));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-boat', 'Little sailboat', 'ocean', 'simple'));
    cloudish(d);
    d.r(band((x) => 270 + 10 * Math.sin(x / 40), H));
    d.r(poly([[205, 80], [205, 250], [300, 250]])).r(poly([[195, 100], [195, 250], [120, 250]]));
    d.r(poly([[100, 255], [310, 255], [280, 300], [130, 300]]));
    d.r(band((x) => 320 + 10 * Math.sin(x / 30 + 1), H));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-umbrella', 'Beach day', 'ocean', 'medium'));
    d.r(circle(330, 70, 35));
    d.r(band((x) => 200 + 6 * Math.sin(x / 30), H));
    d.r(band((x) => 270 + 15 * Math.sin(x / 90), H));
    d.r(rect(150, 130, 8, 180));
    for (let i = 0; i < 4; i++) d.r(arcBand(154, 140, 0.1, 110, Math.PI + (i * Math.PI) / 4, Math.PI + ((i + 1) * Math.PI) / 4, 6));
    d.r(rect(230, 300, 120, 36, 10));
    d.r(ellipse(80, 330, 28, 18));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-fish-school', 'Fish friends', 'ocean', 'medium'));
    for (const [x, y, s, dir] of [[110, 90, 1, 1], [270, 130, 1.2, -1], [140, 220, 0.9, 1], [300, 270, 1, -1], [120, 330, 0.8, 1]]) fish(d, x, y, s, dir);
    for (const x of [30, 370, 210]) d.r(blob([[x - 12, 400], [x - 6, 330], [x + 4, 290], [x + 10, 330], [x + 12, 400]], 0.6));
    for (const [x, y] of [[200, 60], [215, 40], [60, 170]]) d.r(circle(x, y, 8));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-lighthouse', 'Lighthouse', 'ocean', 'medium'));
    d.r(band((x) => 300 + 8 * Math.sin(x / 40), H));
    d.r(blob([[100, 310], [140, 270], [280, 265], [320, 310], [300, 330], [110, 330]], 0.6));
    d.r(poly([[170, 270], [230, 270], [220, 110], [180, 110]]));
    for (let i = 0; i < 3; i++) d.r(poly([[172 - i * 0, 240 - i * 45], [228, 240 - i * 45], [226, 222 - i * 45], [174, 222 - i * 45]]));
    d.r(rect(172, 75, 56, 35, 4));
    d.r(poly([[165, 78], [200, 45], [235, 78]]));
    d.r(poly([[228, 85], [360, 50], [360, 120]]));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-reef', 'Coral reef', 'ocean', 'detailed'));
    d.r(band((x) => 320 + 10 * Math.sin(x / 40), H));
    const coral = (x, h, s) => {
      d.r(blob([[x - 10, 330], [x - 8, 330 - h], [x - 30 * s, 330 - h - 40], [x - 18, 330 - h - 50], [x, 330 - h - 20], [x + 20, 330 - h - 60], [x + 32 * s, 330 - h - 40], [x + 10, 330 - h], [x + 10, 330]], 0.6));
    };
    coral(80, 60, 1);
    coral(310, 80, 1.2);
    d.r(star(200, 340, 30, 5, 0.45));
    for (let i = 0; i < 5; i++) d.r(circle(140 + i * 20, 300 - (i % 2) * 10, 10));
    fish(d, 210, 140, 1, -1);
    fish(d, 120, 200, 0.7, 1);
    d.r(heart(300, 120, 14));
    for (const [x, y] of [[170, 60], [180, 90], [60, 100]]) d.r(circle(x, y, 7));
    out.push(d);
  }
  {
    const d = bg(new Design('ocean-whale', 'Happy whale', 'ocean', 'simple'));
    d.r(band((x) => 300 + 10 * Math.sin(x / 40), H));
    d.r(blob([[70, 230], [120, 160], [230, 150], [300, 200], [330, 170], [360, 150], [350, 210], [300, 260], [150, 280]], 0.8));
    d.r(between((x) => 245 + 0.1 * x, (x) => 270 + 0.02 * x, 95, 260, 8));
    d.r(circle(130, 210, 9));
    for (const dx of [-20, 0, 20]) d.l(curve([[160, 150], [160 + dx * 0.5, 120], [160 + dx, 100]]));
    out.push(d);
  }
  return out;
}

function cloudish(d) {
  d.r(blob([[60, 90], [75, 60], [110, 55], [140, 70], [145, 95]], 0.8));
}

export function happy() {
  const out = [];
  {
    const d = bg(new Design('happy-hearts', 'Lots of hearts', 'happy', 'simple'));
    for (const [x, y, s] of [[200, 200, 90], [80, 80, 35], [320, 90, 40], [90, 320, 40], [320, 320, 35]]) d.r(heart(x, y, s));
    d.r(heart(200, 200, 45));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-rainbow', 'Rainbow', 'happy', 'simple'));
    for (let i = 0; i < 6; i++) d.r(arcBand(200, 290, 90 + i * 20, 110 + i * 20, Math.PI, TAU, 18));
    for (const x of [90, 310]) d.r(blob([[x - 70, 310], [x - 60, 270], [x - 20, 255], [x + 20, 250], [x + 60, 270], [x + 70, 310]], 0.8));
    d.r(circle(330, 60, 25));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-balloons', 'Balloons', 'happy', 'simple'));
    for (const [x, y, rx] of [[130, 140, 50], [220, 110, 55], [300, 160, 48], [190, 210, 45]]) {
      d.l(curve([[x, y + rx * 1.2], [x + 10, y + rx * 2], [200, 360]]));
      d.r(ellipse(x, y, rx, rx * 1.2));
      d.r(poly([[x - 8, y + rx * 1.25], [x + 8, y + rx * 1.25], [x, y + rx * 1.15]]));
    }
    d.r(rect(185, 350, 30, 30, 6));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-cupcake', 'Cupcake', 'happy', 'medium'));
    d.r(poly([[120, 230], [280, 230], [260, 350], [140, 350]]));
    for (let i = 0; i < 6; i++) d.l(line([135 + i * 26, 235], [148 + i * 20, 345]));
    d.r(blob([[105, 235], [120, 190], [160, 170], [200, 160], [240, 170], [280, 190], [295, 235]], 0.8));
    d.r(blob([[140, 180], [165, 140], [200, 125], [235, 140], [260, 180]], 0.8));
    d.r(circle(200, 110, 22));
    for (const [x, y] of [[150, 205], [190, 190], [235, 205], [260, 220], [175, 160], [225, 160]]) d.r(rect(x - 6, y - 3, 12, 6, 3));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-sun', 'Smiling sun', 'happy', 'simple'));
    for (let i = 0; i < 12; i++) d.r(petal(200, 200, (i * TAU) / 12, 60, 34, 105, 0.9));
    d.r(circle(200, 200, 95));
    d.r(circle(165, 180, 10)).r(circle(235, 180, 10));
    d.r(ellipse(150, 220, 14, 9)).r(ellipse(250, 220, 14, 9));
    d.l(curve([[170, 235], [200, 255], [230, 235]]));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-icecream', 'Ice cream', 'happy', 'medium'));
    d.r(poly([[145, 220], [255, 220], [200, 370]]));
    for (let i = 0; i < 4; i++) d.l(line([155 + i * 20, 225], [195 + i * 5, 360]));
    for (const [x, y, r] of [[160, 205, 45], [240, 205, 45], [200, 150, 52]]) d.r(circle(x, y, r));
    d.r(blob([[115, 215], [285, 215], [270, 240], [240, 230], [210, 248], [180, 232], [150, 245]], 0.7));
    d.r(circle(200, 92, 14));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-gift', 'A gift for you', 'happy', 'medium'));
    d.r(rect(100, 200, 200, 160, 8)).r(rect(85, 160, 230, 45, 8));
    d.r(rect(185, 160, 30, 200));
    d.r(petal(200, 160, -2.3, 70, 50, 0, 0.3)).r(petal(200, 160, -0.84, 70, 50, 0, 0.3));
    d.r(circle(200, 160, 14));
    for (const [x, y] of [[60, 80], [340, 70], [340, 300], [50, 290]]) d.r(star(x, y, 18));
    out.push(d);
  }
  {
    const d = bg(new Design('happy-kite', 'Kite in the wind', 'happy', 'simple'));
    cloudish(d);
    d.r(poly([[250, 60], [320, 150], [250, 260], [180, 150]]));
    d.l(line([250, 60], [250, 260])).l(line([180, 150], [320, 150]));
    d.l(curve([[250, 260], [230, 300], [200, 330], [160, 360], [120, 390]]));
    for (const [x, y] of [[225, 300], [180, 345], [140, 375]]) d.r(petal(x, y, 0.6, 26, 16, -13, 0.4));
    out.push(d);
  }
  return out;
}

export function inspirational() {
  const out = [];
  const phrases = [
    ['words-breathe', 'Breathe', ['Breathe'], 'simple'],
    ['words-enough', 'You are enough', ['You are', 'enough'], 'medium'],
    ['words-one-step', 'One step at a time', ['One step', 'at a time'], 'medium'],
    ['words-be-kind', 'Be kind to yourself', ['Be kind to', 'yourself'], 'medium'],
    ['words-this-too', 'This too shall pass', ['This too', 'shall pass'], 'simple'],
    ['words-you-matter', 'You matter', ['You matter'], 'simple'],
    ['words-rest', 'Rest is okay', ['Rest is', 'okay'], 'detailed'],
    ['words-little', 'Little by little', ['Little by', 'little'], 'detailed'],
  ];
  phrases.forEach(([id, title, lines, diff], k) => {
    const d = bg(new Design(id, title, 'inspirational', diff));
    const frame = k % 4;
    if (frame === 0) d.r(blob([[60, 140], [200, 110], [340, 140], [350, 260], [200, 290], [50, 260]], 0.9));
    else if (frame === 1) d.r(rect(50, 120, 300, 160, 30));
    else if (frame === 2) {
      d.r(poly([[20, 150], [70, 150], [55, 180], [70, 210], [20, 210]])).r(poly([[380, 150], [330, 150], [345, 180], [330, 210], [380, 210]]));
      d.r(rect(55, 125, 290, 150, 12));
    } else d.r(circle(200, 200, 140));
    d.r(rect(80, 155, 240, 90, 16));
    const r = rng(k + 11);
    const deco = diff === 'detailed' ? 16 : diff === 'medium' ? 10 : 6;
    let placed = 0, tries = 0;
    while (placed < deco && tries++ < 400) {
      const x = 25 + r() * 350, y = 25 + r() * 350;
      if (x > 30 && x < 370 && y > 95 && y < 305) continue;
      const kind = placed % 3;
      if (kind === 0) d.r(heart(x, y, 14 + r() * 8));
      else if (kind === 1) d.r(star(x, y, 14 + r() * 8));
      else {
        for (let i = 0; i < 5; i++) d.r(petal(x, y, (i * TAU) / 5, 14, 10, 4, 0.2));
        d.r(circle(x, y, 5));
      }
      placed++;
    }
    const size = lines.length === 1 ? (lines[0].length > 8 ? 40 : 48) : 34;
    lines.forEach((t, i) => d.t(t, 200, lines.length === 1 ? 214 : 192 + i * 40, size));
    out.push(d);
  });
  return out;
}

void between;
void ellipse;
