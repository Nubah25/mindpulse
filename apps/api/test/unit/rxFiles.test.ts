import { describe, expect, it } from 'vitest';
import { cleanFile, exifOrientation, pdfPageCount, sniff, stripJpeg, stripPng } from '../../src/lib/rxFiles';
import { buildExtraction, readingSchema, withDeadline, type Reading } from '../../src/lib/rxReader';
import { parseWrittenDate } from '../../src/lib/rxParser';
import { SCAN_DATA, testHeic, testJpeg, testPdf, testPng } from '../rxTestFiles';

const has = (b: Buffer, s: string) => b.includes(Buffer.from(s, 'latin1'));

describe('prescription files: real type from the bytes', () => {
  it('recognises JPEG, PNG, PDF and HEIC; anything else is null', () => {
    expect(sniff(testJpeg())).toBe('image/jpeg');
    expect(sniff(testPng())).toBe('image/png');
    expect(sniff(testPdf())).toBe('application/pdf');
    expect(sniff(testHeic())).toBe('image/heic');
    expect(sniff(Buffer.from('<html>not a photo</html>'))).toBeNull();
    expect(sniff(Buffer.from('GIF89a......'))).toBeNull();
  });

  it('counts PDF pages (not the page tree)', () => {
    expect(pdfPageCount(testPdf(1))).toBe(1);
    expect(pdfPageCount(testPdf(4))).toBe(4);
  });
});

describe('prescription files: metadata removed, picture unchanged', () => {
  it('JPEG: EXIF (GPS), XMP, IPTC and comments are gone; the scan data is byte for byte the same', () => {
    const before = testJpeg({ orientation: 6 });
    const after = stripJpeg(before);
    for (const secret of ['GPS-SECRET', 'XMP-SECRET', 'IPTC-SECRET', 'COMMENT-SECRET']) expect(has(after, secret), secret).toBe(false);
    expect(after.subarray(after.length - SCAN_DATA.length - 2 - 8)).toEqual(before.subarray(before.length - SCAN_DATA.length - 2 - 8));
    expect(has(after, 'JFIF')).toBe(true);
  });

  it('JPEG: the orientation is kept on its own, so the photo still shows the right way up', () => {
    const after = stripJpeg(testJpeg({ orientation: 6 }));
    // SOI, APP0 (JFIF), then the new APP1 with only the orientation.
    expect(after.readUInt16BE(2)).toBe(0xffe0);
    const app1At = 4 + after.readUInt16BE(4);
    expect(after.readUInt16BE(app1At)).toBe(0xffe1);
    const len = after.readUInt16BE(app1At + 2);
    expect(exifOrientation(after.subarray(app1At + 4, app1At + 2 + len))).toBe(6);
  });

  it('JPEG: upright photos get no EXIF at all', () => {
    const after = stripJpeg(testJpeg({ orientation: 1 }));
    expect(has(after, 'Exif')).toBe(false);
  });

  it('a damaged JPEG is refused, not stored half-cleaned', () => {
    const bad = testJpeg().subarray(0, 30);
    expect(() => stripJpeg(bad)).toThrow();
  });

  it('PNG: text, EXIF and time chunks are gone; the picture chunks stay', () => {
    const after = stripPng(testPng());
    for (const secret of ['PNG-TEXT-SECRET', 'PNG-EXIF-SECRET', 'tIME']) expect(has(after, secret), secret).toBe(false);
    expect(has(after, 'PNG-PIXELS')).toBe(true);
    expect(has(after, 'IEND')).toBe(true);
  });

  it('PDFs are stored as they are', () => {
    const pdf = testPdf();
    expect(cleanFile(pdf, 'application/pdf')).toBe(pdf);
  });
});

const reading = (meds: Partial<Reading['medicines'][number]>[], over: Partial<Reading> = {}): Reading => ({
  is_prescription: true, doctor_name_as_written: 'Dr. X', date_as_written: '18/12/2026', unreadable_lines: 0,
  medicines: meds.map((m) => ({
    name_as_written: 'Tab. A', form: 'tablet', strength_as_written: '50 mg', dose_as_written: '1', frequency_as_written: '1+0+1',
    meal_as_written: 'খাবারের পরে', duration_as_written: '৭ দিন', instructions_as_written: '',
    confidence: { name: 0.95, dose: 0.95, frequency: 0.95, meal: 0.95, duration: 0.95 }, ...m,
  })),
  ...over,
});

describe('review cards from a reading', () => {
  it('a clear line has no flags and the parser\'s schedule; values are copied as written', () => {
    const ex = buildExtraction(reading([{}]));
    expect(ex.medicines[0]).toMatchObject({ name: 'Tab. A', form: 'tablet', strengthText: '50 mg', doseText: '1', flags: [] });
    expect(ex.medicines[0].phases![0]).toMatchObject({ slots: { morning: '1', night: '1' }, meal: 'after', duration: { n: 7, unit: 'day' } });
    expect(ex).toMatchObject({ doctorName: 'Dr. X', prescribedOn: '2026-12-18' });
  });

  it('anything below 0.8 confidence, or left empty, is flagged', () => {
    const ex = buildExtraction(reading([{ confidence: { name: 0.5, dose: 0.6, frequency: 0.7, meal: 0.5, duration: 0.4 }, strength_as_written: '' }]));
    expect(ex.medicines[0].flags.sort()).toEqual(['dose', 'duration', 'frequency', 'meal', 'name', 'strength']);
  });

  it('no dose anywhere (no dose text, no numbers in the pattern) → the dose is flagged', () => {
    expect(buildExtraction(reading([{ dose_as_written: '', frequency_as_written: 'BD' }])).medicines[0].flags).toContain('dose');
    expect(buildExtraction(reading([{ dose_as_written: '', frequency_as_written: '1+0+1' }])).medicines[0].flags).not.toContain('dose');
  });

  // Seen with the real reader: the pattern in the dose field. The same text, read as the pattern it is.
  it('a pattern in the dose field: moved to the schedule when the frequency is empty, dropped when it repeats the frequency', () => {
    const moved = buildExtraction(reading([{ dose_as_written: '১+০+১', frequency_as_written: '' }])).medicines[0];
    expect(moved).toMatchObject({ doseText: '', flags: [] });
    expect(moved.phases![0].slots).toEqual({ morning: '১', night: '১' });
    const twice = buildExtraction(reading([{ dose_as_written: '1+0+1', frequency_as_written: '1+0+1' }])).medicines[0];
    expect(twice).toMatchObject({ doseText: '', flags: [] });
    expect(twice.phases![0].slots).toEqual({ morning: '1', night: '1' });
    // A real dose, or a pattern next to a different frequency, is left exactly as read.
    expect(buildExtraction(reading([{ dose_as_written: '1 tab', frequency_as_written: 'BD' }])).medicines[0].doseText).toBe('1 tab');
    expect(buildExtraction(reading([{ dose_as_written: '1+0+1', frequency_as_written: '0+0+1' }])).medicines[0].doseText).toBe('1+0+1');
  });

  it('a reading that never answers is given up when the time is up, even if the client ignores the abort', async () => {
    const never = new Promise<string>(() => {});
    await expect(withDeadline(AbortSignal.timeout(20), never)).rejects.toThrow('aborted');
    await expect(withDeadline(AbortSignal.timeout(1000), Promise.resolve('read'))).resolves.toBe('read');
  });

  it('the reading schema refuses anything extra or out of range (e.g. a patient name)', () => {
    expect(readingSchema.safeParse({ ...reading([{}]), patient_name: 'Someone' }).success).toBe(false);
    const r = reading([{}]);
    r.medicines[0].confidence.name = 3;
    expect(readingSchema.safeParse(r).success).toBe(false);
  });
});

describe('prescription date as written', () => {
  it.each([
    ['18/12/2026', '2026-12-18'],
    ['১৮-১২-২৬', '2026-12-18'],
    ['Date: 18.12.2026', '2026-12-18'],
    ['18 Dec 2026', '2026-12-18'],
    ['Dec 18, 2026', '2026-12-18'],
    ['তারিখ: ০৫/০১/২০২৭', '2027-01-05'],
  ])('%s', (w, d) => expect(parseWrittenDate(w)).toBe(d));

  it.each(['', '31/02/2026', 'yesterday', '13/13/2026'])('%s → null (never guessed)', (w) => expect(parseWrittenDate(w)).toBeNull());
});
