// Synthetic test files for prescription scans (no real photos, no real patients).

const seg = (marker: number, payload: Buffer) => {
  const head = Buffer.alloc(4);
  head.writeUInt16BE(0xff00 | marker, 0);
  head.writeUInt16BE(payload.length + 2, 2);
  return Buffer.concat([head, payload]);
};

/** The compressed picture data inside every test JPEG: it must come out byte for byte. */
export const SCAN_DATA = Buffer.from('SCANDATA-the-picture-itself-0123456789', 'latin1');

/** EXIF with an orientation and a GPS block holding a recognisable "location". */
function exif(orientation: number) {
  const tiff = Buffer.alloc(8 + 2 + 2 * 12 + 4 + 20);
  tiff.write('MM', 0, 'latin1');
  tiff.writeUInt16BE(42, 2);
  tiff.writeUInt32BE(8, 4);
  tiff.writeUInt16BE(2, 8);
  // Orientation
  tiff.writeUInt16BE(0x0112, 10);
  tiff.writeUInt16BE(3, 12);
  tiff.writeUInt32BE(1, 14);
  tiff.writeUInt16BE(orientation, 18);
  // GPS IFD pointer
  tiff.writeUInt16BE(0x8825, 22);
  tiff.writeUInt16BE(4, 24);
  tiff.writeUInt32BE(1, 26);
  tiff.writeUInt32BE(38, 30);
  tiff.writeUInt32BE(0, 34);
  tiff.write('GPS-SECRET-PLACE-23N', 38, 'latin1');
  return Buffer.concat([Buffer.from('Exif\0\0', 'latin1'), tiff]);
}

/** A structurally valid JPEG: JFIF, EXIF (orientation + GPS), XMP, a comment, tables, frame, scan. */
export function testJpeg({ orientation = 6 } = {}) {
  return Buffer.concat([
    Buffer.from([0xff, 0xd8]),
    seg(0xe0, Buffer.from('JFIF\0\x01\x01\0\0\x01\0\x01\0\0', 'latin1')),
    seg(0xe1, exif(orientation)),
    seg(0xe1, Buffer.from('http://ns.adobe.com/xap/1.0/\0<x:xmpmeta>Phone XMP-SECRET</x:xmpmeta>', 'latin1')),
    seg(0xed, Buffer.from('Photoshop 3.0\0IPTC-SECRET', 'latin1')),
    seg(0xfe, Buffer.from('COMMENT-SECRET', 'latin1')),
    seg(0xdb, Buffer.alloc(65, 1)),
    seg(0xc0, Buffer.from([8, 0, 16, 0, 16, 1, 1, 0x11, 0])),
    seg(0xda, Buffer.from([1, 1, 0, 0, 0x3f, 0])),
    SCAN_DATA,
    Buffer.from([0xff, 0xd9]),
  ]);
}

const crcTable = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc32 = (b: Buffer) => {
  let c = 0xffffffff;
  for (const x of b) c = crcTable[(c ^ x) & 0xff] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
};
const chunk = (type: string, data: Buffer) => {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
};

/** A PNG with text, EXIF and time chunks around the picture chunks. */
export function testPng() {
  return Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk('IHDR', Buffer.from([0, 0, 0, 1, 0, 0, 0, 1, 8, 2, 0, 0, 0])),
    chunk('tEXt', Buffer.from('Author\0PNG-TEXT-SECRET', 'latin1')),
    chunk('eXIf', Buffer.from('MM\0*PNG-EXIF-SECRET', 'latin1')),
    chunk('tIME', Buffer.from([7, 234, 12, 19, 10, 0, 0])),
    chunk('IDAT', Buffer.from('PNG-PIXELS', 'latin1')),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

export const testPdf = (pages = 1) =>
  Buffer.from(`%PDF-1.4\n${Array.from({ length: pages }, (_, i) => `${i + 3} 0 obj << /Type /Page >> endobj`).join('\n')}\n1 0 obj << /Type /Pages >> endobj\n%%EOF`, 'latin1');

export const testHeic = () => Buffer.concat([Buffer.from([0, 0, 0, 24]), Buffer.from('ftypheic', 'latin1'), Buffer.alloc(16)]);
