/**
 * Getting a prescription photo ready on the device: turn and crop it (the only changes the patient can make),
 * check it isn't too dark, blurry or small (a hint — they can still use it), and make it small enough to send.
 * All pages of one prescription travel together and must fit in 4 MB (the hosting limit), so photos are made
 * smaller only when needed. PDFs are sent as they are.
 */

export const MAX_TOTAL_BYTES = 4 * 1024 * 1024;
export const MAX_FILE_BYTES = 10 * 1024 * 1024;
export const MAX_PAGES = 3;

export type Rotation = 0 | 90 | 180 | 270;
/** A crop as fractions (0–1) of the turned picture. */
export interface Crop { x: number; y: number; w: number; h: number }
export const FULL: Crop = { x: 0, y: 0, w: 1, h: 1 };

export interface Page {
  id: string;
  file: File;
  kind: 'image' | 'pdf';
  /** Decoded picture (images only). */
  bitmap?: ImageBitmap;
  rotation: Rotation;
  crop: Crop;
  issues: Issue[];
}
export type Issue = 'dark' | 'blurry' | 'small';

export class PrepError extends Error {
  constructor(public code: 'heic' | 'unsupported' | 'too_big' | 'pdf_too_big' | 'too_many' | 'damaged') {
    super(code);
  }
}

const sniff = async (f: File): Promise<'jpeg' | 'png' | 'pdf' | 'heic' | null> => {
  const b = new Uint8Array(await f.slice(0, 16).arrayBuffer());
  if (b[0] === 0xff && b[1] === 0xd8) return 'jpeg';
  if (b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'png';
  if (b[0] === 0x25 && b[1] === 0x50 && b[2] === 0x44 && b[3] === 0x46) return 'pdf';
  const brand = String.fromCharCode(...b.slice(4, 12));
  if (brand.startsWith('ftyp') && /heic|heix|mif1|msf1|hevc/.test(brand.slice(4))) return 'heic';
  return null;
};

/** Reads a chosen file into a page. HEIC opens only where the browser can decode it (Safari); it is then sent as JPEG. */
export async function readPage(file: File): Promise<Page> {
  const kind = await sniff(file);
  const id = crypto.randomUUID();
  if (kind === 'pdf') {
    if (file.size > MAX_TOTAL_BYTES) throw new PrepError('pdf_too_big');
    return { id, file, kind: 'pdf', rotation: 0, crop: FULL, issues: [] };
  }
  if (file.size > MAX_FILE_BYTES) throw new PrepError('too_big');
  if (!kind) throw new PrepError('unsupported');
  let bitmap: ImageBitmap;
  try {
    bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
  } catch {
    throw new PrepError(kind === 'heic' ? 'heic' : 'damaged');
  }
  return { id, file, kind: 'image', bitmap, rotation: 0, crop: FULL, issues: checkQuality(bitmap) };
}

/** Draws the turned, cropped picture at most `maxSide` pixels on its longer side. */
export function render(p: Page, maxSide = Infinity): HTMLCanvasElement {
  const bm = p.bitmap!;
  const turned = p.rotation % 180 !== 0;
  const tw = turned ? bm.height : bm.width;
  const th = turned ? bm.width : bm.height;
  const cw = Math.max(1, Math.round(tw * p.crop.w));
  const ch = Math.max(1, Math.round(th * p.crop.h));
  const scale = Math.min(1, maxSide / Math.max(cw, ch));
  const c = document.createElement('canvas');
  c.width = Math.round(cw * scale);
  c.height = Math.round(ch * scale);
  const g = c.getContext('2d')!;
  g.scale(scale, scale);
  g.translate(-tw * p.crop.x, -th * p.crop.y);
  g.translate(tw / 2, th / 2);
  g.rotate((p.rotation * Math.PI) / 180);
  g.drawImage(bm, -bm.width / 2, -bm.height / 2);
  return c;
}

/** Too dark, too blurry or too small to read well — checked on a small copy, so it is quick. */
export function checkQuality(bm: ImageBitmap): Issue[] {
  const issues: Issue[] = [];
  if (Math.min(bm.width, bm.height) < 700) issues.push('small');
  const side = 400;
  const s = Math.min(1, side / Math.max(bm.width, bm.height));
  const w = Math.max(8, Math.round(bm.width * s)), h = Math.max(8, Math.round(bm.height * s));
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const g = c.getContext('2d', { willReadFrequently: true });
  if (!g) return issues;
  g.drawImage(bm, 0, 0, w, h);
  const px = g.getImageData(0, 0, w, h).data;
  const grey = new Float32Array(w * h);
  let sum = 0;
  for (let i = 0; i < w * h; i++) {
    grey[i] = 0.299 * px[i * 4] + 0.587 * px[i * 4 + 1] + 0.114 * px[i * 4 + 2];
    sum += grey[i];
  }
  if (sum / (w * h) < 60) issues.push('dark');
  // Sharpness: how much the brightness changes from pixel to pixel (variance of the Laplacian).
  let n = 0, mean = 0, m2 = 0;
  for (let y = 1; y < h - 1; y++) {
    for (let x = 1; x < w - 1; x++) {
      const i = y * w + x;
      const lap = grey[i - w] + grey[i + w] + grey[i - 1] + grey[i + 1] - 4 * grey[i];
      n++;
      const d = lap - mean;
      mean += d / n;
      m2 += d * (lap - mean);
    }
  }
  if (n && m2 / n < 40) issues.push('blurry');
  return issues;
}

const toBlob = (c: HTMLCanvasElement, q: number) => new Promise<Blob>((ok, no) => c.toBlob((b) => (b ? ok(b) : no(new PrepError('damaged'))), 'image/jpeg', q));

/**
 * The files to send. A photo the patient didn't turn or crop, that already fits, goes as it is (never re-encoded);
 * otherwise it is drawn again as JPEG, smaller step by step until everything fits in 4 MB together.
 */
export async function prepareUpload(pages: Page[]): Promise<File[]> {
  const pdfBytes = pages.filter((p) => p.kind === 'pdf').reduce((n, p) => n + p.file.size, 0);
  const images = pages.filter((p) => p.kind === 'image');
  const budget = Math.floor((MAX_TOTAL_BYTES * 0.97 - pdfBytes) / Math.max(1, images.length));
  if (budget <= 0) throw new PrepError('pdf_too_big');
  const out: File[] = [];
  for (const p of pages) {
    if (p.kind === 'pdf') { out.push(p.file); continue; }
    const untouched = p.rotation === 0 && p.crop === FULL;
    const sendable = (p.file.type === 'image/jpeg' || p.file.type === 'image/png') && (await sniff(p.file)) !== 'heic';
    if (untouched && sendable && p.file.size <= budget) { out.push(p.file); continue; }
    let side = 3000;
    let blob: Blob | null = null;
    for (let i = 0; i < 8 && (!blob || blob.size > budget); i++) {
      const c = render(p, side);
      for (const q of [0.9, 0.8, 0.7]) {
        blob = await toBlob(c, q);
        if (blob.size <= budget) break;
      }
      side = Math.round(side * 0.8);
    }
    if (!blob || blob.size > budget) throw new PrepError('too_big');
    out.push(new File([blob], `page-${out.length + 1}.jpg`, { type: 'image/jpeg' }));
  }
  return out;
}
