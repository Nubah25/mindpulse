/**
 * Turns what a prescription says (copied word for word by the reader, in English, Bangla or both) into
 * a proposed schedule. Deterministic: the AI only transcribes; this code decides nothing it can't read.
 *
 * Rules:
 * - Copy, don't calculate: dose text is kept exactly as written ("½", "১", "2 tsf"); nothing is converted.
 * - Never guess: anything not understood is left out and its field is flagged for the patient to fill in.
 * - The patient confirms every line before anything becomes a reminder (that check is not here).
 *
 * Supported (see test/unit/rxParser.test.ts): 1+0+1, ১+০+১, 1-0-1, ½+0+½, 1+1+1+1, OD/BD/TDS/QDS,
 * "দিনে ২ বার", before/after/with food and empty stomach (Bangla, English, a/c, p/c), course lengths
 * (৭ দিন, 7 days, x 7d, ২ সপ্তাহ, ১ মাস), continue (চলবে, cont.), as needed (প্রয়োজনে, SOS, PRN),
 * weekly / alternate day (একদিন পর পর), bedtime (শোবার আগে, HS), forms (Tab., Cap., Syp., Inj., Drop)
 * and tapers ("1+0+1 × 5 days, then 0+0+1 × 5 days").
 */
import type { Form, Meal, Phase, Slot } from './rxSchedule';

export type Field = 'form' | 'dose' | 'frequency' | 'meal' | 'duration' | 'weekday';

/** The reader's transcription of one medicine line. Every value is text as written ("" = not written). */
export interface WrittenLine {
  name?: string;
  form?: string;
  dose?: string;
  frequency?: string;
  meal?: string;
  duration?: string;
  instructions?: string;
}

export interface ParsedLine {
  form: Form | null;
  /** Null when the schedule couldn't be read: the patient sets it. */
  phases: Phase[] | null;
  /** Fields the patient must check (could not be read, or read in a way that needs a decision). */
  flags: Field[];
}

// ───────────── text normalisation ─────────────

const BN_DIGITS = '০১২৩৪৫৬৭৮৯';

/**
 * Same length as the input (one code unit in, one out) so positions still point at the original text:
 * Bangla digits → ASCII. Case is left alone; regexes are case-insensitive.
 */
const asciiDigits = (s: string) => s.replace(/[০-৯]/g, (c) => String(BN_DIGITS.indexOf(c)));

/**
 * For matching words: NFC, one spelling of য়/ড়/ঢ় (precomposed and decomposed forms both occur),
 * ASCII digits, lower case, single spaces.
 */
export function norm(s: string) {
  return asciiDigits(
    s
      .normalize('NFC')
      .replace(/\u09DF/g, '\u09AF\u09BC')
      .replace(/\u09DC/g, '\u09A1\u09BC')
      .replace(/\u09DD/g, '\u09A2\u09BC'),
  )
    .toLowerCase()
    .replace(/\s+/g, ' ')
    .trim();
}

const anyOf = (text: string, phrases: string[]) => phrases.some((p) => text.includes(norm(p)));

// ───────────── form ─────────────

const FORM_WORDS: [Form, RegExp][] = [
  ['tablet', /^(tab\b|tabs\b|tablet|ট্যাব|ট্যাবলেট)/],
  ['capsule', /^(cap\b|caps\b|capsule|ক্যাপ|ক্যাপসুল)/],
  ['syrup', /^(syp\b|syr\b|syrup|susp\b|suspension|সিরাপ)/],
  ['injection', /^(inj\b|injection|ইনজেকশন|ইঞ্জেকশন)/],
  ['drops', /^(drop\b|drops\b|gtt\b|e\/d\b|ড্রপ)/],
  ['cream', /^(cream\b|oint\b|ointment|gel\b|ক্রিম|মলম)/],
];

export function parseForm(form: string | undefined, name: string | undefined): Form | null {
  const f = norm(form ?? '');
  for (const known of ['tablet', 'capsule', 'syrup', 'drops', 'injection', 'cream', 'other'] as const) if (f === known) return known;
  // The reader may also have written the abbreviation ("Tab.") as the form, or left it on the name.
  for (const text of [f, norm(name ?? '')]) {
    const t = text.replace(/^[^a-z\u0980-\u09ff]+/, '');
    for (const [kind, re] of FORM_WORDS) if (re.test(t)) return kind;
  }
  return null;
}

// ───────────── meal ─────────────

const MEAL_PHRASES: [Exclude<Meal, 'none'>, string[], RegExp | null][] = [
  ['before', ['খাবারের আগে', 'খাওয়ার আগে', 'খাবার আগে', 'খাবার খাওয়ার আগে'], /\b(a\s*\/\s*c|a\.c\.?|ac|before (food|meals?|eating))\b/],
  ['after', ['খাবারের পরে', 'খাওয়ার পরে', 'খাবার পরে', 'খাবারের পর', 'খাওয়ার পর', 'ভরা পেটে'], /\b(p\s*\/\s*c|p\.c\.?|pc|after (food|meals?|eating))\b/],
  ['with', ['খাবারের সাথে', 'খাবারের সময়', 'খাওয়ার সময়'], /\bwith (food|meals?)\b/],
  ['empty', ['খালি পেটে'], /\b(empty stomach)\b/],
];

/** The meal relation found in `text`: one kind, or 'conflict' when two different ones are written. */
function mealIn(text: string): Meal | 'conflict' | null {
  const t = norm(text);
  if (!t) return null;
  const found = new Set<Meal>();
  for (const [kind, phrases, re] of MEAL_PHRASES) if (anyOf(t, phrases) || re?.test(t)) found.add(kind);
  if (found.size > 1) return 'conflict';
  return found.size ? [...found][0] : null;
}

// ───────────── duration ─────────────

export type Duration = { n: number; unit: 'day' | 'week' | 'month' };
type DurationRead = { kind: 'length'; value: Duration } | { kind: 'continue' } | { kind: 'none' } | { kind: 'unreadable' };

const CONTINUE_WORDS = ['চলবে', 'চালিয়ে যাবেন', 'চলমান'];
const CONTINUE_RE = /\b(cont\.?|continue|continued|ongoing|to continue)\b/;
const LENGTH_RE = /(?:x|×|for)?\s*(\d+)\s*(days?|d\b|দিন|weeks?|wks?|w\b|সপ্তাহ|months?|mo\b|m\b|মাস)/;

function unitOf(word: string): Duration['unit'] {
  if (/^(d|day|days|দিন)/.test(word)) return 'day';
  if (/^(w|wk|week|সপ্তাহ)/.test(word)) return 'week';
  return 'month';
}

/** A course length in `text`. Weekly-frequency phrases ("সপ্তাহে ১ বার") are not lengths. */
function durationIn(text: string): DurationRead {
  const t = norm(text);
  if (!t) return { kind: 'none' };
  if (anyOf(t, CONTINUE_WORDS) || CONTINUE_RE.test(t)) return { kind: 'continue' };
  const cleaned = t.replace(/সপ্তাহে\s*\d+\s*(বার|দিন)/g, ' ').replace(/\d+\s*(বার|দিন)\s*সপ্তাহে/g, ' ');
  const m = cleaned.match(LENGTH_RE);
  if (!m || Number(m[1]) < 1) return { kind: 'unreadable' };
  return { kind: 'length', value: { n: Number(m[1]), unit: unitOf(m[2]) } };
}

// ───────────── frequency ─────────────

/** One dose amount as written: 1, 2, ½, 1½, 1/2, 0.5, আধা. */
const TOKEN = String.raw`(?:\d+\s*[½¼¾]|\d+\s*\/\s*\d+|\d+(?:\.\d+)?|[½¼¾]|আধা)`;
const PATTERN_RE = new RegExp(String.raw`${TOKEN}(?:\s*[+\-–—]\s*${TOKEN}){1,3}`, 'i');
const TOKEN_RE = new RegExp(TOKEN, 'gi');

const SLOT_ORDER: Record<number, Slot[]> = {
  2: ['morning', 'night'],
  3: ['morning', 'noon', 'night'],
  4: ['morning', 'noon', 'evening', 'night'],
};

const isZero = (token: string) => /^0+(\.0+)?$/.test(asciiDigits(token).replace(/\s/g, ''));

/** True when the text is only a dose pattern such as "1+0+1", "১+০+১" or "½+0+½" (nothing else around it). */
export function isDosePattern(text: string): boolean {
  const t = asciiDigits(text.normalize('NFC')).trim();
  const m = PATTERN_RE.exec(t);
  return !!m && m.index === 0 && m[0].length === t.length;
}

/** "1+0+1" style: slots with the dose text exactly as written. Null when there is no such pattern. */
function patternIn(raw: string): Partial<Record<Slot, string>> | null {
  const text = asciiDigits(raw.normalize('NFC')); // same length as `raw`, so the original tokens can be cut out
  const m = PATTERN_RE.exec(text);
  if (!m) return null;
  const original = raw.normalize('NFC').slice(m.index, m.index + m[0].length);
  const tokens: string[] = [];
  const re = new RegExp(TOKEN_RE.source, 'gi');
  for (let t = re.exec(asciiDigits(original)); t; t = re.exec(asciiDigits(original))) tokens.push(original.slice(t.index, t.index + t[0].length).trim());
  const order = SLOT_ORDER[tokens.length];
  if (!order) return null;
  const slots: Partial<Record<Slot, string>> = {};
  tokens.forEach((tok, i) => {
    if (!isZero(tok)) slots[order[i]] = tok;
  });
  return slots;
}

const AS_NEEDED_WORDS = ['প্রয়োজনে', 'প্রয়োজন হলে', 'দরকার হলে', 'ব্যথা হলে'];
const AS_NEEDED_RE = /\b(sos|s\.o\.s|prn|p\.r\.n|if needed|when needed|as needed|if required)\b/;

const BEDTIME_WORDS = ['শোবার আগে', 'ঘুমানোর আগে', 'রাতে শোয়ার আগে', 'শোয়ার আগে'];
const BEDTIME_RE = /\b(hs|h\.s\.?|at bedtime|before (bed|sleep|sleeping))\b/;

const WEEKLY_RE = /\b(weekly|once a week|once weekly|1 ?x ?week)\b/;
const WEEKLY_BN = /সপ্তাহে\s*1\s*(বার|দিন)|1\s*(বার|দিন)\s*সপ্তাহে/;
const ALTERNATE_RE = /\b(alternate days?|alt\.? days?|every other day|on alternate days)\b/;
const ALTERNATE_WORDS = ['একদিন পর পর', 'এক দিন পর পর', 'একদিন পরপর', '1 দিন পর পর', 'একদিন অন্তর', 'এক দিন অন্তর'];

const WEEKDAYS: [number, string[], RegExp][] = [
  [0, ['রবিবার', 'রোববার'], /\b(sun|sunday)\b/],
  [1, ['সোমবার'], /\b(mon|monday)\b/],
  [2, ['মঙ্গলবার'], /\b(tue|tues|tuesday)\b/],
  [3, ['বুধবার'], /\b(wed|wednesday)\b/],
  [4, ['বৃহস্পতিবার'], /\b(thu|thur|thurs|thursday)\b/],
  [5, ['শুক্রবার'], /\b(fri|friday)\b/],
  [6, ['শনিবার'], /\b(sat|saturday)\b/],
];

/** Times a day written as an abbreviation or in words: OD, BD, TDS, QDS, "দিনে ২ বার", "3 times a day". */
function timesPerDayIn(t: string): number | null {
  if (/\b(od|o\.d\.?|once daily|once a day)\b/.test(t)) return 1;
  if (/\b(bd|b\.d\.?|bid|b\.i\.d\.?|twice daily|twice a day)\b/.test(t)) return 2;
  if (/\b(tds|t\.d\.s\.?|tid|t\.i\.d\.?|thrice daily|three times a day)\b/.test(t)) return 3;
  if (/\b(qds|q\.d\.s\.?|qid|q\.i\.d\.?|four times a day)\b/.test(t)) return 4;
  const m = t.match(/(?:দিনে|daily|a day|per day)?\s*(\d)\s*(?:times|বার)\s*(?:a day|daily|per day|দিনে)?/);
  if (m && (/দিনে|daily|a day|per day/.test(t))) return Number(m[1]) || null;
  return null;
}

const TIMES_PER_DAY_SLOTS: Record<number, Slot[]> = { 1: ['morning'], 2: ['morning', 'night'], 3: ['morning', 'noon', 'night'], 4: ['morning', 'noon', 'evening', 'night'] };

interface SegmentRead {
  slots: Partial<Record<Slot, string>>;
  asNeeded: boolean;
  /** The doses come from the medicine's dose text, which must then be written. */
  needsDoseText: boolean;
  inlineDuration: DurationRead;
  understood: boolean;
}

function readSegment(segment: string, context: string): SegmentRead {
  const t = norm(segment);
  const ctx = norm(context);
  const inlineDuration = durationIn(segment.replace(PATTERN_RE, ' '));
  const pattern = patternIn(segment);
  if (pattern) {
    const slots = { ...pattern };
    // "0+0+1 শোবার আগে": the night dose is at bedtime.
    if ((anyOf(t, BEDTIME_WORDS) || BEDTIME_RE.test(t) || anyOf(ctx, BEDTIME_WORDS) || BEDTIME_RE.test(ctx)) && Object.keys(slots).join() === 'night') {
      slots.bedtime = slots.night;
      delete slots.night;
    }
    return { slots, asNeeded: false, needsDoseText: false, inlineDuration, understood: Object.keys(slots).length > 0 };
  }
  if (anyOf(t, AS_NEEDED_WORDS) || AS_NEEDED_RE.test(t)) return { slots: {}, asNeeded: true, needsDoseText: false, inlineDuration, understood: true };
  const perDay = timesPerDayIn(t);
  if (perDay && TIMES_PER_DAY_SLOTS[perDay]) {
    return { slots: Object.fromEntries(TIMES_PER_DAY_SLOTS[perDay].map((s) => [s, ''])), asNeeded: false, needsDoseText: true, inlineDuration, understood: true };
  }
  if (anyOf(t, BEDTIME_WORDS) || BEDTIME_RE.test(t)) return { slots: { bedtime: '' }, asNeeded: false, needsDoseText: true, inlineDuration, understood: true };
  // Weekly or alternate day with no time of day written: once, in the morning (shown in the preview).
  if (WEEKLY_RE.test(t) || WEEKLY_BN.test(t) || ALTERNATE_RE.test(t) || anyOf(t, ALTERNATE_WORDS)) {
    return { slots: { morning: '' }, asNeeded: false, needsDoseText: true, inlineDuration, understood: true };
  }
  return { slots: {}, asNeeded: false, needsDoseText: false, inlineDuration, understood: false };
}

/** Where a next taper step starts ("then", "তারপর", "এরপর"). */
const THEN_STEP_RE = /(?:^|[\s,;.(])(?:then|তারপর|এরপর)(?=[\s,:]|$)/i;

/** Splits a taper: "1+0+1 × 5 days, then 0+0+1 × 5 days" → two segments. */
function segmentsOf(frequency: string): string[] {
  return frequency
    .split(/\bthen\b|তারপর|এরপর|;|→|\n/i)
    .map((s) => s.replace(/^[\s,.-]+|[\s,.-]+$/g, ''))
    .filter(Boolean);
}

// ───────────── the whole line ─────────────

export function parseLine(line: WrittenLine): ParsedLine {
  const flags = new Set<Field>();
  const frequency = line.frequency ?? '';
  const instructions = line.instructions ?? '';
  const dose = (line.dose ?? '').trim();
  const allText = `${frequency} ${instructions}`;

  const form = parseForm(line.form, line.name);
  if (!form) flags.add('form');

  // Meal: the meal field; if that is empty, whatever the frequency or instructions say.
  let meal: Meal = 'none';
  const fromField = mealIn(line.meal ?? '');
  if (fromField === 'conflict') flags.add('meal');
  else if (fromField) meal = fromField;
  else if (norm(line.meal ?? '')) flags.add('meal'); // written but not understood
  else {
    const fromText = mealIn(allText);
    if (fromText === 'conflict') flags.add('meal');
    else if (fromText) meal = fromText;
  }

  // Repeat: weekly or alternate day, from anywhere on the line.
  const all = norm(`${frequency} ${instructions} ${line.duration ?? ''}`);
  let repeat: Phase['repeat'] = 'daily';
  let weekday: number | null = null;
  if (WEEKLY_RE.test(all) || WEEKLY_BN.test(all)) {
    repeat = 'weekly';
    const days = WEEKDAYS.filter(([, words, re]) => anyOf(all, words) || re.test(all)).map(([d]) => d);
    if (days.length === 1) weekday = days[0];
    else flags.add('weekday');
  } else if (ALTERNATE_RE.test(all) || anyOf(all, ALTERNATE_WORDS)) repeat = 'alternate';

  // A taper written across fields ("1+0+1" · "5 days" · "then 0+0+1 × 5 days" in the instructions or the
  // duration): the steps are put back together, and the schedule is flagged so the patient checks the join.
  let course = frequency;
  let durationText = line.duration ?? '';
  for (const field of ['instructions', 'duration'] as const) {
    const text = field === 'instructions' ? instructions : durationText;
    const at = text.search(THEN_STEP_RE);
    if (at < 0 || !PATTERN_RE.test(asciiDigits(text.slice(at))) || !PATTERN_RE.test(asciiDigits(course))) continue;
    const head = text.slice(0, at).replace(/[\s,;.]+$/, '');
    const firstLength = field === 'duration' ? head : durationText;
    course = `${course}${firstLength.trim() && durationIn(course.replace(PATTERN_RE, ' ')).kind !== 'length' ? ` × ${firstLength.trim()}` : ''}, ${text.slice(at).trim()}`;
    durationText = '';
    flags.add('frequency');
  }

  const segments = segmentsOf(course);
  const fieldDuration = durationIn(durationText);
  if (!segments.length) {
    flags.add('frequency');
    if (fieldDuration.kind !== 'length' && fieldDuration.kind !== 'continue') flags.add('duration');
    if (!dose) flags.add('dose');
    return { form, phases: null, flags: [...flags] };
  }

  const reads = segments.map((s) => readSegment(s, instructions));
  if (reads.some((r) => !r.understood)) {
    flags.add('frequency');
    if (fieldDuration.kind !== 'length' && fieldDuration.kind !== 'continue') flags.add('duration');
    if (!dose) flags.add('dose');
    return { form, phases: null, flags: [...flags] };
  }
  if (reads.some((r) => r.needsDoseText) && !dose) flags.add('dose');

  const phases: Phase[] = reads.map((r, i) => {
    const last = i === reads.length - 1;
    let duration: Phase['duration'] = null;
    const inline = r.inlineDuration;
    if (inline.kind === 'length') {
      duration = inline.value;
      // Both written and different: the patient decides.
      if (last && fieldDuration.kind === 'length' && reads.length === 1 && (fieldDuration.value.n !== inline.value.n || fieldDuration.value.unit !== inline.value.unit)) flags.add('duration');
    } else if (inline.kind === 'continue') {
      if (!last) flags.add('duration');
    } else if (last) {
      if (fieldDuration.kind === 'length') duration = fieldDuration.value;
      else if (fieldDuration.kind !== 'continue') flags.add('duration'); // not written or not readable
    } else {
      flags.add('duration'); // a taper step without a length
    }
    return { slots: r.slots, slotTimes: {}, times: [], meal, repeat: r.asNeeded ? 'daily' : repeat, weekday: r.asNeeded ? null : weekday, duration, asNeeded: r.asNeeded };
  });

  return { form, phases, flags: [...flags] };
}

// ───────────── prescription date ─────────────

const MONTHS = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

const validYmd = (y: number, m: number, d: number) => {
  if (y < 2000 || y > 2100 || m < 1 || m > 12 || d < 1) return null;
  const dt = new Date(Date.UTC(y, m - 1, d));
  return dt.getUTCMonth() === m - 1 ? dt.toISOString().slice(0, 10) : null;
};

/**
 * The prescription date as YYYY-MM-DD when it can be read without guessing: day first (as written in
 * Bangladesh) — 20/12/2026, ২০-১২-২৬, 20.12.2026 — or with a month name (20 Dec 2026, Dec 20, 2026).
 * Anything else: null (the patient can still type it).
 */
export function parseWrittenDate(written: string): string | null {
  const t = norm(written).replace(/(date|তারিখ)\s*[:\-]?\s*/g, '');
  let m = t.match(/(\d{1,2})\s*[\/.\-]\s*(\d{1,2})\s*[\/.\-]\s*(\d{2}|\d{4})\b/);
  if (m) {
    const y = m[3].length === 2 ? 2000 + Number(m[3]) : Number(m[3]);
    return validYmd(y, Number(m[2]), Number(m[1]));
  }
  m = t.match(/(\d{1,2})(?:st|nd|rd|th)?\s+([a-z]{3})[a-z]*\.?,?\s+(\d{4})/);
  if (m && MONTHS.includes(m[2])) return validYmd(Number(m[3]), MONTHS.indexOf(m[2]) + 1, Number(m[1]));
  m = t.match(/([a-z]{3})[a-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?,?\s+(\d{4})/);
  if (m && MONTHS.includes(m[1])) return validYmd(Number(m[3]), MONTHS.indexOf(m[1]) + 1, Number(m[2]));
  return null;
}
