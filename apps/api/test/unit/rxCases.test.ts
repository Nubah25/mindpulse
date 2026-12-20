// The 20 synthetic prescriptions, offline: what is written on each must give the schedule a person would
// expect, and the gaps on it must be flagged. The same fixtures are read by the real model in scripts/rx-eval.ts.
import fs from 'fs';
import { describe, expect, it } from 'vitest';
import { buildExtraction, readingSchema } from '../../src/lib/rxReader';
import { phasesSchema } from '../../src/lib/rxSchedule';
import { caseFiles, compactPhase, fullExpected, nameMatches, nameSimilarity, pairLines, perfectReading, rxCases } from '../rxCases';

const cases = rxCases();

describe('synthetic prescriptions: the fixtures', () => {
  it('there are 20, each with its image(s)', () => {
    expect(cases).toHaveLength(20);
    expect(new Set(cases.map((c) => c.id)).size).toBe(20);
    for (const c of cases) for (const f of caseFiles(c)) expect(fs.existsSync(f.file), f.file).toBe(true);
  });

  it('a perfect reading of each passes the strict reading schema', () => {
    for (const c of cases) expect(readingSchema.safeParse(perfectReading(c)).success, c.id).toBe(true);
  });
});

describe('synthetic prescriptions: schedules from what is written', () => {
  for (const c of cases.filter((x) => x.medicines.length)) {
    it(`${c.id}: ${c.title}`, () => {
      const ex = buildExtraction(perfectReading(c));
      c.medicines.forEach((m, i) => {
        const d = ex.medicines[i];
        expect(d.name).toBe(m.written.name); // copied, never changed
        expect(d.doseText).toBe(m.written.dose.trim());
        if (m.schedule === null) {
          expect(d.phases).toBeNull();
          expect(d.flags).toContain('frequency');
        } else {
          expect(d.phases, `${m.written.name}: ${JSON.stringify(d.flags)}`).not.toBeNull();
          expect(phasesSchema.safeParse(d.phases).success).toBe(true);
          expect(d.phases!.map(compactPhase), m.written.name).toEqual(m.schedule.map(fullExpected));
        }
        for (const f of m.mustFlag ?? []) expect(d.flags, `${m.written.name} should ask about ${f}`).toContain(f);
      });
    });
  }
});

describe('synthetic prescriptions: comparing a reading', () => {
  it('the strength may stay on the name; a different name never matches', () => {
    const w = { name: 'Tab. Sertal', form: 'tablet', strength: '50', dose: '', frequency: '', meal: '', duration: '', instructions: '' };
    expect(nameMatches('Tab. Sertal 50', w)).toBe(true);
    expect(nameMatches('Tab Sertal', w)).toBe(true);
    expect(nameMatches('Tab. Sertraline 50', w)).toBe(false);
    expect(nameMatches('Tab. Sertal 100', w)).toBe(false);
  });

  it('lines are paired by how alike the names look, so a missed or extra line is found', () => {
    const w = [{ name: 'Tab. Omeprazole' }, { name: 'Tab. Paracetamol' }] as Parameters<typeof pairLines>[0];
    const { byWritten, extra } = pairLines(w, [{ name_as_written: 'Tab. Paracetamol 500 mg' }, { name_as_written: 'Tab. Something else' }]);
    expect([...byWritten]).toEqual([[1, 0]]);
    expect(extra).toEqual([1]);
    expect(nameSimilarity('Tab. Clonapin', 'Tab. Clonazepam')).toBeGreaterThan(0.4); // look-alikes pair, then the name is checked
  });
});
