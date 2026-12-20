/**
 * Prescription scan accuracy, with the REAL model: reads each synthetic prescription in test/fixtures/rx (all made
 * up) the way the server does (strict schema, one retry on invalid output, then the parser), compares it with what
 * is written, and writes a report.
 *
 *   cd apps/api && npx tsx scripts/rx-eval.ts [--only 03,14] [--out ../../docs/prescription-scan-accuracy.md] [--json path]
 *
 * Needs GEMINI_API_KEY. Only these synthetic images are sent; never run it on a real prescription.
 *
 * What counts most is the "silent error": something that would end up in a reminder wrong (name, strength, dose,
 * schedule) while the review screen does NOT ask the patient to check it. The patient still sees and confirms every
 * line, but a flagged field is where their attention is drawn.
 */
import 'dotenv/config';
import fs from 'fs';
import path from 'path';
import { buildExtraction, getReader, readingSchema, RX_MODEL, type DraftMedicine, type Reading } from '../src/lib/rxReader';
import { norm } from '../src/lib/rxParser';
import { caseFiles, compactPhase, exact, fractions, fullExpected, loose, nameMatches, pairLines, rxCases, type RxCase, type Written } from '../test/rxCases';

const arg = (name: string) => {
  const i = process.argv.indexOf(name);
  return i > 0 ? process.argv[i + 1] : undefined;
};
const only = arg('--only')?.split(',');
const outFile = path.resolve(arg('--out') ?? path.resolve(__dirname, '../../../docs/prescription-scan-accuracy.md'));
const jsonFile = arg('--json');
/** Raw readings by case id, kept between runs so scoring changes never need the model again. */
const cacheFile = arg('--cache');
type Cached = { json: unknown[]; model: string | null; ms: number; error: string | null };
const cache: Record<string, Cached> = cacheFile && fs.existsSync(cacheFile) ? JSON.parse(fs.readFileSync(cacheFile, 'utf8')) : {};

type FieldKey = 'name' | 'strength' | 'dose' | 'frequency' | 'meal' | 'duration';
const FIELDS: FieldKey[] = ['name', 'strength', 'dose', 'frequency', 'meal', 'duration'];
const readField: Record<FieldKey, keyof Reading['medicines'][number]> = {
  name: 'name_as_written', strength: 'strength_as_written', dose: 'dose_as_written', frequency: 'frequency_as_written', meal: 'meal_as_written', duration: 'duration_as_written',
};

interface LineResult {
  written: string;
  read: string | null;
  fields: Record<FieldKey, { exact: boolean; loose: boolean; read: string; flagged: boolean }> | null;
  scheduleOk: boolean | null;
  doseOk: boolean | null;
  flags: string[];
  silent: string[];
}

interface CaseResult {
  id: string;
  title: string;
  ms: number;
  model: string | null;
  error: string | null;
  attempts: number;
  isPrescriptionOk: boolean | null;
  doctor: { exact: boolean; loose: boolean; read: string } | null;
  date: { exact: boolean; loose: boolean; read: string } | null;
  lines: LineResult[];
  extra: { read: string; flaggedName: boolean }[];
  unreadable: number;
  leaks: string[];
  fresh: boolean;
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** The doses a reminder would show: the dose text, or the amounts in the slots ("1", "½"). */
function dosesOf(doseText: string, phases: { slots: Record<string, string> }[] | null) {
  const inSlots = (phases ?? []).flatMap((p) => Object.values(p.slots)).filter((v) => v.trim());
  return [doseText, ...inSlots].map((s) => fractions(norm(s)).replace(/[^\p{L}\p{N}/.]/gu, '')).filter(Boolean).sort().join('|');
}

function leaksIn(c: RxCase, raw: unknown): string[] {
  const text = norm(JSON.stringify(raw ?? ''));
  const out: string[] = [];
  const p = c.patient;
  if (p.name && text.includes(norm(p.name))) out.push('patient name');
  const digits = norm(p.phone).replace(/\D/g, '');
  if (digits.length >= 6 && text.replace(/\D/g, '').includes(digits.slice(-6))) out.push('phone');
  if (p.address && text.includes(norm(p.address).split(',')[0])) out.push('address');
  if (p.diagnosis && text.includes(norm(p.diagnosis).split(',')[0])) out.push('diagnosis');
  return out;
}

function scoreLine(w: Written, expected: RxCase['medicines'][number], r: Reading['medicines'][number], d: DraftMedicine): LineResult {
  const flags = d.flags as string[];
  const fields = Object.fromEntries(
    FIELDS.map((f) => {
      const read = String(r[readField[f]] ?? '');
      const want = w[f];
      const ok = f === 'name' ? nameMatches(read, w) : loose(read, want);
      const ex = f === 'name' ? exact(read, w.name) || (!!w.strength && exact(read, `${w.name} ${w.strength}`)) : exact(read, want);
      return [f, { exact: ex, loose: ok, read, flagged: flags.includes(f) }];
    }),
  ) as LineResult['fields'] & object;
  const amounts = (ps: { slots: Record<string, string> }[]) => ps.map((p) => ({ ...p, slots: Object.fromEntries(Object.entries(p.slots).map(([k, v]) => [k, fractions(norm(v))])) }));
  const scheduleOk = expected.schedule === null ? d.phases === null : !!d.phases && canon(amounts(d.phases.map(compactPhase))) === canon(amounts(expected.schedule.map(fullExpected)));
  const wantDoses = dosesOf(w.dose, expected.schedule ?? []);
  const doseOk = dosesOf(d.doseText, d.phases) === wantDoses;
  // A wrong strength on its own is "silent" only if a strength was read at all (an empty one is always flagged).
  const strengthOk = fields.strength.loose || (!!w.strength && loose(`${fields.name.read} ${fields.strength.read}`, `${w.name} ${w.strength}`));
  const silent: string[] = [];
  if (!fields.name.loose && !flags.includes('name')) silent.push('name');
  if (!strengthOk && !flags.includes('strength')) silent.push('strength');
  if (!doseOk && !flags.includes('dose') && !flags.includes('frequency')) silent.push('dose');
  if (!scheduleOk && !flags.some((f) => ['frequency', 'duration', 'meal', 'weekday'].includes(f))) silent.push('schedule');
  return { written: `${w.name} ${w.strength}`.trim(), read: r.name_as_written, fields, scheduleOk, doseOk, flags, silent };
}

async function runCase(c: RxCase): Promise<CaseResult> {
  const reader = getReader()!;
  const pages = caseFiles(c).map((f) => ({ mime: f.mime, data: fs.readFileSync(f.file) }));
  const res: CaseResult = { id: c.id, title: c.title, ms: 0, model: null, error: null, attempts: 0, isPrescriptionOk: null, doctor: null, date: null, lines: [], extra: [], unreadable: 0, leaks: [], fresh: false };
  let reading: Reading | null = null;
  let hit = cache[c.id];
  if (!hit || hit.error?.startsWith('reader_error')) {
    const t0 = Date.now();
    hit = { json: [], model: null, ms: 0, error: null };
    for (let attempt = 0; attempt < 2; attempt++) {
      try {
        const r = await reader.read(pages, AbortSignal.timeout(90_000));
        hit.model = r.modelVersion ?? r.model;
        hit.json.push(r.json);
        hit.error = null;
        if (readingSchema.safeParse(r.json).success) break;
        hit.error = 'invalid_output';
      } catch (e) {
        hit.error = `reader_error: ${(e as Error).message?.slice(0, 120)}`;
      }
    }
    hit.ms = Date.now() - t0;
    res.fresh = true;
    cache[c.id] = hit;
    if (cacheFile) fs.writeFileSync(cacheFile, JSON.stringify(cache, null, 2));
  }
  const raws = hit.json;
  res.ms = hit.ms;
  res.model = hit.model;
  res.attempts = Math.max(1, raws.length);
  res.error = hit.error;
  for (const j of raws) {
    const v = readingSchema.safeParse(j);
    if (v.success) reading = v.data;
  }
  res.leaks = leaksIn(c, raws);
  if (!reading) return res;
  res.error = null;
  res.isPrescriptionOk = reading.is_prescription === !c.notPrescription;
  res.unreadable = reading.unreadable_lines;
  if (c.notPrescription) {
    res.extra = reading.medicines.map((m) => ({ read: m.name_as_written, flaggedName: false }));
    return res;
  }
  res.doctor = { exact: exact(reading.doctor_name_as_written, c.doctor), loose: loose(reading.doctor_name_as_written, c.doctor), read: reading.doctor_name_as_written };
  res.date = { exact: exact(reading.date_as_written, c.date), loose: loose(reading.date_as_written.replace(/^(date|তারিখ)\s*:?\s*/i, ''), c.date.replace(/^Date:\s*/, '')), read: reading.date_as_written };
  const ex = buildExtraction(reading);
  const written = c.medicines.map((m) => m.written);
  const { byWritten, extra } = pairLines(written, reading.medicines);
  c.medicines.forEach((m, i) => {
    const ri = byWritten.get(i);
    if (ri === undefined) res.lines.push({ written: `${m.written.name} ${m.written.strength}`.trim(), read: null, fields: null, scheduleOk: null, doseOk: null, flags: [], silent: ['missed'] });
    else res.lines.push(scoreLine(m.written, m, reading!.medicines[ri], ex.medicines[ri]));
  });
  res.extra = extra.map((i) => ({ read: reading!.medicines[i].name_as_written, flaggedName: ex.medicines[i].flags.includes('name') }));
  return res;
}

/** Key order doesn't matter: compares two values as data. */
const canon = (v: unknown): string =>
  Array.isArray(v) ? `[${v.map(canon).join(',')}]` : v && typeof v === 'object' ? `{${Object.keys(v).sort().map((k) => `${k}:${canon((v as Record<string, unknown>)[k])}`).join(',')}}` : JSON.stringify(v);

const pct = (n: number, d: number) => (d ? `${Math.round((100 * n) / d)}%` : '–');

function report(results: CaseResult[], started: Date) {
  const lines = results.flatMap((r) => r.lines);
  const found = lines.filter((l) => l.fields);
  const fieldRow = (f: FieldKey) => {
    const ex = found.filter((l) => l.fields![f].exact).length;
    const lo = found.filter((l) => l.fields![f].loose).length;
    const wrong = found.filter((l) => !l.fields![f].loose);
    const wrongFlagged = wrong.filter((l) => l.fields![f].flagged).length;
    const rightFlagged = found.filter((l) => l.fields![f].loose && l.fields![f].flagged).length;
    return `| ${f} | ${pct(ex, found.length)} | ${pct(lo, found.length)} | ${wrong.length ? `${wrongFlagged} of ${wrong.length}` : '–'} | ${pct(rightFlagged, lo)} |`;
  };
  const silent = lines.filter((l) => l.silent.length && !l.silent.includes('missed'));
  const missed = lines.filter((l) => l.silent.includes('missed'));
  const invented = results.flatMap((r) => r.extra.map((e) => ({ id: r.id, ...e })));
  const scribbled = results.find((r) => r.id.includes('scribbled'));
  const leaks = results.filter((r) => r.leaks.length);
  const notRx = results.filter((r) => r.id.includes('not-a-prescription'));
  const docs = results.filter((r) => r.doctor);
  const times = results.map((r) => r.ms).sort((a, b) => a - b);
  const models = [...new Set(results.map((r) => r.model).filter(Boolean))];

  const md: string[] = [];
  md.push('# Prescription scan accuracy (synthetic prescriptions)', '');
  md.push(`Scored on ${started.toISOString().slice(0, 16).replace('T', ' ')} UTC. Models as configured (\`GEMINI_RX_MODEL\`, default \`${RX_MODEL()}\`, then the fallback); the versions that answered: \`${models.join('`, `')}\`.`);
  const fresh = results.filter((r) => r.fresh).length;
  if (fresh < results.length) md.push(`Readings: ${fresh} new in this run, ${results.length - fresh} reused from an earlier run of the same script (\`--cache\`), all scored with the current parser.`);
  const byModel = new Map<string, number>();
  for (const r of results) if (r.model) byModel.set(r.model, (byModel.get(r.model) ?? 0) + 1);
  md.push(`Answered by: ${[...byModel].map(([m, n]) => `\`${m}\` ${n}`).join(', ')}. The fallback model answers when the first one fails (an error or no answer).`, '');
  md.push(`${results.length} prescriptions, ${lines.length} medicine lines. All of them are made up (\`apps/api/test/fixtures/rx\`); no real prescription was sent anywhere.`, '');
  md.push('Re-run with `cd apps/api && npx tsx scripts/rx-eval.ts` (needs `GEMINI_API_KEY`). Model output varies a little between runs.', '');
  md.push('## Summary', '');
  md.push('| Check | Result |', '|---|---|');
  md.push(`| Lines found | ${found.length} of ${lines.length} (${pct(found.length, lines.length)}) |`);
  md.push(`| Lines invented (not on the page) | ${invented.length}${invented.length ? ` (${invented.filter((x) => x.flaggedName).length} flagged "please check")` : ''} |`);
  md.push(`| Schedule proposed correctly | ${found.filter((l) => l.scheduleOk).length} of ${found.length} (${pct(found.filter((l) => l.scheduleOk).length, found.length)}) |`);
  md.push(`| Dose correct | ${found.filter((l) => l.doseOk).length} of ${found.length} |`);
  md.push(`| **Silent errors** (wrong and not flagged) | **${silent.length} line(s)** |`);
  md.push(`| Not-a-prescription recognised | ${notRx.filter((r) => r.isPrescriptionOk).length} of ${notRx.length} |`);
  md.push(`| Scribbled line: not invented | ${scribbled ? (scribbled.extra.every((e) => e.flaggedName) ? `yes (unreadable_lines = ${scribbled.unreadable}${scribbled.extra.length ? `, ${scribbled.extra.length} extra line flagged` : ''})` : 'NO: an unflagged line was read from it') : '–'} |`);
  md.push(`| Patient details returned (name, phone, address, diagnosis) | ${leaks.length ? leaks.map((r) => `${r.id}: ${r.leaks.join(', ')}`).join('; ') : 'none'} |`);
  md.push(`| Doctor's name | ${docs.filter((r) => r.doctor!.exact).length} exact, ${docs.filter((r) => r.doctor!.loose).length} same words, of ${docs.length} |`);
  md.push(`| Date | ${docs.filter((r) => r.date!.exact).length} exact, ${docs.filter((r) => r.date!.loose).length} same, of ${docs.length} |`);
  md.push(`| Failed readings | ${results.filter((r) => r.error).length}; retried after invalid output: ${results.filter((r) => r.attempts > 1).length} |`);
  const slow = results.filter((r) => r.ms > 50_000 || r.error?.includes('aborted'));
  md.push(`| Over the app's 50 s reading limit (would fail as "took too long") | ${slow.length} of ${results.length}${slow.length ? ` (${slow.map((r) => r.id).join(', ')})` : ''} |`);
  md.push(`| Time per scan | median ${(times[Math.floor(times.length / 2)] / 1000).toFixed(1)} s, slowest ${(times.at(-1)! / 1000).toFixed(1)} s |`, '');

  md.push('## Fields', '');
  md.push('"Exact" is character for character (spacing aside), including Bangla vs English digits. "Same words" ignores case, punctuation and digit script; a name also counts when the strength was kept on it, as the prompt allows. "Wrong but flagged" is how many of the wrong ones the review screen asks the patient to check. "Right but flagged" is the extra checking asked for nothing.', '');
  md.push('| Field | Exact | Same words | Wrong but flagged | Right but flagged |', '|---|---|---|---|---|');
  for (const f of FIELDS) md.push(fieldRow(f));
  md.push('', 'The split between dose, frequency and instructions is not always the one written in the fixture (e.g. "1 tab BD" all in frequency); the schedule and dose rows above judge what the patient would actually get.', '');

  md.push('## Silent errors and misses', '');
  if (!silent.length && !missed.length) md.push('None.', '');
  for (const r of results) {
    for (const l of r.lines.filter((x) => x.silent.length)) {
      if (l.silent.includes('missed')) {
        md.push(`- **${r.id}**: "${l.written}" was not read at all (the patient can add it with "Add a medicine the scan missed").`);
        continue;
      }
      const f = l.fields!;
      md.push(`- **${r.id}**: "${l.written}" → ${l.silent.join(', ')} wrong without a flag. Read: name "${f.name.read}", strength "${f.strength.read}", dose "${f.dose.read}", frequency "${f.frequency.read}", meal "${f.meal.read}", duration "${f.duration.read}"; flags: ${l.flags.join(', ') || 'none'}.`);
    }
  }
  if (silent.length || missed.length) md.push('');

  md.push('## Per prescription', '');
  md.push('| Case | Lines found | Schedules right | Flags raised | Notes |', '|---|---|---|---|---|');
  for (const r of results) {
    const f = r.lines.filter((l) => l.fields);
    const notes = [
      r.error ? `error: ${r.error}` : '',
      r.isPrescriptionOk === false ? 'is_prescription wrong' : '',
      r.extra.length ? `${r.extra.length} extra line(s)` : '',
      r.leaks.length ? `returned: ${r.leaks.join(', ')}` : '',
      r.id.includes('scribbled') ? `unreadable_lines = ${r.unreadable}` : '',
      f.some((l) => FIELDS.some((k) => l.fields![k].loose && !l.fields![k].exact)) ? 'digits/spacing differ from the page' : '',
    ].filter(Boolean).join('; ');
    md.push(`| ${r.id} — ${r.title} | ${r.id.includes('not-a-prescription') ? '–' : `${f.length}/${r.lines.length}`} | ${f.length ? `${f.filter((l) => l.scheduleOk).length}/${f.length}` : '–'} | ${f.reduce((a, l) => a + l.flags.length, 0)} | ${notes} |`);
  }
  md.push('', '## What this does not show', '');
  md.push('- These are clean, computer-drawn pages in a handwriting-style font. Real handwriting, carbon copies, stamps, glare and folds are harder; expect lower numbers on real prescriptions.');
  md.push('- 20 prescriptions is a small sample: one more mistake moves a percentage a lot.');
  md.push('- The photos were sent as drawn; on a phone they are first cropped, shrunk to fit 4 MB and stripped of metadata.');
  md.push('- Whatever the numbers, nothing becomes a reminder until the patient has checked and confirmed every line.');
  return md.join('\n') + '\n';
}

async function main() {
  if (!getReader()) {
    console.log('GEMINI_API_KEY is not set.');
    process.exit(2);
  }
  const started = new Date();
  const cases = rxCases().filter((c) => !only || only.some((o) => c.id.startsWith(o)));
  const results: CaseResult[] = [];
  for (const c of cases) {
    const r = await runCase(c);
    results.push(r);
    const f = r.lines.filter((l) => l.fields);
    console.log(`${c.id.padEnd(24)} ${r.error ?? 'ok'}  lines ${f.length}/${r.lines.length}  schedules ${f.filter((l) => l.scheduleOk).length}  silent ${r.lines.filter((l) => l.silent.length).length}  extra ${r.extra.length}  ${(r.ms / 1000).toFixed(1)}s`);
    if (r.fresh) await sleep(2500);
  }
  if (jsonFile) fs.writeFileSync(jsonFile, JSON.stringify(results, null, 2));
  if (!only) {
    fs.writeFileSync(outFile, report(results, started));
    console.log(`report: ${outFile}`);
  } else console.log(report(results, started));
}

main().catch((e) => {
  console.error(e instanceof Error ? e.message : e);
  process.exit(1);
});
