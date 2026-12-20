/**
 * Draws the synthetic prescriptions in test/fixtures/rx/cases.json as images (and one PDF) for the scan accuracy
 * check. Everything on them is made up. Uses Playwright's Chromium and Windows fonts (Ink Free / Segoe Print for
 * handwriting, Nirmala UI for Bangla); the images are committed, so this only needs running when the cases change.
 *
 *   cd apps/api && node scripts/rx-fixtures-render.mjs
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { chromium } from 'playwright';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '../test/fixtures/rx');
const out = path.join(root, 'images');
const { cases } = JSON.parse(fs.readFileSync(path.join(root, 'cases.json'), 'utf8'));
fs.mkdirSync(out, { recursive: true });

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

function rng(seed) {
  let s = seed * 9301 + 49297;
  return () => ((s = (s * 9301 + 49297) % 233280) / 233280);
}

const CSS = `
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { background: #fff; font-family: 'Segoe UI', 'Nirmala UI', sans-serif; }
  .stage { display: inline-block; padding: 0; }
  .stage.photo { padding: 46px; background: radial-gradient(ellipse at 30% 20%, #a3927c, #6f604f 75%); }
  .page { width: 760px; min-height: 1060px; background: #fffdf8; position: relative; padding: 34px 40px; color: #1b1b1b; }
  .photo .page { box-shadow: 0 14px 30px rgba(0,0,0,.45); }
  .head { border-bottom: 3px solid #1f5f8b; padding-bottom: 10px; display: flex; justify-content: space-between; }
  .doc { font-size: 26px; font-weight: 700; color: #1f5f8b; }
  .deg { font-size: 14px; color: #333; margin-top: 2px; }
  .chamber { font-size: 13px; text-align: right; color: #333; line-height: 1.45; }
  .pt { display: flex; gap: 24px; font-size: 16px; padding: 12px 0; border-bottom: 1px solid #bbb; }
  .pt b { font-weight: 600; color: #444; }
  .body { display: flex; min-height: 760px; }
  .left { width: 190px; border-right: 1px solid #bbb; padding: 14px 12px 0 0; font-size: 15px; color: #333; }
  .left h4 { font-size: 14px; color: #1f5f8b; margin: 10px 0 4px; }
  .right { flex: 1; padding: 10px 0 0 24px; }
  .rx { font-size: 46px; font-family: 'Times New Roman', serif; color: #1f5f8b; line-height: 1; margin-bottom: 10px; }
  .med { margin: 0 0 22px; }
  .med .n { font-size: 21px; font-weight: 600; }
  .med .s { font-size: 19px; margin: 4px 0 0 26px; }
  .foot { position: absolute; bottom: 26px; left: 40px; right: 40px; border-top: 1px solid #bbb; padding-top: 8px; font-size: 12px; color: #555; display: flex; justify-content: space-between; }
  .hand .fill, .hand .med, .hand .left .fill { font-family: 'Ink Free', 'Segoe Print', 'Nirmala UI', cursive; color: #1d3b8f; }
  .hand .med .n { font-weight: 400; font-size: 25px; }
  .hand .med .s { font-size: 23px; }
  .scribble { position: relative; filter: blur(2.6px); opacity: .85; }
  .scribble svg { position: absolute; left: -6px; top: -4px; filter: none; }
  .receipt { width: 420px; background: #fff; padding: 26px 24px; font-family: 'Consolas', monospace; font-size: 15px; color: #222; }
  .receipt h2 { text-align: center; font-size: 20px; }
  .receipt .c { text-align: center; font-size: 13px; margin-bottom: 12px; }
  .receipt .row { display: flex; justify-content: space-between; padding: 3px 0; }
  .receipt hr { border: 0; border-top: 1px dashed #777; margin: 10px 0; }
`;

const CHAMBERS = ['Green Life Clinic, Dhanmondi', 'Popular Diagnostic, Shyamoli', 'Sunrise Chamber, Mirpur 2', 'City Care, Agrabad'];

function medHtml(m, r, hand) {
  const w = m.written;
  const line1 = [w.name, w.strength].filter(Boolean).join(' ');
  const line2 = [w.dose, w.frequency, w.meal, w.duration, w.instructions].filter(Boolean).join('  —  ');
  const tilt = hand ? `transform: rotate(${(r() - 0.5) * 2.2}deg) translateX(${Math.round(r() * 14)}px);` : '';
  return `<div class="med" style="${tilt}"><div class="n">${esc(line1)}</div><div class="s">${esc(line2)}</div></div>`;
}

function scribbleHtml() {
  const zig = Array.from({ length: 18 }, (_, i) => `${i * 22},${i % 2 ? 6 : 34}`).join(' ');
  return `<div class="med scribble"><div class="n">Tab. Lorvexa 10 mg</div><div class="s">1+0+1  —  p/c  —  x 10d</div>
    <svg width="420" height="70"><polyline points="${zig}" fill="none" stroke="#1d3b8f" stroke-width="5"/><polyline points="${zig.replace(/,6/g, ',50').replace(/,34/g, ',22')}" fill="none" stroke="#1d3b8f" stroke-width="5"/></svg></div>`;
}

function pageHtml(c, meds, { pageNo = 1, pages = 1, i }) {
  const r = rng(i * 31 + pageNo);
  const hand = c.style === 'handwritten';
  const p = c.patient;
  const bn = /[\u0980-\u09ff]/.test(c.doctor);
  const label = bn ? { name: 'নাম', age: 'বয়স', date: 'তারিখ' } : { name: 'Name', age: 'Age', date: 'Date' };
  const date = c.date.replace(/^Date:\s*/, '');
  const medsHtml = meds.map((m) => medHtml(m, r, hand)).join('') + (c.scribbled && pageNo === pages ? scribbleHtml() : '');
  return `<div class="page ${hand ? 'hand' : ''}">
    <div class="head"><div><div class="doc">${esc(c.doctor)}</div><div class="deg">MBBS, FCPS (Psychiatry) · BMDC Reg. A-${10000 + i * 137}</div></div>
      <div class="chamber">${esc(CHAMBERS[i % CHAMBERS.length])}<br/>Sat–Thu, 5 pm – 9 pm<br/>Serial: 0960-000-${String(1000 + i).slice(-4)}</div></div>
    ${pageNo === 1 ? `<div class="pt"><span><b>${label.name}:</b> <span class="fill">${esc(p.name)}</span></span><span><b>${label.age}:</b> <span class="fill">${esc(p.age)}</span></span>
      <span><b>${label.date}:</b> <span class="fill">${esc(date)}</span></span><span><b>Mobile:</b> <span class="fill">${esc(p.phone)}</span></span></div>` : `<div class="pt"><b>Page ${pageNo} of ${pages}</b></div>`}
    <div class="body"><div class="left">${pageNo === 1 ? `<h4>Address</h4><div class="fill">${esc(p.address)}</div>${p.diagnosis ? `<h4>Dx</h4><div class="fill">${esc(p.diagnosis)}</div>` : ''}<h4>Advice</h4><div class="fill">${bn ? 'নিয়মিত ঘুমাবেন' : 'Regular sleep, light exercise'}</div>` : ''}</div>
      <div class="right"><div class="rx">℞</div>${medsHtml}${pageNo < pages ? '<div class="s" style="text-align:right;font-size:16px">contd. →</div>' : ''}</div></div>
    <div class="foot"><span>Next visit after 1 month</span><span>Signature</span></div></div>`;
}

function receiptHtml(c) {
  const total = c.receipt.reduce((a, [, v]) => a + Number(v), 0).toFixed(2);
  return `<div class="receipt"><h2>Shapla Pharmacy</h2><div class="c">Shop 4, Kawran Bazar, Dhaka · VAT reg. 000-0000</div>
    <div class="row"><span>Customer: ${esc(c.patient.name)}</span><span>${esc(c.patient.phone)}</span></div><hr/>
    ${c.receipt.map(([a, b]) => `<div class="row"><span>${esc(a)}</span><span>${esc(b)}</span></div>`).join('')}<hr/>
    <div class="row"><b>Total</b><b>${total}</b></div><div class="c" style="margin-top:14px">Thank you · No return without receipt</div></div>`;
}

function wrap(inner, c) {
  const ph = c.photo ?? (c.style === 'handwritten' ? { rotate: 1.2, shadow: true } : null);
  const filter = ph ? `filter: ${ph.blur ? `blur(${ph.blur}px)` : ''} ${ph.contrast ? `contrast(${ph.contrast}) brightness(1.05)` : ''};` : '';
  const inside = ph ? `<div style="transform: rotate(${ph.rotate ?? 0}deg); ${filter}">${inner}</div>` : inner;
  return `<!doctype html><html><head><meta charset="utf-8"><style>${CSS}</style></head><body><div class="stage ${ph?.shadow ? 'photo' : ''}">${inside}</div></body></html>`;
}

const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 900, height: 1250 }, deviceScaleFactor: 1 });
for (const [i, c] of cases.entries()) {
  if (c.style === 'receipt') {
    await page.setContent(wrap(receiptHtml(c), { ...c, photo: { rotate: -2, shadow: true } }));
    await page.locator('.stage').screenshot({ path: path.join(out, `${c.id}.jpg`), type: 'jpeg', quality: 82 });
    continue;
  }
  const pages = c.pages ?? 1;
  for (let pg = 1; pg <= pages; pg++) {
    const meds = c.medicines.filter((m) => (m.page ?? 1) === pg);
    const html = wrap(pageHtml(c, meds, { pageNo: pg, pages, i }), c);
    await page.setContent(html);
    await page.evaluate(() => document.fonts.ready);
    if (c.format === 'pdf') {
      await page.pdf({ path: path.join(out, `${c.id}.pdf`), width: '840px', height: '1140px', printBackground: true });
    } else {
      const file = pages > 1 ? `${c.id}-p${pg}.jpg` : `${c.id}.jpg`;
      await page.locator('.stage').screenshot({ path: path.join(out, file), type: 'jpeg', quality: 82 });
    }
  }
  console.log('drawn', c.id);
}
await browser.close();
