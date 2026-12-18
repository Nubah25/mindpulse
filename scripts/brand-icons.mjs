// Makes every MindPulse logo file from the one source in assets/brand/ (the SVGs, brand.json and the
// Poppins wordmark font), for both apps:
//
//   npm run brand:icons
//
// The Android launcher icon, splash and notification icon are written straight into the app's res/ folders
// (flutter_launcher_icons can't be added: it needs an older cli_util than flutter_svg in the games package).
//
// Rendering uses the Chromium that the web tests already install (Playwright), so no image tools are needed.
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const { chromium } = createRequire(path.join(root, 'apps/web/package.json'))('@playwright/test');
const brand = path.join(root, 'assets/brand');
const tokens = JSON.parse(fs.readFileSync(path.join(brand, 'brand.json'), 'utf8'));
const read = (f) => fs.readFileSync(path.join(brand, f), 'utf8');
const ICON = read('mindpulse-icon.svg');
const MARK = read('mindpulse-mark.svg');
const BACKGROUND = read('mindpulse-background.svg');
const url = (f) => encodeURI('file:///' + path.join(brand, f).replace(/\\/g, '/'));

/** The mark's box (lotus and pulse line, round caps included), centred on (100, 103.5) of the 200 viewBox. */
const markBox = (svg) => svg.replace('viewBox="0 0 200 200"', 'viewBox="36 39.5 128 128"');
/** An SVG filling its box. */
const fill = (svg) => svg.replace('<svg ', '<svg width="100%" height="100%" preserveAspectRatio="xMidYMid meet" ');

/**
 * One square picture: [back] fills it (an SVG, a colour or nothing), [shape] clips it ('circle' or none),
 * and [mark] sits in the middle at [scale] of the width (null: no mark; 'icon': the whole tile instead).
 */
function square({ back = null, shape = null, mark = MARK, scale = 0.64 }) {
  const layer = back == null ? '' : back.startsWith('<svg') ? `<div class="l">${fill(back)}</div>` : `<div class="l" style="background:${back}"></div>`;
  const top = mark == null ? '' : `<div class="m" style="width:${scale * 100}%;height:${scale * 100}%">${fill(markBox(mark))}</div>`;
  return `<div class="sq" style="${shape === 'circle' ? 'border-radius:50%;overflow:hidden' : ''}">${layer}${top}</div>`;
}

const css = `@font-face{font-family:P;src:url(${url('fonts/Poppins-Medium.ttf')});font-weight:500}
  @font-face{font-family:P;src:url(${url('fonts/Poppins-Light.ttf')});font-weight:300}
  html,body{margin:0;background:transparent} .sq{position:relative;width:100vw;height:100vh}
  .l{position:absolute;inset:0} .l svg{display:block}
  .m{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%)} .m svg{display:block}
  .lock{display:flex;align-items:center;gap:56px;width:max-content;padding:0}
  .lock svg{width:200px;height:200px;display:block} .t{font-family:P;font-size:109px;letter-spacing:-0.5px;line-height:1}
  .mind{font-weight:500} .pulse{font-weight:300}`;

let browser;
const tmp = path.join(root, 'node_modules/.cache/brand-icons');
fs.mkdirSync(tmp, { recursive: true });

async function shot(html, width, height, { scale = 1, selector = null, opaque = null } = {}) {
  const page = await browser.newPage({ viewport: { width, height }, deviceScaleFactor: scale });
  const file = path.join(tmp, 'page.html');
  fs.writeFileSync(file, `<html><head><style>${css}</style></head><body${opaque ? ` style="background:${opaque}"` : ''}>${html}</body></html>`);
  await page.goto('file:///' + file.replace(/\\/g, '/'));
  await page.evaluate(() => document.fonts.ready);
  const png = selector ? await page.locator(selector).screenshot({ omitBackground: !opaque }) : await page.screenshot({ omitBackground: !opaque });
  await page.close();
  return png;
}

const out = (rel, data) => {
  const f = path.join(root, rel);
  fs.mkdirSync(path.dirname(f), { recursive: true });
  fs.writeFileSync(f, data);
  console.log('  ' + rel);
};

/** A .ico holding PNG pictures (allowed since Windows Vista; every browser reads it). */
function ico(pngs) {
  const head = Buffer.alloc(6 + 16 * pngs.length);
  head.writeUInt16LE(0, 0); head.writeUInt16LE(1, 2); head.writeUInt16LE(pngs.length, 4);
  let offset = head.length;
  pngs.forEach(({ size, data }, i) => {
    const e = 6 + 16 * i;
    head.writeUInt8(size >= 256 ? 0 : size, e); head.writeUInt8(size >= 256 ? 0 : size, e + 1);
    head.writeUInt16LE(1, e + 4); head.writeUInt16LE(32, e + 6);
    head.writeUInt32LE(data.length, e + 8); head.writeUInt32LE(offset, e + 12);
    offset += data.length;
  });
  return Buffer.concat([head, ...pngs.map((p) => p.data)]);
}

const lockup = (dark) => `<div class="lock">${ICON}<div class="t"><span class="mind" style="color:${dark ? tokens.wordmarkMindOnDark : tokens.wordmarkMind}">Mind</span><span class="pulse" style="color:${dark ? tokens.wordmarkPulseOnDark : tokens.wordmarkPulse}">Pulse</span></div></div>`;

/** The app icon as supplied: the mark on its rounded tile, transparent corners. */
const tile = (size) => shot(`<div class="sq">${fill(ICON)}</div>`, size, size);

browser = await chromium.launch();
try {
  console.log('assets/brand');
  out('assets/brand/mindpulse-logo.png', await shot(lockup(false), 900, 260, { scale: 2, selector: '.lock' }));
  out('assets/brand/mindpulse-logo-dark.png', await shot(lockup(true), 900, 260, { scale: 2, selector: '.lock' }));
  out('assets/brand/mindpulse-icon.png', await tile(1024));
  out('assets/brand/mindpulse-mark.png', await shot(square({ scale: 1 }), 1024, 1024));
  out('assets/brand/mindpulse-mark-mono.png', await shot(square({ mark: read('mindpulse-mark-mono.svg'), scale: 1 }), 1024, 1024));

  console.log('web');
  out('apps/web/public/favicon.svg', ICON);
  out('apps/web/public/favicon.ico', ico(await Promise.all([16, 32, 48].map(async (size) => ({ size, data: await tile(size) })))));
  out('apps/web/public/apple-touch-icon.png', await shot(square({ back: BACKGROUND, scale: 0.62 }), 180, 180, { opaque: tokens.logoGradientStart }));
  out('apps/web/public/icon-192.png', await tile(192));
  out('apps/web/public/icon-512.png', await tile(512));
  // Maskable: the whole square is painted; the mark stays inside the central 80% circle.
  out('apps/web/public/icon-maskable-512.png', await shot(square({ back: BACKGROUND, scale: 0.5 }), 512, 512, { opaque: tokens.logoGradientStart }));
  out('apps/web/public/og-image.png', await shot(`<div style="display:grid;place-items:center;width:1200px;height:630px"><div style="zoom:1.25">${lockup(false)}</div></div>`, 1200, 630, { opaque: tokens.logoBackground }));
  out('apps/web/src/assets/brand/mindpulse-icon.svg', ICON);
  out('apps/web/public/manifest.webmanifest', JSON.stringify({
    name: 'MindPulse',
    short_name: 'MindPulse',
    description: 'A gentle space to look after yourself.',
    start_url: '/',
    scope: '/',
    display: 'standalone',
    background_color: tokens.logoBackground,
    theme_color: tokens.primary,
    icons: [
      { src: '/icon-192.png?v=2', sizes: '192x192', type: 'image/png', purpose: 'any' },
      { src: '/icon-512.png?v=2', sizes: '512x512', type: 'image/png', purpose: 'any' },
      { src: '/icon-maskable-512.png?v=2', sizes: '512x512', type: 'image/png', purpose: 'maskable' },
    ],
  }, null, 2) + '\n');

  console.log('android');
  const m = 'apps/mobile/assets/brand';
  const res = 'apps/mobile/android/app/src/main/res';
  const DENSITIES = [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]];
  for (const [d, k] of DENSITIES) {
    // Launcher, before Android 8: the tile as supplied (48 dp).
    out(`${res}/mipmap-${d}/ic_launcher.png`, await tile(48 * k));
    // Android 8+ (mipmap-anydpi-v26): 108 dp layers. The mark's box, diagonal included, stays inside the
    // 66 dp safe zone, so circle, squircle and teardrop masks never clip it.
    out(`${res}/mipmap-${d}/ic_launcher_background.png`, await shot(square({ back: BACKGROUND, mark: null }), 108 * k, 108 * k, { opaque: tokens.logoGradientStart }));
    out(`${res}/mipmap-${d}/ic_launcher_foreground.png`, await shot(square({ scale: 0.42 }), 108 * k, 108 * k));
    out(`${res}/mipmap-${d}/ic_launcher_monochrome.png`, await shot(square({ mark: read('mindpulse-mark-mono.svg'), scale: 0.42 }), 108 * k, 108 * k));
    // Launch screen before Android 12: the tile (100 dp) on the brand background.
    out(`${res}/drawable-${d}/splash.png`, await shot(`<div class="sq" style="display:grid;place-items:center"><div style="width:62.5%;height:62.5%">${fill(ICON)}</div></div>`, 160 * k, 160 * k));
    // Android 12+ splash icon: 288 dp, shown in a 192 dp circle; the mark's box fits inside it.
    out(`${res}/drawable-${d}/splash_icon_12.png`, await shot(square({ back: BACKGROUND, scale: 0.44 }), 288 * k, 288 * k, { opaque: tokens.logoGradientStart }));
  }
  // In the app (sign-in, sign-up, the Companion, the loading screen at 100 dp): 128 dp, 1x to 4x, so it is
  // only ever drawn smaller than the picture, never blown up.
  for (const [dir, k] of [['', 1], ['2.0x/', 2], ['3.0x/', 3], ['4.0x/', 4]]) out(`${m}/${dir}mindpulse-icon.png`, await tile(128 * k));
  // Round launcher icon for launchers that ask for one (Android 7.1).
  for (const [d, px] of [['mdpi', 48], ['hdpi', 72], ['xhdpi', 96], ['xxhdpi', 144], ['xxxhdpi', 192]]) {
    out(`${res}/mipmap-${d}/ic_launcher_round.png`, await shot(square({ back: BACKGROUND, shape: 'circle', scale: 0.5 }), px, px));
  }
  // Notification icon: white on transparent, 24 dp (the mark within 20 dp).
  for (const [d, px] of [['mdpi', 24], ['hdpi', 36], ['xhdpi', 48], ['xxhdpi', 72], ['xxxhdpi', 96]]) {
    out(`${res}/drawable-${d}/ic_stat_mindpulse.png`, await shot(square({ mark: read('mindpulse-mark-mono.svg'), scale: 0.84 }), px, px));
  }

  console.log('store');
  out('store/play-icon-512.png', await shot(square({ back: BACKGROUND, scale: 0.6 }), 512, 512, { opaque: tokens.logoGradientStart }));
} finally {
  await browser.close();
}
