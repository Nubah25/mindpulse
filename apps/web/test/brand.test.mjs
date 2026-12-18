// The MindPulse logo: one source (assets/brand), every icon both apps need is there at the right size, the
// web manifest is valid, the brand colours agree everywhere, and Flutter's old default icon is gone.
// Run: npm run test:unit -w apps/web   (after changing the logo: npm run brand:icons)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join } from 'node:path';

const root = fileURLToPath(new URL('../../../', import.meta.url));
const file = (p) => join(root, p);
const read = (p) => readFileSync(file(p));
const brand = JSON.parse(read('assets/brand/brand.json'));

/** Width and height from a PNG's header. */
function pngSize(buf) {
  assert.equal(buf.subarray(1, 4).toString(), 'PNG', 'not a PNG');
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}
const sizeOf = (p) => pngSize(read(p));

test('the source of the logo is in assets/brand', () => {
  for (const f of ['mindpulse-icon.svg', 'mindpulse-mark.svg', 'mindpulse-mark-mono.svg', 'mindpulse-background.svg',
    'mindpulse-logo.png', 'mindpulse-logo-dark.png', 'mindpulse-icon.png', 'mindpulse-mark.png', 'mindpulse-mark-mono.png',
    'mindpulse-logo-supplied.png', 'fonts/OFL.txt']) {
    assert.ok(existsSync(file(`assets/brand/${f}`)), `assets/brand/${f} is missing`);
  }
  assert.deepEqual(sizeOf('assets/brand/mindpulse-icon.png'), [1024, 1024]);
});

test('web: favicon, Apple icon, manifest and link preview are linked from index.html and exist', () => {
  const html = read('apps/web/index.html').toString();
  for (const href of ['/favicon.ico', '/favicon.svg', '/apple-touch-icon.png', '/manifest.webmanifest']) {
    assert.match(html, new RegExp(`href="${href.replace('.', '\\.')}\\?v=\\d+"`), `index.html does not link ${href}`);
    assert.ok(existsSync(file(`apps/web/public${href}`)), `public${href} is missing`);
  }
  assert.match(html, /property="og:image" content="[^"]+\/og-image\.png/);
  assert.match(html, /name="twitter:image" content="[^"]+\/og-image\.png/);
  assert.deepEqual(sizeOf('apps/web/public/og-image.png'), [1200, 630]);
  assert.deepEqual(sizeOf('apps/web/public/apple-touch-icon.png'), [180, 180]);
  assert.equal(read('apps/web/public/favicon.svg').toString(), read('assets/brand/mindpulse-icon.svg').toString());
  assert.equal(read('apps/web/src/assets/brand/mindpulse-icon.svg').toString(), read('assets/brand/mindpulse-icon.svg').toString());
});

test('web: favicon.ico holds the 16, 32 and 48 px pictures', () => {
  const ico = read('apps/web/public/favicon.ico');
  assert.equal(ico.readUInt16LE(2), 1, 'not an icon file');
  const sizes = [];
  for (let i = 0; i < ico.readUInt16LE(4); i++) {
    const e = 6 + 16 * i;
    const png = ico.subarray(ico.readUInt32LE(e + 12), ico.readUInt32LE(e + 12) + ico.readUInt32LE(e + 8));
    const [w, h] = pngSize(png);
    assert.equal(w, ico.readUInt8(e) || 256);
    sizes.push(`${w}x${h}`);
  }
  assert.deepEqual(sizes, ['16x16', '32x32', '48x48']);
});

test('web: the manifest is valid and every icon it lists exists at its stated size', () => {
  const m = JSON.parse(read('apps/web/public/manifest.webmanifest'));
  assert.equal(m.name, 'MindPulse');
  assert.equal(m.background_color, brand.logoBackground);
  assert.equal(m.theme_color, brand.primary);
  assert.ok(m.icons.some((i) => i.purpose === 'maskable' && i.sizes === '512x512'));
  for (const size of ['192x192', '512x512']) assert.ok(m.icons.some((i) => i.purpose === 'any' && i.sizes === size), `no ${size} icon`);
  for (const icon of m.icons) {
    const p = `apps/web/public${icon.src.split('?')[0]}`;
    assert.ok(existsSync(file(p)), `${p} is missing`);
    assert.equal(sizeOf(p).join('x'), icon.sizes, `${p} is not ${icon.sizes}`);
    assert.equal(icon.type, 'image/png');
  }
});

test('web: the old drawn mark is gone and the logo is shown where the name is', () => {
  const src = (p) => read(`apps/web/src/${p}`).toString();
  for (const p of ['components/Layouts.tsx', 'pages/AuthPage.tsx', 'pages/SignupPage.tsx', 'pages/Download.tsx']) {
    assert.ok(!src(p).includes('◍'), `${p} still has the old mark`);
    assert.match(src(p), /import logo from '\.\.\/assets\/brand\/mindpulse-icon\.svg'/, `${p} does not use the logo`);
    assert.match(src(p), /<img src=\{logo\} alt=""/, `${p}: the logo sits next to the name, so its alt text is empty`);
  }
});

const RES = 'apps/mobile/android/app/src/main/res';
const DENSITIES = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

test('Android: launcher (legacy, round, adaptive layers), splash and notification icons at every density', () => {
  for (const [d, k] of Object.entries(DENSITIES)) {
    const want = (dp) => [dp * k, dp * k];
    for (const n of ['ic_launcher', 'ic_launcher_round']) assert.deepEqual(sizeOf(`${RES}/mipmap-${d}/${n}.png`), want(48), `${d}/${n}`);
    for (const n of ['ic_launcher_background', 'ic_launcher_foreground', 'ic_launcher_monochrome']) assert.deepEqual(sizeOf(`${RES}/mipmap-${d}/${n}.png`), want(108), `${d}/${n}`);
    assert.deepEqual(sizeOf(`${RES}/drawable-${d}/ic_stat_mindpulse.png`), want(24));
    assert.deepEqual(sizeOf(`${RES}/drawable-${d}/splash.png`), want(160));
    assert.deepEqual(sizeOf(`${RES}/drawable-${d}/splash_icon_12.png`), want(288));
  }
  for (const n of ['ic_launcher', 'ic_launcher_round']) {
    const xml = read(`${RES}/mipmap-anydpi-v26/${n}.xml`).toString();
    for (const layer of ['background', 'foreground', 'monochrome']) assert.match(xml, new RegExp(`<${layer} android:drawable="@mipmap/ic_launcher_${layer}"`));
  }
  const manifest = read('apps/mobile/android/app/src/main/AndroidManifest.xml').toString();
  assert.match(manifest, /android:icon="@mipmap\/ic_launcher"/);
  assert.match(manifest, /android:roundIcon="@mipmap\/ic_launcher_round"/);
  for (const v of ['values-v31', 'values-night-v31']) assert.match(read(`${RES}/${v}/styles.xml`).toString(), /windowSplashScreenAnimatedIcon">@drawable\/splash_icon_12/);
  assert.match(read(`${RES}/raw/keep.xml`).toString(), /@drawable\/ic_stat_mindpulse/);
});

test('Android: notifications use the white MindPulse mark, not the launcher icon', () => {
  const dart = (p) => read(`apps/mobile/lib/${p}`).toString();
  assert.ok(!dart('features/medicine/dose_notifications.dart').includes('ic_launcher'));
  assert.match(dart('features/medicine/dose_notifications.dart'), /AndroidInitializationSettings\('@drawable\/ic_stat_mindpulse'\)/);
  assert.match(dart('features/music/media_session.dart'), /androidNotificationIcon: 'drawable\/ic_stat_mindpulse'/);
});

test('the brand colours are the same in brand.json, the phone and Android', () => {
  const hex = (c) => c.toLowerCase();
  const theme = read('apps/mobile/lib/core/theme.dart').toString();
  assert.match(theme, new RegExp(`logoBackground = Color\\(0xFF${brand.logoBackground.slice(1)}\\)`, 'i'));
  assert.match(theme, new RegExp(`darkBackground = Color\\(0xFF${brand.darkBackground.slice(1)}\\)`, 'i'));
  const color = (dir) => hex(/name="splash_background">(#[0-9A-Fa-f]{6})</.exec(read(`${RES}/${dir}/colors.xml`).toString())[1]);
  assert.equal(color('values'), hex(brand.logoBackground));
  assert.equal(color('values-night'), hex(brand.darkBackground));
});

/** Flutter's default launcher icon (what the app had before the MindPulse logo). */
const OLD_ICON_SHA256 = new Set([
  'c7c0c0189145e4e32a401c61c9bdc615754b0264e7afae24e834bb81049eaf81',
  '6a7c8f0d703e3682108f9662f813302236240d3f8f638bb391e32bfb96055fef',
  'e14aa40904929bf313fded22cf7e7ffcbf1d1aac4263b5ef1be8bfce650397aa',
  '4d470bf22d5c17d84edc5f82516d1ba8a1c09559cd761cefb792f86d9f52b540',
  '3c34e1f298d0c9ea3455d46db6b7759c8211a49e9ec6e44b635fc5c87dfb4180',
]);

function* files(dir) {
  if (!existsSync(dir)) return;
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) yield* files(p);
    else if (/\.(png|ico|webp)$/i.test(name)) yield p;
  }
}

test('the old launcher icon is nowhere: not in Android resources, the web, or build output', () => {
  for (const dir of [RES, 'apps/web/public', 'apps/web/dist', 'apps/mobile/build/app/intermediates/merged_res', 'assets/brand']) {
    for (const p of files(file(dir))) {
      assert.ok(!OLD_ICON_SHA256.has(createHash('sha256').update(readFileSync(p)).digest('hex')), `${p} is the old Flutter icon`);
    }
  }
});

test('the game logos are not touched by the brand icons', () => {
  const games = readdirSync(file('assets/games/logos')).sort();
  assert.deepEqual(readdirSync(file('apps/web/public/game-logos')).sort(), games);
  assert.ok(!games.some((f) => /mindpulse/i.test(f)));
});
