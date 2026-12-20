// Prescription scanning, phase 2: medicines typed in by hand get the new schedule fields, and keep working
// exactly as before (same times, same reminders, same Taken / Skip).
import { beforeAll, describe, expect, it } from 'vitest';
import { prisma } from '../../src/lib/prisma';
import { localParts } from '../../src/lib/time';
import { phasesFromTimes, phasesSchema } from '../../src/lib/rxSchedule';
import { api, registerPatient, resetDb } from '../helpers';

const as = (t: { accessToken: string }) => ({ Authorization: `Bearer ${t.accessToken}` });

beforeAll(async () => {
  await resetDb();
});

describe('manual medicines: the phase model', () => {
  it('adding one stores a single daily phase at its times, from today, with no end; reminders work as before', async () => {
    const p = await registerPatient();
    const created = await api().post('/api/v1/medicine/prescriptions').set(as(p)).send({ name: 'Sertraline', doseText: '50 mg', times: ['20:00', '08:00'], note: 'After breakfast' });
    expect(created.status).toBe(201);
    expect(created.body).toMatchObject({ name: 'Sertraline', doseText: '50 mg', times: ['08:00', '20:00'], note: 'After breakfast' }); // the response is unchanged

    const row = await prisma.userPrescription.findUniqueOrThrow({ where: { id: created.body.id } });
    expect(row).toMatchObject({ source: 'manual', status: 'active', scanId: null, endDate: null, doseText: '50 mg' });
    expect(row.phases).toEqual(phasesFromTimes(['08:00', '20:00']));
    expect(phasesSchema.safeParse(row.phases).success).toBe(true);
    expect(row.startDate!.toISOString().slice(0, 10)).toBe(localParts('Asia/Dhaka').date);

    const today = await api().get('/api/v1/medicine/today').set(as(p));
    expect(today.body.doses.map((d: { time: string }) => d.time)).toEqual(['08:00', '20:00']);
  });

  it('editing rewrites the phase to the new times; deleting marks it stopped and keeps the row', async () => {
    const p = await registerPatient();
    const { body } = await api().post('/api/v1/medicine/prescriptions').set(as(p)).send({ name: 'Vit D', times: ['09:00'] });
    await api().put(`/api/v1/medicine/prescriptions/${body.id}`).set(as(p)).send({ name: 'Vit D', times: ['21:00'] }).expect(200);
    expect((await prisma.userPrescription.findUniqueOrThrow({ where: { id: body.id } })).phases).toEqual(phasesFromTimes(['21:00']));

    await api().delete(`/api/v1/medicine/prescriptions/${body.id}`).set(as(p)).expect(204);
    expect(await prisma.userPrescription.findUniqueOrThrow({ where: { id: body.id } })).toMatchObject({ active: false, status: 'stopped' });
  });

  it('deleting a scan never deletes the medicines confirmed from it (the link is cleared)', async () => {
    const p = await registerPatient();
    const scan = await prisma.prescriptionScan.create({ data: { userId: p.user.id, clientScanId: crypto.randomUUID(), status: 'confirmed' } });
    const rx = await prisma.userPrescription.create({
      data: { userId: p.user.id, name: 'Tab. A', doseText: '1', schedule: { times: [] }, source: 'scan', scanId: scan.id, phases: [], startDate: new Date('2026-12-20') },
    });
    await prisma.prescriptionScan.delete({ where: { id: scan.id } });
    expect(await prisma.userPrescription.findUniqueOrThrow({ where: { id: rx.id } })).toMatchObject({ scanId: null, source: 'scan' });
  });

  it('one scan per client id for each person (a retried upload never makes two)', async () => {
    const p = await registerPatient();
    const clientScanId = crypto.randomUUID();
    await prisma.prescriptionScan.create({ data: { userId: p.user.id, clientScanId } });
    await expect(prisma.prescriptionScan.create({ data: { userId: p.user.id, clientScanId } })).rejects.toMatchObject({ code: 'P2002' });
  });
});
