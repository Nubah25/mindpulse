/**
 * Prescription photos: what a file really is (from its bytes, never its name or the browser's word), and
 * removing the metadata a phone writes into a photo (EXIF: location, device, time; XMP; IPTC; comments).
 *
 * The picture itself is never changed: segments are dropped, the compressed image data is copied byte for
 * byte. The one EXIF value kept is the orientation, rewritten on its own, so a photo still shows the right
 * way up. PDFs are accepted as they are (they are not photos).
 */

export type RxMime = 'image/jpeg' | 'image/png' | 'application/pdf';

export const RX_EXT: Record<RxMime, string> = { 'image/jpeg': 'jpg', 'image/png': 'png', 'application/pdf': 'pdf' };

/** The file's real type from its first bytes. HEIC is recognised so it can be refused with a clear message. */
export function sniff(buf: Buffer): RxMime | 'image/heic' | null {
  if (buf.length >= 3 && buf[0] === 0xff && buf[1] === 0xd8 && buf[2] === 0xff) return 'image/jpeg';
  if (buf.length >= 8 && buf.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'image/png';
  if (buf.length >= 5 && buf.subarray(0, 5).toString('latin1') === '%PDF-') return 'application/pdf';
  if (buf.length >= 12 && buf.subarray(4, 8).toString('latin1') === 'ftyp' && /^(heic|heix|heim|heis|hevc|hevx|mif1|msf1)$/.test(buf.subarray(8, 12).toString('latin1'))) return 'image/heic';
  return null;
}

/** Pages in a PDF, roughly (page objects that aren't the page tree). Good enough to refuse a long document. */
export function pdfPageCount(buf: Buffer): number {
  return (buf.toString('latin1').match(/\/Type\s*\/Page(?!s)\b/g) ?? []).length;
}

// ───────────── JPEG ─────────────

/** EXIF orientation (1–8) from an APP1 "Exif" payload, or null. */
export function exifOrientation(app1: Buffer): number | null {
  if (app1.length < 14 || app1.subarray(0, 6).toString('latin1') !== 'Exif\0\0') return null;
  const t = app1.subarray(6);
  const le = t.subarray(0, 2).toString('latin1') === 'II';
  const u16 = (o: number) => (le ? t.readUInt16LE(o) : t.readUInt16BE(o));
  const u32 = (o: number) => (le ? t.readUInt32LE(o) : t.readUInt32BE(o));
  try {
    const ifd = u32(4);
    const n = u16(ifd);
    for (let i = 0; i < n; i++) {
      const e = ifd + 2 + i * 12;
      if (u16(e) === 0x0112) {
        const v = u16(e + 8);
        return v >= 1 && v <= 8 ? v : null;
      }
    }
  } catch {
    return null; // a damaged EXIF block: no orientation
  }
  return null;
}

/** An APP1 segment holding only the orientation (big-endian TIFF, one IFD entry). */
function orientationSegment(v: number): Buffer {
  const tiff = Buffer.alloc(26);
  tiff.write('MM', 0, 'latin1');
  tiff.writeUInt16BE(42, 2);
  tiff.writeUInt32BE(8, 4); // IFD0 right after the header
  tiff.writeUInt16BE(1, 8); // one entry
  tiff.writeUInt16BE(0x0112, 10); // Orientation
  tiff.writeUInt16BE(3, 12); // SHORT
  tiff.writeUInt32BE(1, 14); // count
  tiff.writeUInt16BE(v, 18); // value (left-justified in the 4-byte field)
  tiff.writeUInt32BE(0, 22); // no next IFD
  const payload = Buffer.concat([Buffer.from('Exif\0\0', 'latin1'), tiff]);
  const head = Buffer.alloc(4);
  head.writeUInt16BE(0xffe1, 0);
  head.writeUInt16BE(payload.length + 2, 2);
  return Buffer.concat([head, payload]);
}

/**
 * Keeps what decodes the picture (tables, frames, scans, JFIF, ICC colour profile, Adobe colour marker) and
 * drops APP1 (EXIF/XMP), APP3–APP13, APP15 and comments. Throws on a file that isn't a well-formed JPEG.
 */
export function stripJpeg(buf: Buffer): Buffer {
  if (buf[0] !== 0xff || buf[1] !== 0xd8) throw new Error('not a jpeg');
  const out: Buffer[] = [buf.subarray(0, 2)];
  let orientation: number | null = null;
  let i = 2;
  while (i < buf.length) {
    if (buf[i] !== 0xff) throw new Error('bad jpeg marker');
    const marker = buf[i + 1];
    if (marker === 0xff) {
      i++; // fill byte
      continue;
    }
    if (marker === 0xda) {
      // Start of scan: the compressed picture follows; copy everything from here unchanged.
      out.push(buf.subarray(i));
      break;
    }
    if (marker === 0xd9) {
      out.push(buf.subarray(i, i + 2));
      break;
    }
    if (marker >= 0xd0 && marker <= 0xd7) {
      out.push(buf.subarray(i, i + 2));
      i += 2;
      continue;
    }
    if (i + 4 > buf.length) throw new Error('truncated jpeg');
    const len = buf.readUInt16BE(i + 2);
    const end = i + 2 + len;
    if (len < 2 || end > buf.length) throw new Error('truncated jpeg');
    const payload = buf.subarray(i + 4, end);
    const drop = marker === 0xe1 || (marker >= 0xe3 && marker <= 0xed) || marker === 0xef || marker === 0xfe;
    if (marker === 0xe1 && orientation === null) orientation = exifOrientation(payload);
    if (!drop) out.push(buf.subarray(i, end));
    i = end;
  }
  if (orientation && orientation !== 1) {
    // Right after SOI (and JFIF, when it is first): readers expect APP0 then APP1.
    const afterSoi = out[1] && out[1][1] === 0xe0 ? 2 : 1;
    out.splice(afterSoi, 0, orientationSegment(orientation));
  }
  return Buffer.concat(out);
}

// ───────────── PNG ─────────────

const PNG_DROP = new Set(['eXIf', 'tEXt', 'zTXt', 'iTXt', 'tIME']);

/** Drops the text, EXIF and time chunks; every other chunk is copied unchanged. */
export function stripPng(buf: Buffer): Buffer {
  const out: Buffer[] = [buf.subarray(0, 8)];
  let i = 8;
  while (i + 12 <= buf.length) {
    const len = buf.readUInt32BE(i);
    const type = buf.subarray(i + 4, i + 8).toString('latin1');
    const end = i + 12 + len;
    if (end > buf.length) throw new Error('truncated png');
    if (!PNG_DROP.has(type)) out.push(buf.subarray(i, end));
    i = end;
    if (type === 'IEND') break;
  }
  return Buffer.concat(out);
}

/** The bytes to store: metadata removed from photos, PDFs unchanged. */
export function cleanFile(buf: Buffer, mime: RxMime): Buffer {
  if (mime === 'image/jpeg') return stripJpeg(buf);
  if (mime === 'image/png') return stripPng(buf);
  return buf;
}
