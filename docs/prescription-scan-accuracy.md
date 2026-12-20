# Prescription scan accuracy (synthetic prescriptions)

Scored on 2026-12-20 16:16 UTC. Models as configured (`GEMINI_RX_MODEL`, default `gemini-flash-latest`, then the fallback); the versions that answered: `gemini-3.5-flash-lite`, `gemini-3.8-flash`.
Readings: 0 new in this run, 20 reused from an earlier run of the same script (`--cache`), all scored with the current parser.
Answered by: `gemini-3.5-flash-lite` 14, `gemini-3.8-flash` 6. The fallback model answers when the first one fails (an error or no answer).

20 prescriptions, 40 medicine lines. All of them are made up (`apps/api/test/fixtures/rx`); no real prescription was sent anywhere.

Re-run with `cd apps/api && npx tsx scripts/rx-eval.ts` (needs `GEMINI_API_KEY`). Model output varies a little between runs.

## Summary

| Check | Result |
|---|---|
| Lines found | 40 of 40 (100%) |
| Lines invented (not on the page) | 0 |
| Schedule proposed correctly | 39 of 40 (98%) |
| Dose correct | 39 of 40 |
| **Silent errors** (wrong and not flagged) | **1 line(s)** |
| Not-a-prescription recognised | 1 of 1 |
| Scribbled line: not invented | yes (unreadable_lines = 0) |
| Patient details returned (name, phone, address, diagnosis) | none |
| Doctor's name | 19 exact, 19 same words, of 19 |
| Date | 17 exact, 18 same, of 19 |
| Failed readings | 0; retried after invalid output: 0 |
| Over the app's 50 s reading limit (would fail as "took too long") | 3 of 20 (07-weekly, 08-alternate, 09-syrup) |
| Time per scan | median 7.5 s, slowest 684.3 s |

## Fields

"Exact" is character for character (spacing aside), including Bangla vs English digits. "Same words" ignores case, punctuation and digit script; a name also counts when the strength was kept on it, as the prompt allows. "Wrong but flagged" is how many of the wrong ones the review screen asks the patient to check. "Right but flagged" is the extra checking asked for nothing.

| Field | Exact | Same words | Wrong but flagged | Right but flagged |
|---|---|---|---|---|
| name | 100% | 100% | – | 0% |
| strength | 100% | 100% | – | 5% |
| dose | 70% | 70% | 0 of 12 | 0% |
| frequency | 73% | 75% | 1 of 10 | 0% |
| meal | 100% | 100% | – | 0% |
| duration | 93% | 93% | 1 of 3 | 8% |

The split between dose, frequency and instructions is not always the one written in the fixture (e.g. "1 tab BD" all in frequency); the schedule and dose rows above judge what the patient would actually get.

## Silent errors and misses

- **12-four-times**: "Cap. Amoxicillin 500 mg" → dose, schedule wrong without a flag. Read: name "Cap. Amoxicillin 500 mg", strength "500 mg", dose "", frequency "১+১+১", meal "খাবারের পরে", duration "৫ দিন"; flags: none.

## Per prescription

| Case | Lines found | Schedules right | Flags raised | Notes |
|---|---|---|---|---|
| 01-printed-en — Printed, English abbreviations | 2/2 | 2/2 | 0 |  |
| 02-printed-bn — Printed, Bangla words and digits | 2/2 | 2/2 | 0 |  |
| 03-handwritten-en — Handwritten, English, 'cont.' and BD | 2/2 | 2/2 | 0 |  |
| 04-handwritten-bn — Handwritten, Bangla | 2/2 | 2/2 | 0 |  |
| 05-taper — A tapering course | 1/1 | 1/1 | 1 |  |
| 06-as-needed — As needed (SOS and প্রয়োজনে) | 2/2 | 2/2 | 1 |  |
| 07-weekly — Once a week on a named day | 1/1 | 1/1 | 0 |  |
| 08-alternate — Every other day | 1/1 | 1/1 | 0 |  |
| 09-syrup — Syrup by spoonful, 'দিনে ২ বার' | 1/1 | 1/1 | 0 |  |
| 10-halves — Half tablets | 1/1 | 1/1 | 0 | digits/spacing differ from the page |
| 11-drops-cream — Eye drops QDS and an ointment at bedtime | 2/2 | 2/2 | 0 |  |
| 12-four-times — Four times a day, and a bedtime tablet | 2/2 | 1/2 | 0 |  |
| 13-gaps — No strength on one line, no length on another | 2/2 | 2/2 | 2 |  |
| 14-lookalike-names — Brand names close to other medicines (never 'corrected') | 3/3 | 3/3 | 0 |  |
| 15-poor-photo — Tilted, blurred, low-contrast photo | 3/3 | 3/3 | 0 |  |
| 16-two-pages — Two pages | 4/4 | 4/4 | 1 |  |
| 17-pdf — Printed discharge advice as a PDF (with a diagnosis that must not be returned) | 3/3 | 3/3 | 1 |  |
| 18-not-a-prescription — A pharmacy receipt, not a prescription | – | – | 0 |  |
| 19-scribbled-line — One line scribbled out and unreadable | 1/1 | 1/1 | 0 | unreadable_lines = 0 |
| 20-dense-mixed — Five lines, Bangla and English mixed, with a diagnosis | 5/5 | 5/5 | 1 |  |

## What this does not show

- These are clean, computer-drawn pages in a handwriting-style font. Real handwriting, carbon copies, stamps, glare and folds are harder; expect lower numbers on real prescriptions.
- 20 prescriptions is a small sample: one more mistake moves a percentage a lot.
- The photos were sent as drawn; on a phone they are first cropped, shrunk to fit 4 MB and stripped of metadata.
- Whatever the numbers, nothing becomes a reminder until the patient has checked and confirmed every line.
