// Prescription scanning, phase 3: upload, private storage, reading (fake Gemini), review and confirm.
// No real photos and no real Gemini here: the reader is a fake that returns what each test needs.
import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import { randomUUID } from 'crypto';
import { prisma } from '../../src/lib/prisma';
import { addDays, dateOnly, localParts, ymd } from '../../src/lib/time';
import { storage } from '../../src/lib/storage';
import { setReader, type PrescriptionReader, type Reading } from '../../src/lib/rxReader';
import { runScanPhotoCleanup, scanJobs } from '../../src/routes/prescriptionScans';
import { sentPushes } from '../../src/lib/push';
import { exportMyData } from '../../src/lib/myData';
import { env } from '../../src/lib/env';
import { api, createStaff, registerPatient, resetDb } from '../helpers';
import { testHeic, testJpeg, testPdf, testPng } from '../rxTestFiles';

type Tok = { accessToken: string; user: { id: string } };
const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });
const settle = () => Promise.all([...scanJobs]);
/** Courses start tomorrow (Dhaka), so every reminder they get is still ahead. */
const day = (n: number) => ymd(addDays(dateOnly(localParts('Asia/Dhaka').date), n + 1));
const START = day(0);

const line = (m: Partial<Reading['medicines'][number]> = {}): Reading['medicines'][number] => ({
  name_as_written: 'Tab. A', form: 'tablet', strength_as_written: '50 mg', dose_as_written: '1', frequency_as_written: '1+0+1',
  meal_as_written: 'খাবারের পরে', duration_as_written: '৭ দিন', instructions_as_written: '',
  confidence: { name: 0.95, dose: 0.95, frequency: 0.95, meal: 0.95, duration: 0.95 }, region: { page: 1, x: 0.1, y: 0.3, w: 0.7, h: 0.05 }, ...m,
});
const reading = (medicines: Reading['medicines'], over: Partial<Reading> = {}): Reading => ({
  is_prescription: true, doctor_name_as_written: 'Dr. Rahman', date_as_written: '18/12/2026', unreadable_lines: 0, medicines, ...over,
});

/** The definition-of-done prescription: Tab. A 1+0+1 খাবারের পরে ৭ দিন, Tab. B 0+0+1 চলবে (strength unsure). */
const DOD = reading([
  line(),
  line({ name_as_written: 'Tab. B', strength_as_written: '', frequency_as_written: '0+0+1', meal_as_written: '', duration_as_written: 'চলবে', confidence: { name: 0.9, dose: 0.9, frequency: 0.9, meal: 0.9, duration: 0.65 } }),
]);

class FakeReader implements PrescriptionReader {
  calls = 0;
  answers: unknown[] = [];
  pagesSeen: { mime: string; data: Buffer }[][] = [];
  async read(pages: { mime: string; data: Buffer }[]) {
    this.calls++;
    this.pagesSeen.push(pages);
    const next = this.answers.length > 1 ? this.answers.shift() : this.answers[0];
    if (next instanceof Error) throw next;
    return { json: next, model: 'fake-vision', modelVersion: 'fake-1' };
  }
}
const reader = new FakeReader();

async function consentingPatient() {
  const p = (await registerPatient()) as Tok;
  await api().put('/api/v1/me/medicine-settings').set(as(p)).send({ scanConsent: true }).expect(200);
  return p;
}

const upload = (p: Tok, files: { buf: Buffer; name?: string; type?: string }[], clientScanId = randomUUID()) => {
  let r = api().post('/api/v1/medicine/prescription-scans').set(as(p)).field('clientScanId', clientScanId);
  for (const f of files) r = r.attach('images', f.buf, { filename: f.name ?? 'IMG_20261218_Rahim_Prescription.jpg', contentType: f.type ?? 'image/jpeg' });
  return r;
};

async function readyScan(p: Tok, answer: unknown = DOD) {
  reader.answers = [answer];
  const res = await upload(p, [{ buf: testJpeg() }]).expect(202);
  await settle();
  const got = await api().get(`/api/v1/medicine/prescription-scans/${res.body.id}`).set(as(p)).expect(200);
  return got.body;
}

const storedCount = (userId: string) => prisma.storedFile.count({ where: { key: { startsWith: `prescriptions/${userId}/` } } });

beforeAll(async () => {
  await resetDb();
  setReader(reader);
});
afterEach(() => {
  reader.calls = 0;
  reader.answers = [];
  reader.pagesSeen = [];
  vi.restoreAllMocks();
});
afterAll(() => setReader(undefined));

describe('upload → reading → review', () => {
  it('upload answers at once with "processing"; the reading lands as needs_review with flags; no medicine or reminder exists', async () => {
    const p = await consentingPatient();
    reader.answers = [DOD];
    const res = await upload(p, [{ buf: testJpeg() }]).expect(202);
    expect(res.body).toMatchObject({ status: 'processing', pages: 1, draft: null });
    expect(res.headers['cache-control']).toBe('private, no-store');

    await settle();
    const scan = await api().get(`/api/v1/medicine/prescription-scans/${res.body.id}`).set(as(p)).expect(200);
    expect(scan.body.status).toBe('needs_review');
    expect(scan.body.draft).toMatchObject({ doctorName: 'Dr. Rahman', prescribedOn: '2026-12-18', unreadableLines: 0 });
    const [a, b] = scan.body.draft.medicines;
    expect(a).toMatchObject({ name: 'Tab. A', form: 'tablet', strengthText: '50 mg', doseText: '1', flags: [], region: { page: 1 } });
    expect(a.phases[0]).toMatchObject({ slots: { morning: '1', night: '1' }, meal: 'after', duration: { n: 7, unit: 'day' } });
    expect(b).toMatchObject({ name: 'Tab. B', doseText: '1' });
    expect(b.flags.sort()).toEqual(['duration', 'strength']); // unsure "চলবে" and no strength written
    expect(b.phases[0]).toMatchObject({ slots: { night: '1' }, duration: null });

    // Read, not acted on: nothing exists until the patient confirms.
    expect(await prisma.userPrescription.count({ where: { userId: p.user.id } })).toBe(0);
    expect(await prisma.medicineReminder.count({ where: { prescription: { userId: p.user.id } } })).toBe(0);
    const row = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: res.body.id } });
    expect(row).toMatchObject({ modelName: 'fake-vision', modelVersion: 'fake-1', attempts: 1 });
    expect(row.extraction).not.toContain('Tab. A'); // stored encrypted
  });

  it('the photo is stored privately under a random key with its metadata removed, and the reader gets that cleaned copy', async () => {
    const p = await consentingPatient();
    reader.answers = [DOD];
    const res = await upload(p, [{ buf: testJpeg(), name: 'Rahim Uddin prescription.jpg' }]).expect(202);
    await settle();
    const row = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: res.body.id } });
    expect(row.imageKeys[0]).toMatch(new RegExp(`^prescriptions/${p.user.id}/[0-9a-f-]{36}\\.jpg$`));
    expect(row.imageKeys[0]).not.toMatch(/Rahim/);
    expect(row.imageMimes).toEqual(['image/jpeg']);
    expect(row.imageSha256[0]).toMatch(/^[0-9a-f]{64}$/);
    const sent = reader.pagesSeen[0][0];
    expect(sent.mime).toBe('image/jpeg');
    expect(sent.data.includes(Buffer.from('GPS-SECRET'))).toBe(false);
  });

  it('up to 3 pages, JPEG / PNG / PDF together', async () => {
    const p = await consentingPatient();
    reader.answers = [DOD];
    const res = await upload(p, [{ buf: testJpeg() }, { buf: testPng(), name: 'p2.png', type: 'image/png' }, { buf: testPdf(1), name: 'p3.pdf', type: 'application/pdf' }]).expect(202);
    expect(res.body.pages).toBe(3);
    await settle();
    expect(reader.pagesSeen[0].map((x) => x.mime)).toEqual(['image/jpeg', 'image/png', 'application/pdf']);
  });

  it('invalid output is retried once; a good second answer still works', async () => {
    const p = await consentingPatient();
    reader.answers = [{ nonsense: true }, DOD];
    const res = await upload(p, [{ buf: testJpeg() }]).expect(202);
    await settle();
    expect(reader.calls).toBe(2);
    expect((await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: res.body.id } })).status).toBe('needs_review');
  });

  it('invalid output twice → failed (invalid_output), nothing created', async () => {
    const p = await consentingPatient();
    reader.answers = [null];
    const res = await upload(p, [{ buf: testJpeg() }]).expect(202);
    await settle();
    expect(reader.calls).toBe(2);
    const scan = await api().get(`/api/v1/medicine/prescription-scans/${res.body.id}`).set(as(p));
    expect(scan.body).toMatchObject({ status: 'failed', errorCode: 'invalid_output', draft: null });
  });

  it('not a prescription → failed with a clear code; nothing read → its own code; reader down → its own code', async () => {
    const p = await consentingPatient();
    expect(await readyScan(p, reading([], { is_prescription: false }))).toMatchObject({ status: 'failed', errorCode: 'not_prescription' });
    expect(await readyScan(p, reading([]))).toMatchObject({ status: 'failed', errorCode: 'nothing_read' });
    expect(await readyScan(p, new Error('quota'))).toMatchObject({ status: 'failed', errorCode: 'reader_error' });
  });

  it('a reading cut off mid-way (serverless stop) is read again when the patient looks', async () => {
    const p = await consentingPatient();
    const key = `prescriptions/${p.user.id}/${randomUUID()}.jpg`;
    await storage().put(key, testJpeg(), { mimeType: 'image/jpeg', userId: p.user.id });
    const scan = await prisma.prescriptionScan.create({ data: { userId: p.user.id, clientScanId: randomUUID(), status: 'processing', attempts: 1, imageKeys: [key], imageMimes: ['image/jpeg'] } });
    await prisma.$executeRaw`UPDATE prescription_scans SET updated_at = (now() AT TIME ZONE 'UTC') - interval '5 minutes' WHERE id = ${scan.id}::uuid`;
    reader.answers = [DOD];
    await api().get(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(200);
    await settle();
    expect(await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: scan.id } })).toMatchObject({ status: 'needs_review', attempts: 2 });
  });

  it('a scan that keeps getting cut off gives up after 3 tries (timeout), never stuck forever', async () => {
    const p = await consentingPatient();
    const scan = await prisma.prescriptionScan.create({ data: { userId: p.user.id, clientScanId: randomUUID(), status: 'processing', attempts: 3 } });
    await prisma.$executeRaw`UPDATE prescription_scans SET updated_at = (now() AT TIME ZONE 'UTC') - interval '5 minutes' WHERE id = ${scan.id}::uuid`;
    await api().get(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(200);
    await settle();
    expect(await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: scan.id } })).toMatchObject({ status: 'failed', errorCode: 'timeout' });
  });

  it('an unexpected error while reading (e.g. a damaged stored file) fails the scan instead of leaving it processing', async () => {
    const p = await consentingPatient();
    reader.answers = [DOD];
    vi.spyOn(storage(), 'get').mockRejectedValueOnce(new Error('cannot decrypt'));
    const res = await upload(p, [{ buf: testJpeg() }]).expect(202);
    await settle();
    expect(await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: res.body.id } })).toMatchObject({ status: 'failed', errorCode: 'internal' });
    expect(reader.calls).toBe(0);
  });
});

describe('upload rules', () => {
  it('scanning needs consent first', async () => {
    const p = (await registerPatient()) as Tok;
    const res = await upload(p, [{ buf: testJpeg() }]).expect(403);
    expect(res.body.error.code).toBe('consent_required');
    expect(await storedCount(p.user.id)).toBe(0);
  });

  it('the type comes from the bytes: a renamed text file, a GIF and HEIC are refused', async () => {
    const p = await consentingPatient();
    expect((await upload(p, [{ buf: Buffer.from('hello'), name: 'x.jpg' }]).expect(415)).body.error.code).toBe('unsupported_type');
    expect((await upload(p, [{ buf: Buffer.from('GIF89a1234567890'), name: 'x.gif', type: 'image/gif' }]).expect(415)).body.error.code).toBe('unsupported_type');
    expect((await upload(p, [{ buf: testHeic(), name: 'x.heic', type: 'image/heic' }]).expect(415)).body.error.code).toBe('heic_not_supported');
    expect((await upload(p, [{ buf: testJpeg().subarray(0, 40) }]).expect(415)).body.error.code).toBe('damaged_file');
    expect(await storedCount(p.user.id)).toBe(0);
  });

  it('too big, too many pages, or none at all', async () => {
    const p = await consentingPatient();
    const big = Buffer.concat([testJpeg(), Buffer.alloc(4 * 1024 * 1024)]);
    expect((await upload(p, [{ buf: big }]).expect(413)).body.error.code).toBe('too_large');
    expect((await upload(p, [1, 2, 3, 4].map(() => ({ buf: testJpeg() }))).expect(400)).body.error.code).toBe('too_many_pages');
    expect((await upload(p, [{ buf: testPdf(4), name: 'x.pdf', type: 'application/pdf' }]).expect(400)).body.error.code).toBe('too_many_pages');
    expect((await upload(p, []).expect(400)).body.error.code).toBe('no_images');
    expect(await storedCount(p.user.id)).toBe(0);
  });

  it('the same clientScanId twice makes one scan and stores the files once', async () => {
    const p = await consentingPatient();
    reader.answers = [DOD];
    const id = randomUUID();
    const first = await upload(p, [{ buf: testJpeg() }], id).expect(202);
    const again = await upload(p, [{ buf: testJpeg() }], id).expect(200);
    await settle();
    expect(again.body.id).toBe(first.body.id);
    expect(await prisma.prescriptionScan.count({ where: { userId: p.user.id } })).toBe(1);
    expect(await storedCount(p.user.id)).toBe(1);
  });

  it('if the database write fails, the stored files are removed (no orphans)', async () => {
    const p = await consentingPatient();
    vi.spyOn(prisma.prescriptionScan, 'create').mockRejectedValueOnce(new Error('db down'));
    vi.spyOn(console, 'error').mockImplementation(() => undefined);
    await upload(p, [{ buf: testJpeg() }, { buf: testPng(), name: 'b.png', type: 'image/png' }]).expect(500);
    expect(await storedCount(p.user.id)).toBe(0);
    expect(await prisma.prescriptionScan.count({ where: { userId: p.user.id } })).toBe(0);
  });
});

describe('confirm: the patient decides', () => {
  const confirmBody = (scan: { draft: { medicines: { id: string; name: string; form: string; strengthText: string; doseText: string; instructionsText: string; phases: unknown }[] } }, checked: Record<number, string[]> = {}) => ({
    startDate: START,
    doctorName: 'Dr. Rahman',
    prescribedOn: '2026-12-18',
    medicines: scan.draft.medicines.map((m, i) => ({
      draftId: m.id, name: m.name, form: m.form, strengthText: m.strengthText, doseText: m.doseText, instructionsText: m.instructionsText, phases: m.phases, confirmed: true, checked: checked[i] ?? [],
    })),
  });

  it('refused while a flagged field is unchecked (and says which), or a card is not marked confirmed', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const res = await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(confirmBody(scan)).expect(422);
    expect(res.body.error).toMatchObject({ code: 'unchecked_fields', draftId: scan.draft.medicines[1].id });
    expect(res.body.error.fields.sort()).toEqual(['duration', 'strength']);

    const notConfirmed = confirmBody(scan, { 1: ['duration', 'strength'] });
    (notConfirmed.medicines[0] as { confirmed: unknown }).confirmed = false;
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(notConfirmed).expect(400);
    expect(await prisma.userPrescription.count({ where: { userId: p.user.id } })).toBe(0);
  });

  it('confirmed: medicines are created as written, with schedule, start and end; the scan is saved', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const body = confirmBody(scan, { 1: ['duration', 'strength'] });
    const res = await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(body).expect(201);
    expect(res.body.scan).toMatchObject({ status: 'confirmed', doctorName: 'Dr. Rahman', prescribedOn: '2026-12-18' });
    expect(res.body.medicines).toEqual([
      expect.objectContaining({ name: 'Tab. A', startDate: START, endDate: day(6) }), // exactly 7 days
      expect.objectContaining({ name: 'Tab. B', startDate: START, endDate: null }), // continues
    ]);
    const rows = await prisma.userPrescription.findMany({ where: { userId: p.user.id }, orderBy: { name: 'asc' } });
    expect(rows[0]).toMatchObject({ source: 'scan', scanId: scan.id, form: 'tablet', strengthText: '50 mg', doseText: '1', status: 'active' });
    expect(rows[1]).toMatchObject({ strengthText: null, doseText: '1' });

    // The reminders came with it, in the patient's time zone: Tab. A after food (08:15, 21:15) for exactly 7 days;
    // Tab. B every night (21:00) for the 14 days made ahead.
    const local = async (id: string) =>
      (await prisma.medicineReminder.findMany({ where: { prescriptionId: id }, orderBy: { scheduledFor: 'asc' } })).map((r) => {
        const l = localParts('Asia/Dhaka', r.scheduledFor);
        return `${l.date} ${String(l.hour).padStart(2, '0')}:${String(l.minute).padStart(2, '0')}`;
      });
    const a = await local(rows[0].id);
    expect(a).toHaveLength(14);
    expect(a.slice(0, 2)).toEqual([`${START} 08:15`, `${START} 21:15`]);
    expect(a.at(-1)).toBe(`${day(6)} 21:15`);
    const b = await local(rows[1].id);
    expect(b).toHaveLength(13); // tomorrow → 13 days from today
    expect(b.every((t) => t.endsWith(' 21:00'))).toBe(true);

    // Twice is refused.
    expect((await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(body).expect(409)).body.error.code).toBe('already_confirmed');
  });

  it('the patient can edit, remove a line, and add one the reader missed; doses are never changed', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const body = confirmBody(scan, { 1: ['duration', 'strength'] });
    body.medicines = [
      { ...body.medicines[0], name: 'Tab. A-plus', doseText: '½ tablet' },
      { name: 'Cap. C', form: 'capsule', strengthText: '20 mg', doseText: '1', instructionsText: '', confirmed: true, checked: [], phases: [{ slots: { morning: '1' }, meal: 'empty', duration: { n: 2, unit: 'week' } }] } as never,
    ];
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(body).expect(201);
    const rows = await prisma.userPrescription.findMany({ where: { userId: p.user.id }, orderBy: { name: 'asc' } });
    expect(rows.map((r) => [r.name, r.doseText])).toEqual([['Cap. C', '1'], ['Tab. A-plus', '½ tablet']]);
  });

  it('a medicine with no dose anywhere is refused', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const body = confirmBody(scan, { 1: ['duration', 'strength'] });
    body.medicines[0] = { ...body.medicines[0], doseText: '', phases: [{ slots: { morning: '', night: '' }, duration: { n: 7, unit: 'day' } }] };
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(body).expect(400);
  });

  it('a card that was not part of the reading is refused', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const body = confirmBody(scan, { 1: ['duration', 'strength'] });
    body.medicines[0].draftId = randomUUID();
    expect((await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(body).expect(400)).body.error.code).toBe('unknown_draft');
  });

  it('with "keep photos" off, the photos are removed as soon as it is saved', async () => {
    const p = await consentingPatient();
    await api().put('/api/v1/me/medicine-settings').set(as(p)).send({ keepPrescriptionPhotos: false }).expect(200);
    const scan = await readyScan(p);
    const res = await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send(confirmBody(scan, { 1: ['duration', 'strength'] })).expect(201);
    expect(res.body.scan).toMatchObject({ photosDeleted: true, pages: 0 });
    expect(await storedCount(p.user.id)).toBe(0);
  });
});

describe('photos, privacy and deleting', () => {
  it('the owner gets a short-lived photo link; it serves the cleaned photo with no-store', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    const link = await api().get(`/api/v1/medicine/prescription-scans/${scan.id}/image-url?page=1`).set(as(p)).expect(200);
    expect(link.body.mimeType).toBe('image/jpeg');
    expect(new Date(link.body.expiresAt).getTime() - Date.now()).toBeLessThanOrEqual(10 * 60_000 + 1000);
    const path = new URL(link.body.url).pathname;
    const img = await api().get(path).buffer(true).parse((res, cb) => {
      const chunks: Buffer[] = [];
      res.on('data', (c: Buffer) => chunks.push(c));
      res.on('end', () => cb(null, Buffer.concat(chunks)));
    }).expect(200);
    expect(img.headers['cache-control']).toBe('private, no-store');
    expect(img.headers['content-type']).toBe('image/jpeg');
    expect((img.body as Buffer).includes(Buffer.from('GPS-SECRET'))).toBe(false);
    await api().get('/api/v1/medicine/prescription-image/not-a-token').expect(404);
  });

  it('another patient and staff get 404 for the scan, its photo link and its confirm; and see none in their list', async () => {
    const a = await consentingPatient();
    const b = await consentingPatient();
    const admin = await createStaff('admin');
    const pharmacist = await createStaff('pharmacist_reviewer');
    const scan = await readyScan(a);
    for (const who of [b, admin, pharmacist]) {
      await api().get(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(who)).expect(404);
      await api().get(`/api/v1/medicine/prescription-scans/${scan.id}/image-url`).set(as(who)).expect(404);
      await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(who)).send({}).expect(404);
      await api().delete(`/api/v1/medicine/prescription-scans/${scan.id}/images`).set(as(who)).expect(404);
    }
    await api().get('/api/v1/medicine/prescription-scans').set(as(admin)).expect(404);
    expect((await api().get('/api/v1/medicine/prescription-scans').set(as(b)).expect(200)).body).toEqual([]);
  });

  it('deleting the photos keeps the medicines', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send({
      startDate: START, medicines: scan.draft.medicines.map((m: { id: string; name: string; doseText: string; phases: unknown }, i: number) => ({ draftId: m.id, name: m.name, doseText: m.doseText, phases: m.phases, confirmed: true, checked: i ? ['duration', 'strength'] : [] })),
    }).expect(201);
    await api().delete(`/api/v1/medicine/prescription-scans/${scan.id}/images`).set(as(p)).expect(204);
    expect(await storedCount(p.user.id)).toBe(0);
    await api().get(`/api/v1/medicine/prescription-scans/${scan.id}/image-url`).set(as(p)).expect(404);
    expect(await prisma.userPrescription.count({ where: { userId: p.user.id, active: true } })).toBe(2);
  });

  it('deleting a saved scan asks what to do with its medicines; stopMedicines=true stops them and their upcoming reminders', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send({
      startDate: START, medicines: scan.draft.medicines.map((m: { id: string; name: string; doseText: string; phases: unknown }, i: number) => ({ draftId: m.id, name: m.name, doseText: m.doseText, phases: m.phases, confirmed: true, checked: i ? ['duration', 'strength'] : [] })),
    }).expect(201);
    const meds = await prisma.userPrescription.findMany({ where: { userId: p.user.id } });
    // Confirming set the reminders; one of them has been answered.
    const set = await prisma.medicineReminder.findMany({ where: { prescriptionId: meds[0].id }, orderBy: { scheduledFor: 'asc' } });
    expect(set.length).toBeGreaterThan(1);
    await prisma.medicineReminder.update({ where: { id: set[0].id }, data: { status: 'taken' } });

    expect((await api().delete(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(400)).body.error.code).toBe('choose_stop_medicines');
    await api().delete(`/api/v1/medicine/prescription-scans/${scan.id}?stopMedicines=true`).set(as(p)).expect(204);
    expect(await prisma.userPrescription.findMany({ where: { userId: p.user.id }, select: { status: true } })).toEqual([{ status: 'stopped' }, { status: 'stopped' }]);
    expect(await prisma.medicineReminder.findMany({ where: { prescriptionId: meds[0].id }, select: { status: true } })).toEqual([{ status: 'taken' }]); // past answers kept
    expect(await storedCount(p.user.id)).toBe(0);
    await api().get(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(404);
  });

  it('a scan still waiting for review can be discarded outright', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    await api().delete(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(204);
    const row = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: scan.id } });
    expect(row).toMatchObject({ status: 'discarded', extraction: null, imageKeys: [] });
    expect(await storedCount(p.user.id)).toBe(0);
  });
});

describe('photos of scans that were never checked', () => {
  const DAY = 86_400_000;
  const age = (id: string, days: number) => prisma.prescriptionScan.update({ where: { id }, data: { createdAt: new Date(Date.now() - days * DAY) } });
  const pushesTo = (id: string) => sentPushes.filter((x) => x.userId === id);

  it('the scan says when its photo will go; a saved scan keeps its photo', async () => {
    const p = await consentingPatient();
    const scan = await readyScan(p);
    expect(new Date(scan.photoExpiresAt).getTime() - new Date(scan.createdAt).getTime()).toBe(30 * DAY);
    await api().post(`/api/v1/medicine/prescription-scans/${scan.id}/confirm`).set(as(p)).send({
      startDate: START, medicines: scan.draft.medicines.map((m: { id: string; name: string; doseText: string; phases: unknown }, i: number) => ({ draftId: m.id, name: m.name, doseText: m.doseText, phases: m.phases, confirmed: true, checked: i ? ['duration', 'strength'] : [] })),
    }).expect(201);
    expect((await api().get(`/api/v1/medicine/prescription-scans/${scan.id}`).set(as(p)).expect(200)).body.photoExpiresAt).toBeNull();
    await age(scan.id, 40);
    await runScanPhotoCleanup();
    expect(await storedCount(p.user.id)).toBe(1); // confirmed: never removed by the cleanup
  });

  it('3 days before: one push (no medicine names), sent once even if the job runs again; at 30 days the photo goes and the reading stays', async () => {
    const p = await consentingPatient();
    const a = await readyScan(p);
    const b = await readyScan(p);
    await age(a.id, 27.5);
    await age(b.id, 28.5); // a missed day still gets its notice
    await runScanPhotoCleanup();
    const mine = pushesTo(p.user.id);
    expect(mine).toHaveLength(1); // one per person, however many scans
    expect(mine[0].msg.data).toEqual({ type: 'prescription_photo_expiring' });
    expect(JSON.stringify(mine[0].msg)).not.toMatch(/Tab\.|Rahman/);
    expect(await prisma.prescriptionScan.count({ where: { id: { in: [a.id, b.id] }, cleanupNoticeAt: { not: null } } })).toBe(2);
    await runScanPhotoCleanup();
    expect(pushesTo(p.user.id)).toHaveLength(1);
    expect(await storedCount(p.user.id)).toBe(2); // nothing deleted yet

    await age(a.id, 30.1);
    const res = await runScanPhotoCleanup();
    expect(res.deleted).toBeGreaterThanOrEqual(1);
    const row = await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: a.id } });
    expect(row).toMatchObject({ status: 'needs_review', imageKeys: [] });
    expect(row.imageDeletedAt).not.toBeNull();
    expect(row.extraction).not.toBeNull(); // what was read stays until the patient discards it
    expect(await storedCount(p.user.id)).toBe(1);
    expect((await api().get(`/api/v1/medicine/prescription-scans/${a.id}`).set(as(p)).expect(200)).body).toMatchObject({ photosDeleted: true, photoExpiresAt: null });
  });

  it('a failed scan is cleaned up the same way; a young scan is left alone', async () => {
    const p = await consentingPatient();
    const failed = await readyScan(p, { is_prescription: false, medicines: [] });
    expect(failed.status).toBe('failed');
    const young = await readyScan(p);
    await age(failed.id, 31);
    await age(young.id, 10);
    await runScanPhotoCleanup();
    expect((await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: failed.id } })).imageKeys).toEqual([]);
    expect((await prisma.prescriptionScan.findUniqueOrThrow({ where: { id: young.id } })).imageKeys).toHaveLength(1);
    expect(pushesTo(p.user.id)).toHaveLength(0); // straight past day 27 in one go: deleted, and nothing to warn about any more
  });

  it('the daily cron runs it', async () => {
        const saved = env.CRON_SECRET;
    try {
      env.CRON_SECRET = 'test-cron-secret-123456';
      const ok = await api().get('/api/v1/internal/cron/daily').set('Authorization', 'Bearer test-cron-secret-123456').expect(200);
      expect(ok.body.scanPhotos).toEqual({ noticed: expect.any(Number), deleted: expect.any(Number) });
    } finally {
      env.CRON_SECRET = saved;
    }
  });

  it('"download my data" includes each scan and what was read, but never the photo', async () => {
    const p = await consentingPatient();
    await readyScan(p);
    const data = await exportMyData(p.user.id);
    expect(data.medicine.prescriptionScans).toHaveLength(1);
    expect(data.medicine.prescriptionScans[0]).toMatchObject({ status: 'needs_review', pages: 1, reading: expect.anything() });
    expect(JSON.stringify(data)).not.toMatch(/prescriptions\//); // no storage keys
  });
});

describe('medicine settings', () => {
  it('defaults (with their own wake-up and bedtime from sign-up), then saved values; consent can be withdrawn', async () => {
    const p = (await registerPatient({ wakeTime: '06:45', bedtime: '22:30' })) as Tok;
    const first = await api().get('/api/v1/me/medicine-settings').set(as(p)).expect(200);
    expect(first.body).toMatchObject({
      dailyTimes: { wake: '06:45', breakfast: '08:00', lunch: '14:00', dinner: '21:00', bedtime: '22:30' },
      mealOffsets: { before: 30, after: 15 }, keepPrescriptionPhotos: true, scanConsentAt: null, timesCheckedAt: null,
    });
    const saved = await api().put('/api/v1/me/medicine-settings').set(as(p)).send({
      dailyTimes: { wake: '07:00', breakfast: '07:30', lunch: '13:30', dinner: '20:30', bedtime: '23:30' }, mealOffsets: { before: 20, after: 10 }, scanConsent: true, timesChecked: true,
    }).expect(200);
    expect(saved.body).toMatchObject({ dailyTimes: { breakfast: '07:30' }, mealOffsets: { before: 20, after: 10 } });
    expect(saved.body.scanConsentAt).not.toBeNull();
    expect(saved.body.timesCheckedAt).not.toBeNull();
    const withdrawn = await api().put('/api/v1/me/medicine-settings').set(as(p)).send({ scanConsent: false }).expect(200);
    expect(withdrawn.body.scanConsentAt).toBeNull();
    await api().put('/api/v1/me/medicine-settings').set(as(p)).send({ dailyTimes: { wake: '7am' } }).expect(400);
  });
});
