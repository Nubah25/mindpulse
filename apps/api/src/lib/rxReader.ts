/**
 * Reading a prescription photo with Gemini (vision), server-side only: the API key never reaches a client.
 *
 * Gemini TRANSCRIBES; it does not interpret. Everything it returns is validated with a strict schema, then the
 * deterministic parser (rxParser) proposes each schedule. Nothing here creates a medicine or a reminder: the
 * patient reviews and confirms every line first.
 *
 * Never logged: the photos, what was read, medicine names. Only the model name/version is kept on the scan.
 */
import { randomUUID } from 'crypto';
import { GoogleGenAI } from '@google/genai';
import { z } from 'zod';
import { isDosePattern, norm, parseLine, parseWrittenDate, type Field } from './rxParser';
import type { Form, Phase } from './rxSchedule';

export const RX_MODEL = () => process.env.GEMINI_RX_MODEL || 'gemini-flash-latest';
export const RX_FALLBACK_MODEL = () => process.env.GEMINI_RX_FALLBACK_MODEL || 'gemini-flash-lite-latest';
/** Below this, a field is shown to the patient as "Please check this". */
export const CONFIDENCE_FLOOR = 0.8;

export const RX_PROMPT = `You transcribe medical prescriptions from photos for the patient who owns them. You copy; you never interpret.

Return JSON only, matching the schema.

Rules:
- Copy text exactly as written, in the language and digits written (Bangla or English, ১২৩ or 123). Do not translate, expand abbreviations, correct spelling or convert units.
- One entry per medicine line actually written. Never add a medicine that is not written. Never merge two lines.
- name_as_written: the medicine as written, including any prefix like "Tab." or "Cap." and any number on it (e.g. "Tab. Sertra 50"). Never replace it with a generic name, a brand, or a similar-looking word.
- form: tablet, capsule, syrup, drops, injection, cream or other, only if the line shows it (e.g. "Tab.", "Cap.", "Syp."); otherwise "".
- dose_as_written: the amount per dose only when it is written on its own (e.g. "1 tab", "2 চামচ", "10 ml"). A pattern like "1+0+1" goes in frequency_as_written, not here; if that is all that is written, dose_as_written is "".
- Copy every part of a pattern: "১+১+১+১" has four parts; never drop or add one. Keep fractions as written ("½" stays "½", "1/2" stays "1/2").
- A taper ("1+0+1 × 5 days, then 0+0+1 × 5 days") goes whole in frequency_as_written.
- strength_as_written, frequency_as_written (e.g. "1+0+1", "০+০+১", "BD", "SOS"), meal_as_written (e.g. "খাবারের পরে", "a/c"), duration_as_written (e.g. "৭ দিন", "x 7d", "চলবে"), instructions_as_written (anything else written for that medicine, e.g. "শোবার আগে").
- If a value is not written, use "". If you are not sure what it says, give your best reading of the characters with a low confidence, or "" with confidence 0. Never guess a dose, strength or duration that you cannot see.
- confidence: 0 to 1 for name, dose, frequency, meal, duration: how sure you are that you copied exactly what is written.
- region: where that medicine's line is, as fractions of the page (0–1) from the top-left, and its page number (1-based). Omit it if unsure.
- doctor_name_as_written and date_as_written: as written on the prescription, or "".
- is_prescription: false if the image is not a medical prescription (then return no medicines).
- unreadable_lines: how many medicine lines you could see but not read at all.
- Do NOT return the patient's name, age, address, phone numbers, diagnosis, complaints, test results or anything else about the patient. Only the medicines, the doctor's name and the date.`;

const conf = { type: 'number', minimum: 0, maximum: 1 };
export const RX_RESPONSE_SCHEMA = {
  type: 'object',
  properties: {
    is_prescription: { type: 'boolean' },
    doctor_name_as_written: { type: 'string' },
    date_as_written: { type: 'string' },
    unreadable_lines: { type: 'integer', minimum: 0 },
    medicines: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          name_as_written: { type: 'string' },
          form: { type: 'string', enum: ['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other', ''] },
          strength_as_written: { type: 'string' },
          dose_as_written: { type: 'string' },
          frequency_as_written: { type: 'string' },
          meal_as_written: { type: 'string' },
          duration_as_written: { type: 'string' },
          instructions_as_written: { type: 'string' },
          confidence: {
            type: 'object',
            properties: { name: conf, dose: conf, frequency: conf, meal: conf, duration: conf },
            required: ['name', 'dose', 'frequency', 'meal', 'duration'],
          },
          region: {
            type: 'object',
            properties: { page: { type: 'integer', minimum: 1 }, x: conf, y: conf, w: conf, h: conf },
            required: ['page', 'x', 'y', 'w', 'h'],
          },
        },
        required: ['name_as_written', 'form', 'strength_as_written', 'dose_as_written', 'frequency_as_written', 'meal_as_written', 'duration_as_written', 'instructions_as_written', 'confidence'],
      },
    },
  },
  required: ['is_prescription', 'doctor_name_as_written', 'date_as_written', 'unreadable_lines', 'medicines'],
} as const;

const text = (max: number) => z.string().max(max);
const unit = z.number().min(0).max(1);

/** The only shape accepted from the model. Anything else is invalid output (one retry, then the scan fails). */
export const readingSchema = z
  .object({
    is_prescription: z.boolean(),
    doctor_name_as_written: text(200),
    date_as_written: text(60),
    unreadable_lines: z.number().int().min(0).max(50),
    medicines: z
      .array(
        z
          .object({
            name_as_written: text(160),
            form: z.enum(['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other', '']),
            strength_as_written: text(60),
            dose_as_written: text(80),
            frequency_as_written: text(160),
            meal_as_written: text(120),
            duration_as_written: text(80),
            instructions_as_written: text(240),
            confidence: z.object({ name: unit, dose: unit, frequency: unit, meal: unit, duration: unit }).strict(),
            region: z.object({ page: z.number().int().min(1).max(3), x: unit, y: unit, w: unit, h: unit }).strict().optional(),
          })
          .strict(),
      )
      .max(20),
  })
  .strict();

export type Reading = z.infer<typeof readingSchema>;

export type DraftField = Field | 'name' | 'strength';

/** One proposed medicine on the review screen. Values are as written; the patient edits and confirms. */
export interface DraftMedicine {
  id: string;
  name: string;
  form: Form | null;
  strengthText: string;
  doseText: string;
  instructionsText: string;
  /** Null: the schedule couldn't be read; the patient sets it. */
  phases: Phase[] | null;
  /** Fields the patient must look at before this card can be confirmed. */
  flags: DraftField[];
  confidence: Reading['medicines'][number]['confidence'];
  region: { page: number; x: number; y: number; w: number; h: number } | null;
  /** Exactly what was read, for reference. */
  written: { frequency: string; meal: string; duration: string };
}

export interface Extraction {
  version: 1;
  doctorName: string;
  dateWritten: string;
  /** The date written, when it can be read unambiguously (day first, as in Bangladesh); else null. */
  prescribedOn: string | null;
  unreadableLines: number;
  medicines: DraftMedicine[];
}

/** Turns a validated reading into review cards: the parser proposes schedules; low confidence and gaps are flagged. */
export function buildExtraction(r: Reading): Extraction {
  const medicines = r.medicines.map((m): DraftMedicine => {
    // The reader sometimes puts the "1+0+1" pattern in the dose field (instead of, or as well as, the frequency).
    // Nothing is changed: the same text is read as the pattern it is, and the slots carry the doses.
    let dose = m.dose_as_written;
    let frequency = m.frequency_as_written;
    if (isDosePattern(dose)) {
      if (!frequency.trim()) [frequency, dose] = [dose, ''];
      else if (norm(dose) === norm(frequency)) dose = '';
    }
    const parsed = parseLine({
      name: m.name_as_written, form: m.form, dose, frequency,
      meal: m.meal_as_written, duration: m.duration_as_written, instructions: m.instructions_as_written,
    });
    const flags = new Set<DraftField>(parsed.flags);
    const c = m.confidence;
    if (!m.name_as_written.trim() || c.name < CONFIDENCE_FLOOR) flags.add('name');
    if (!m.strength_as_written.trim()) flags.add('strength');
    if (c.frequency < CONFIDENCE_FLOOR) flags.add('frequency');
    if (c.meal < CONFIDENCE_FLOOR && m.meal_as_written.trim()) flags.add('meal');
    if (c.duration < CONFIDENCE_FLOOR) flags.add('duration');
    // The dose: flagged when unsure, or when it appears nowhere (no dose text and no dose in the pattern).
    const doseWritten = !!dose.trim();
    const doseInPattern = !!parsed.phases?.some((p) => Object.values(p.slots).some((d) => d.trim()));
    if ((doseWritten && c.dose < CONFIDENCE_FLOOR) || (!doseWritten && !doseInPattern)) flags.add('dose');
    return {
      id: randomUUID(),
      name: m.name_as_written.trim(),
      form: parsed.form,
      strengthText: m.strength_as_written.trim(),
      doseText: dose.trim(),
      instructionsText: m.instructions_as_written.trim(),
      phases: parsed.phases,
      flags: [...flags],
      confidence: c,
      region: m.region ?? null,
      written: { frequency, meal: m.meal_as_written, duration: m.duration_as_written },
    };
  });
  return {
    version: 1,
    doctorName: r.doctor_name_as_written.trim(),
    dateWritten: r.date_as_written.trim(),
    prescribedOn: parseWrittenDate(r.date_as_written),
    unreadableLines: r.unreadable_lines,
    medicines,
  };
}

// ───────────── the model call ─────────────

export interface ReadResult {
  /** The model's JSON, not yet validated. */
  json: unknown;
  model: string;
  modelVersion: string | null;
}

export interface PrescriptionReader {
  read(pages: { mime: string; data: Buffer }[], signal?: AbortSignal): Promise<ReadResult>;
}

class GeminiReader implements PrescriptionReader {
  private ai: GoogleGenAI;
  constructor(apiKey: string) {
    this.ai = new GoogleGenAI({ apiKey, apiVersion: 'v1beta' });
  }

  async read(pages: { mime: string; data: Buffer }[], signal?: AbortSignal): Promise<ReadResult> {
    let lastError: unknown;
    for (const model of [...new Set([RX_MODEL(), RX_FALLBACK_MODEL()])]) {
      try {
        const res = await withDeadline(signal, this.ai.models.generateContent({
          model,
          contents: [{ role: 'user', parts: [...pages.map((p) => ({ inlineData: { mimeType: p.mime, data: p.data.toString('base64') } })), { text: 'Transcribe this prescription.' }] }],
          config: { systemInstruction: RX_PROMPT, responseMimeType: 'application/json', responseJsonSchema: RX_RESPONSE_SCHEMA, temperature: 0, abortSignal: signal },
        }));
        let json: unknown = null;
        try {
          json = JSON.parse(res.text ?? '');
        } catch {
          json = null; // invalid JSON → the caller retries once
        }
        return { json, model, modelVersion: res.modelVersion ?? null };
      } catch (e) {
        lastError = e;
        if (signal?.aborted) break;
      }
    }
    throw lastError instanceof Error ? lastError : new Error('prescription reader failed');
  }
}

/** The client does not always stop when aborted (a reading once ran 11 minutes): stop waiting ourselves. */
export function withDeadline<T>(signal: AbortSignal | undefined, work: Promise<T>): Promise<T> {
  if (!signal) return work;
  if (signal.aborted) return Promise.reject(new Error('aborted'));
  return new Promise<T>((resolve, reject) => {
    const stop = () => reject(new Error('aborted'));
    signal.addEventListener('abort', stop, { once: true });
    work.then(resolve, reject).finally(() => signal.removeEventListener('abort', stop));
  });
}

let override: PrescriptionReader | null | undefined;

/** Tests swap in a fake reader. */
export function setReader(r: PrescriptionReader | null | undefined) {
  override = r;
}

export function getReader(): PrescriptionReader | null {
  if (override !== undefined) return override;
  const key = process.env.GEMINI_API_KEY;
  return key ? new GeminiReader(key) : null;
}
