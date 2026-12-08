/**
 * Medicine safety workflow (spec §7.6), split between two roles so no one person can put a
 * medicine in front of patients:
 *   admin               drafts, edits, submits for review, retires
 *   pharmacist_reviewer approves or sends back (with a note), retires; reviews prescription uploads
 * Patients only ever see `approved`, non-prescription items (GET /medicine/suggestions).
 * Every write — and every look at a patient's prescription — is audit-logged.
 */
import { Router } from 'express';
import { z } from 'zod';
import type { MedicineStatus } from '@prisma/client';
import { prisma } from '../lib/prisma';
import { asyncHandler, HttpError } from '../lib/errors';
import { requireAuth, requireRole } from '../middleware/auth';
import { audit } from '../lib/audit';
import { decrypt } from '../lib/crypto';

export const staffRouter = Router();
const staff = [requireAuth, requireRole('admin', 'pharmacist_reviewer')];
const adminOnly = [requireAuth, requireRole('admin')];
const reviewerOnly = [requireAuth, requireRole('pharmacist_reviewer')];
const uuid = z.string().uuid();

const list = (max: number) => z.array(z.string().trim().min(1).max(80)).max(max).default([]);
const medicineBody = z.object({
  name: z.string().trim().min(2).max(120),
  category: z.string().trim().min(2).max(60),
  description: z.string().trim().min(10).max(600),
  minAge: z.number().int().min(1).max(120).default(18),
  interactsWith: list(30),
  contraindicatedAllergies: list(30),
  isPrescriptionOnly: z.boolean().default(false),
  disclaimer: z.string().trim().min(5).max(300).default('Check with a pharmacist or doctor first.'),
});

const medicineDto = (m: {
  id: string; name: string; category: string; description: string; minAge: number; interactsWith: string[]; contraindicatedAllergies: string[];
  isPrescriptionOnly: boolean; disclaimer: string; status: MedicineStatus; reviewedAt: Date | null; reviewNote: string | null; updatedAt: Date;
  reviewedBy?: { email: string } | null;
}) => ({
  id: m.id, name: m.name, category: m.category, description: m.description, minAge: m.minAge, interactsWith: m.interactsWith,
  contraindicatedAllergies: m.contraindicatedAllergies, isPrescriptionOnly: m.isPrescriptionOnly, disclaimer: m.disclaimer,
  status: m.status, reviewedAt: m.reviewedAt, reviewedBy: m.reviewedBy?.email ?? null, reviewNote: m.reviewNote, updatedAt: m.updatedAt,
});

async function findMedicine(id: string) {
  const m = await prisma.medicineLibrary.findFirst({ where: { id, deletedAt: null } });
  if (!m) throw new HttpError(404, 'Medicine not found', 'not_found');
  return m;
}

/** Move a medicine between states, refusing any transition the workflow doesn't allow. */
async function transition(id: string, from: MedicineStatus[], data: Parameters<typeof prisma.medicineLibrary.update>[0]['data']) {
  const m = await findMedicine(id);
  if (!from.includes(m.status)) throw new HttpError(409, `Not allowed while the medicine is ${m.status.replace('_', ' ')}`, 'bad_state');
  return prisma.medicineLibrary.update({ where: { id }, data, include: { reviewedBy: { select: { email: true } } } });
}

// ───────────── Medicine library ─────────────

staffRouter.get(
  '/admin/medicine-library',
  ...staff,
  asyncHandler(async (req, res) => {
    const { status } = z.object({ status: z.enum(['draft', 'in_review', 'approved', 'retired']).optional() }).parse(req.query);
    const rows = await prisma.medicineLibrary.findMany({
      where: { deletedAt: null, ...(status ? { status } : {}) },
      orderBy: [{ status: 'asc' }, { name: 'asc' }],
      include: { reviewedBy: { select: { email: true } } },
    });
    res.json(rows.map(medicineDto));
  }),
);

staffRouter.post(
  '/admin/medicine-library',
  ...adminOnly,
  asyncHandler(async (req, res) => {
    const body = medicineBody.parse(req.body);
    const m = await prisma.medicineLibrary.create({ data: { ...body, status: 'draft' }, include: { reviewedBy: { select: { email: true } } } });
    await audit(req, 'medicine.create', 'medicine_library', m.id, { name: m.name });
    res.status(201).json(medicineDto(m));
  }),
);

staffRouter.put(
  '/admin/medicine-library/:id',
  ...adminOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const body = medicineBody.parse(req.body);
    // Only drafts are editable: an approved item must be retired and re-drafted, so nothing reaches
    // patients without a fresh review.
    const m = await transition(id, ['draft'], body);
    await audit(req, 'medicine.update', 'medicine_library', id, { name: m.name });
    res.json(medicineDto(m));
  }),
);

staffRouter.post(
  '/admin/medicine-library/:id/submit-review',
  ...adminOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const m = await transition(id, ['draft'], { status: 'in_review', reviewNote: null });
    await audit(req, 'medicine.submit_review', 'medicine_library', id, { name: m.name });
    res.json(medicineDto(m));
  }),
);

staffRouter.post(
  '/admin/medicine-library/:id/approve',
  ...reviewerOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const current = await findMedicine(id);
    if (current.isPrescriptionOnly) throw new HttpError(409, 'Prescription-only medicines are never suggested to patients', 'prescription_only');
    const m = await transition(id, ['in_review'], { status: 'approved', reviewedById: req.user!.id, reviewedAt: new Date(), reviewNote: null });
    await audit(req, 'medicine.approve', 'medicine_library', id, { name: m.name });
    res.json(medicineDto(m));
  }),
);

staffRouter.post(
  '/admin/medicine-library/:id/return',
  ...reviewerOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const { note } = z.object({ note: z.string().trim().min(3, 'Say what needs changing').max(500) }).parse(req.body);
    const m = await transition(id, ['in_review'], { status: 'draft', reviewNote: note, reviewedById: req.user!.id, reviewedAt: new Date() });
    await audit(req, 'medicine.return', 'medicine_library', id, { name: m.name, note });
    res.json(medicineDto(m));
  }),
);

staffRouter.post(
  '/admin/medicine-library/:id/retire',
  ...staff,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const m = await transition(id, ['draft', 'in_review', 'approved'], { status: 'retired' });
    await audit(req, 'medicine.retire', 'medicine_library', id, { name: m.name });
    res.json(medicineDto(m));
  }),
);

staffRouter.post(
  '/admin/medicine-library/:id/redraft',
  ...adminOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const m = await transition(id, ['retired'], { status: 'draft', reviewedById: null, reviewedAt: null });
    await audit(req, 'medicine.redraft', 'medicine_library', id, { name: m.name });
    res.json(medicineDto(m));
  }),
);

// ───────────── Prescription uploads (pharmacist only) ─────────────
// The reviewer sees only what's needed to confirm doses: first name, age, the medicines the patient
// listed and their reminder times. Never journals, chats or answers.

staffRouter.get(
  '/admin/prescription-reviews',
  ...reviewerOnly,
  asyncHandler(async (req, res) => {
    const { status } = z.object({ status: z.enum(['pending', 'reviewed']).default('pending') }).parse(req.query);
    const rows = await prisma.prescriptionUpload.findMany({
      where: { reviewedAt: status === 'pending' ? null : { not: null } },
      orderBy: { createdAt: status === 'pending' ? 'asc' : 'desc' },
      take: 100,
      select: {
        id: true, filename: true, mimeType: true, sizeBytes: true, createdAt: true, reviewedAt: true, reviewNote: true,
        user: {
          select: {
            profile: { select: { displayName: true, age: true } },
            currentMedicines: { select: { name: true } },
            prescriptions: { where: { active: true }, select: { name: true, doseText: true, schedule: true } },
          },
        },
      },
    });
    res.json(
      rows.map((r) => ({
        id: r.id, filename: r.filename, mimeType: r.mimeType, sizeBytes: r.sizeBytes, createdAt: r.createdAt, reviewedAt: r.reviewedAt, reviewNote: r.reviewNote,
        patient: {
          firstName: r.user.profile?.displayName?.trim().split(/\s+/)[0] ?? 'Patient',
          age: r.user.profile?.age ?? null,
          medicines: r.user.currentMedicines.map((m) => m.name),
          reminders: r.user.prescriptions.map((p) => ({ name: p.name, doseText: p.doseText, times: ((p.schedule ?? {}) as { times?: string[] }).times ?? [] })),
        },
      })),
    );
  }),
);

staffRouter.get(
  '/admin/prescription-reviews/:id/file',
  ...reviewerOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const r = await prisma.prescriptionUpload.findUnique({ where: { id } });
    if (!r) throw new HttpError(404, 'Not found', 'not_found');
    await audit(req, 'prescription.view', 'prescription_upload', id, { userId: r.userId });
    res
      .set({ 'Content-Type': r.mimeType, 'Content-Disposition': `inline; filename="${encodeURIComponent(r.filename)}"`, 'Cache-Control': 'no-store' })
      .send(Buffer.from(decrypt(r.data), 'base64'));
  }),
);

staffRouter.post(
  '/admin/prescription-reviews/:id',
  ...reviewerOnly,
  asyncHandler(async (req, res) => {
    const id = uuid.parse(req.params.id);
    const { note } = z.object({ note: z.string().trim().max(500).optional() }).parse(req.body ?? {});
    const r = await prisma.prescriptionUpload.findUnique({ where: { id } });
    if (!r) throw new HttpError(404, 'Not found', 'not_found');
    const updated = await prisma.prescriptionUpload.update({
      where: { id },
      data: { reviewedAt: new Date(), reviewedById: req.user!.id, reviewNote: note || null },
      select: { id: true, reviewedAt: true, reviewNote: true },
    });
    await audit(req, 'prescription.review', 'prescription_upload', id, { userId: r.userId, withNote: !!note });
    res.json(updated);
  }),
);
