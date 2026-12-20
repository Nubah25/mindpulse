# Prescription scanning

A patient photographs a prescription (or picks a PDF). MindPulse reads it, proposes a schedule for each medicine,
and the patient checks and confirms every line. Only then are reminders set. Typing the medicines in by hand uses the
same form.

Accuracy on synthetic prescriptions: [prescription-scan-accuracy.md](prescription-scan-accuracy.md).

## Rules the feature keeps

- **The patient decides.** Nothing becomes a medicine or a reminder until the patient has confirmed each line and
  pressed *Save and set reminders*. There is no automatic path, and no setting that adds one.
- **Copy, never calculate.** Doses are kept exactly as written ("½", "১", "2 চামচ"). Nothing is converted, rounded,
  worked out or filled in. A line with no dose anywhere can't be saved until the patient types the dose.
- **No silent changes.** A medicine name is never swapped for a generic, a brand or a "corrected" spelling. Anything
  the reader was unsure about, or that is missing, is marked *Please check this* and must be ticked before the card
  can be confirmed.
- **No medical advice.** The screens say what was read and ask the patient to compare it with their prescription,
  with a short disclaimer on the review and detail screens. They don't comment on the medicines.
- **Private.** Only the patient sees their scans and photos. Admins and pharmacists have no screen, endpoint or
  export for them; anyone else gets 404.

## How a scan flows

1. **Consent, once.** The first scan explains that the photo goes to Google's Gemini service and asks the patient to
   agree. They can withdraw in *Medicine settings*.
2. **Photo.** Up to 3 pages: JPG, PNG or PDF. On the phone and web the patient can rotate and crop. Photos over 4 MB
   are shrunk on the device; PDFs over 4 MB are refused. Location and other metadata are removed on the device and
   again on the server. The server checks the file type from its bytes, not its name.
3. **Upload** (`POST /medicine/prescription-scans`, multipart, with a `clientScanId` so a retry makes one scan). The
   server stores the pages encrypted under random keys (`prescriptions/{userId}/{uuid}.{ext}`) and answers at once
   with `processing`.
4. **Reading.** Gemini *transcribes* each medicine line as written (name, form, strength, dose, frequency, meal,
   duration, instructions, a confidence for each field and where the line is on the page). It is told not to return
   anything about the patient, only the medicines, the doctor's name and the date. The answer must match a strict
   schema; invalid output is retried once. The reading has 50 seconds; if it is cut off (serverless), the next look
   at the scan picks it up again, up to 3 tries.
5. **Parsing** (`apps/api/src/lib/rxParser.ts`, deterministic). Each line becomes proposed *phases*: parts of the
   day with the dose for each, food timing, how often (daily, every other day, weekly on a day) and how long, or
   "as needed". It understands `1+0+1`, `১+০+১`, `½+0+½`, 4-part patterns, OD/BD/TDS/QDS, "দিনে ২ বার", a/c and p/c,
   খাবারের আগে/পরে, খালি পেটে, ৭ দিন / x 7d / ২ সপ্তাহ / ১ মাস, চলবে / cont., SOS / প্রয়োজনে, weekly and
   একদিন পর পর, শোবার আগে / HS, and tapers ("1+0+1 × 5 days, then 0+0+1 × 5 days"). Anything else is left out and
   flagged.
6. **Review.** The patient sees each card next to the photo (tap a line to zoom to where it was read), edits
   anything, ticks the flagged fields, removes lines that aren't medicines and adds any the scan missed. Then
   *Looks right* on each card, and *Save and set reminders*.
7. **Saved.** The medicines are created with their phases, start date and end date. Reminders are made from the
   patient's own daily times (wake-up, meals, bedtime) and meal offsets, which they check once before the first save.
   If *Keep prescription photos* is off, the photos are deleted now.

If the reading fails, the patient sees why (not a prescription, nothing read, timed out, service problem) and can
try another photo or type the medicines in.

## Reminders

- The server keeps the list of doses (`GET /medicine/schedule`). The phone schedules its local notifications from
  that list, so reminders work offline; the web shows the same doses on *Today* and *Medicine*.
- A daily cron (`/api/v1/internal/cron/daily`, `vercel.json`, needs `CRON_SECRET`) extends each medicine's reminders
  ahead and tidies up. Locally the job runner does the same at 03:00.
- Editing a schedule changes upcoming reminders only; past answers (taken / skipped) are kept. Pausing, stopping
  and finished courses stop reminders. A medicine with no end date asks now and then whether it's still being taken.

## Photos: how long they are kept

| Situation | What happens to the photo |
|---|---|
| Saved, *Keep prescription photos* on (default) | Kept until the patient deletes it, the scan, or the account |
| Saved, *Keep prescription photos* off | Deleted as soon as the scan is saved |
| Discarded | Deleted at once, with what was read |
| Left *Ready to check* or *Couldn't read* | Deleted 30 days after the upload. From day 27 the patient gets one push (no medicine names) and the scan shows the date |
| Account deleted | Deleted with everything else |

When a photo is deleted, `image_deleted_at` is set; what was read stays until the patient discards the scan.
Photos are only served through a short-lived signed link (10 minutes) with `Cache-Control: private, no-store`; there
is no service worker caching them. The server never logs photos, signed links, medicine names or what was read.

*Download my data* includes each scan and what was read (decrypted for the patient), but not the photos.

## Before scanning: older uploads

Prescription files uploaded before scanning existed (once reviewed by a pharmacist) stay for the patient to open or
delete, with any note they were given. Nothing new can be uploaded, and staff can no longer see them. Sign-up offers
"Scan my prescription after signing up" instead of a file upload.

## API

| Endpoint | What it does |
|---|---|
| `POST /medicine/prescription-scans` | Upload 1–3 pages; starts the reading |
| `GET /medicine/prescription-scans` | The patient's scans |
| `GET /medicine/prescription-scans/:id` | One scan, with the draft to review when ready |
| `GET /medicine/prescription-scans/:id/image-url?page=n` | A 10-minute link to one page |
| `GET /medicine/prescription-image/:token` | The page itself (no-store) |
| `POST /medicine/prescription-scans/:id/confirm` | Save the checked medicines; sets reminders |
| `DELETE /medicine/prescription-scans/:id/images` | Delete the photos, keep the medicines |
| `DELETE /medicine/prescription-scans/:id?stopMedicines=` | Discard a scan; for a saved one, stop or keep its medicines |
| `GET/PUT /me/medicine-settings` | Daily times, meal offsets, keep photos, scan consent |
| `POST /medicine/prescriptions` | Add a medicine by hand (same phases as a scan) |
| `GET /medicine/uploads`, `GET /medicine/uploads/:id/file`, `DELETE /medicine/uploads/:id` | Older uploads |

All of them are patient-only; anyone else gets 404. The full contract is in `packages/api-contract/openapi.yaml`.

## Settings and environment

| Variable | Use |
|---|---|
| `GEMINI_API_KEY` | Needed for reading; without it a scan fails with "isn't available right now" and the patient types the medicines in |
| `GEMINI_RX_MODEL` / `GEMINI_RX_FALLBACK_MODEL` | Models for reading (default `gemini-flash-latest`, then `gemini-flash-lite-latest`) |
| `CRON_SECRET` | Lets Vercel's daily cron run (reminders ahead, photo clean-up); without it the cron endpoint refuses |
| `FILE_STORAGE` | Where photos are stored (`postgres`: encrypted rows that go with the account) |

## Tests

- `apps/api/test/unit/rxParser.test.ts`: the parser, line by line.
- `apps/api/test/unit/rxCases.test.ts`: the 20 synthetic prescriptions in `apps/api/test/fixtures/rx` give the
  expected schedules and flags (offline).
- `apps/api/test/integration/prescriptionScans.test.ts`, `rxPhases.test.ts`, `rxReminders.test.ts`: upload, privacy,
  review, confirm, reminders, cron and photo clean-up, with a fake reader.
- Web: `apps/web/test/rx-schedule.test.mjs`; phone: `apps/mobile/test/rx_scan_test.dart` (including 320 px, 200 %
  text, Bangla, and tap-target, label and contrast checks).
- With the real model, synthetic prescriptions only: `cd apps/api && npx tsx scripts/rx-eval.ts` writes
  [prescription-scan-accuracy.md](prescription-scan-accuracy.md). `node scripts/rx-fixtures-render.mjs` redraws the
  images after the cases change.

## Known limits

- Real handwriting is much harder than the synthetic pages; the patient's check is what keeps it safe.
- The model can drop part of a pattern with high confidence: in the accuracy run it once read "১+১+১+১" as
  "১+১+১", unflagged. The review shows the photo next to each card (tap to zoom to the line) for that reason.
- In the accuracy run the first model failed on most pages and the fallback ("lite") model answered; check the
  key's quota and the model names before relying on the first model.
- A reading that takes longer than 50 seconds fails as "took too long" (the patient can try again or type it in).
  The reader now stops waiting at the limit itself, because the client did not always honour the abort.
- What the reader put in the wrong field is put back where it belongs only when it is unambiguous: a bare
  "1+0+1" in the dose field, or a taper's next step in the instructions (then the schedule is flagged).
- The 30-day photo clean-up counts from the upload and relies on the daily cron; the push also needs FCM.
- A Bangla zero (০) looks like an English 0, so the reader sometimes copies one as the other. The schedule is the
  same either way, and the patient sees the text as read.
