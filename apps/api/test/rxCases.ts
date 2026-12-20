/**
 * The synthetic prescriptions in test/fixtures/rx/cases.json, and how a reading of them is compared with what is
 * written. Used by the offline parser test (test/unit/rxCases.test.ts) and the real-model check
 * (scripts/rx-eval.ts). Everything in the fixtures is made up.
 */
import fs from 'fs';
import path from 'path';
import type { Reading } from '../src/lib/rxReader';
import { norm } from '../src/lib/rxParser';
import type { Phase } from '../src/lib/rxSchedule';

export interface Written {
  name: string;
  form: string;
  strength: string;
  dose: string;
  frequency: string;
  meal: string;
  duration: string;
  instructions: string;
}

export interface ExpectedPhase {
  slots: Record<string, string>;
  meal: string;
  duration: string | null;
  repeat?: string;
  weekday?: number | null;
  asNeeded?: boolean;
}

export interface RxCase {
  id: string;
  title: string;
  style: 'printed' | 'handwritten' | 'receipt';
  format?: 'pdf';
  pages?: number;
  photo?: { rotate?: number; blur?: number; contrast?: number; shadow?: boolean };
  notPrescription?: boolean;
  scribbled?: number;
  doctor: string;
  date: string;
  patient: { name: string; age: string; phone: string; address: string; diagnosis?: string };
  receipt?: [string, string][];
  medicines: { page?: number; written: Written; schedule: ExpectedPhase[] | null; mustFlag?: string[] }[];
}

export const RX_FIXTURES = path.resolve(__dirname, 'fixtures/rx');
export const rxCases = (): RxCase[] => JSON.parse(fs.readFileSync(path.join(RX_FIXTURES, 'cases.json'), 'utf8')).cases;

/** The image files of a case, in page order. */
export function caseFiles(c: RxCase): { file: string; mime: string }[] {
  if (c.format === 'pdf') return [{ file: path.join(RX_FIXTURES, 'images', `${c.id}.pdf`), mime: 'application/pdf' }];
  const n = c.pages ?? 1;
  return Array.from({ length: n }, (_, i) => ({ file: path.join(RX_FIXTURES, 'images', n > 1 ? `${c.id}-p${i + 1}.jpg` : `${c.id}.jpg`), mime: 'image/jpeg' }));
}

/** A phase reduced to what the patient sees in the preview (times of day come from their settings). */
export function compactPhase(p: Phase): Required<ExpectedPhase> {
  return {
    slots: Object.fromEntries(Object.entries(p.slots).filter(([, v]) => v !== undefined)) as Record<string, string>,
    meal: p.meal,
    duration: p.duration ? `${p.duration.n} ${p.duration.unit}` : null,
    repeat: p.repeat,
    weekday: p.weekday ?? null,
    asNeeded: p.asNeeded,
  };
}

export const fullExpected = (e: ExpectedPhase): Required<ExpectedPhase> => ({ repeat: 'daily', weekday: null, asNeeded: false, ...e });

/** The reading a perfect reader would return for a case (all confidences high). */
export function perfectReading(c: RxCase): Reading {
  return {
    is_prescription: !c.notPrescription,
    doctor_name_as_written: c.doctor,
    date_as_written: c.date,
    unreadable_lines: c.scribbled ?? 0,
    medicines: c.medicines.map(({ written: w }) => ({
      name_as_written: w.name, form: w.form as Reading['medicines'][number]['form'], strength_as_written: w.strength, dose_as_written: w.dose,
      frequency_as_written: w.frequency, meal_as_written: w.meal, duration_as_written: w.duration, instructions_as_written: w.instructions,
      confidence: { name: 0.95, dose: 0.95, frequency: 0.95, meal: 0.95, duration: 0.95 },
    })),
  };
}

// ───────────── comparing a reading with what is written ─────────────

/** Whitespace-only differences are not errors; anything else (digits, spelling, case of letters) is. */
export const exact = (a: string, b: string) => a.normalize('NFC').replace(/\s+/g, ' ').trim() === b.normalize('NFC').replace(/\s+/g, ' ').trim();
/** The same amount written two ways: ½ and 1/2, ¼ and 1/4, ¾ and 3/4. */
export const fractions = (s: string) => s.replace(/½/g, '1/2').replace(/¼/g, '1/4').replace(/¾/g, '3/4');
const words = (s: string) => fractions(norm(s)).replace(/[^\p{L}\p{N}/]/gu, '');
/** Ignores case, spacing, punctuation, Bangla vs ASCII digits and ½ vs 1/2: "the same words". */
export const loose = (a: string, b: string) => words(a) === words(b);

/**
 * The name as written, allowing the reader to keep the strength on the name ("Tab. Sertra 50 mg"), which the
 * prompt allows. A different word, a generic for a brand or a "corrected" spelling is a mismatch.
 */
export function nameMatches(read: string, w: Written) {
  if (loose(read, w.name)) return true;
  return !!w.strength && loose(read, `${w.name} ${w.strength}`);
}

function bigrams(s: string) {
  const t = norm(s).replace(/^(tab|cap|syp|syr|inj|oint|e\/d|drop)\.?\s*/, '');
  const out: string[] = [];
  for (let i = 0; i < t.length - 1; i++) out.push(t.slice(i, i + 2));
  return out;
}

/** 0–1: how alike two names look (Dice on letter pairs, without the "Tab." prefix). */
export function nameSimilarity(a: string, b: string) {
  const x = bigrams(a);
  const y = bigrams(b);
  if (!x.length || !y.length) return 0;
  const pool = [...y];
  let hit = 0;
  for (const g of x) {
    const i = pool.indexOf(g);
    if (i >= 0) {
      hit++;
      pool.splice(i, 1);
    }
  }
  return (2 * hit) / (x.length + y.length);
}

/** Pairs each written line with the reading line that looks most like it (each used once). */
export function pairLines<R extends { name_as_written: string }>(written: Written[], read: R[]) {
  const pairs: { w: number; r: number; score: number }[] = [];
  for (let w = 0; w < written.length; w++) for (let r = 0; r < read.length; r++) pairs.push({ w, r, score: nameSimilarity(written[w].name, read[r].name_as_written) });
  pairs.sort((a, b) => b.score - a.score || Math.abs(a.w - a.r) - Math.abs(b.w - b.r));
  const usedW = new Set<number>();
  const usedR = new Set<number>();
  const out = new Map<number, number>();
  for (const p of pairs) {
    if (p.score < 0.4 || usedW.has(p.w) || usedR.has(p.r)) continue;
    usedW.add(p.w);
    usedR.add(p.r);
    out.set(p.w, p.r);
  }
  return { byWritten: out, extra: read.map((_, i) => i).filter((i) => !usedR.has(i)) };
}
