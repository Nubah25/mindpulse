# Voice journal

A voice note is the patient's own recording. MindPulse keeps it so they can listen to it again on the web or the
phone. It is **never transcribed**, never sent to a speech or AI service, and never analysed. What the patient hears
back is exactly what they recorded.

> Your voice notes are saved as recordings so you can listen to them again. We don't turn them into text. You can
> delete them at any time. *(Shown at sign-up and in Settings, in English and Bangla.)*

## What the patient sees

| Step | Web (`apps/web/src/journal/`) | Phone (`apps/mobile/lib/features/journal/`) |
| --- | --- | --- |
| Record | `VoiceRecorder.tsx`, `useRecorder.ts`: MediaRecorder (MP4 where the browser can, otherwise Opus in WebM), level meter, pause/resume, time limit, "we can't hear you well" hint | `voice_recorder.dart`: `record` package, AAC-LC 44.1 kHz 96 kbps mono, echo cancellation / noise suppression / auto-gain **off** so the voice sounds like the person |
| Review | Listen back, optional title, optional mood face (1–5), Save / Record again / Discard | Same |
| Offline | `voiceQueue.ts`: IndexedDB `mindpulse-voice`, retried with back-off; *Waiting to upload* in the list; signing out warns first | `voice_queue.dart`: files in app storage, same rules |
| List | `Journal.tsx`: All / Written / Voice filters, grouped by day, *Show more*; `VoicePlayer.tsx` cards with a waveform and Play | `journal_screen.dart`, `voice_entry.dart` |
| Play | `JournalAudio.tsx`: one shared `<audio>`; only one note plays at a time; music pauses | `journal_audio.dart`: one player; cached on the phone after the first play (100 MB, least recently used first) |
| Open a note | Waveform seek bar (slider, keyboard, announces "0:12 of 0:45"), ±10 s, speed 1× / 1.25× / 1.5×, rename, change mood, **Download original**, Delete | Same; Download shares the original file |

Older entries made before recordings were kept show their old text with the note *Audio wasn't kept for this older
entry*. Nothing old was deleted.

## API (`apps/api/src/routes/journal.ts`)

| Route | What it does |
| --- | --- |
| `POST /journal/voice` | `multipart/form-data`: `audio` file plus `clientEntryId`, `durationMs`, `recordedAt`, `sha256`, optional `title`, `mood`, `waveform`, `source`. The old JSON transcript upload answers `410 update_app`. |
| `GET /journal?type=all\|text\|voice&cursor=` | Pages of 20. No audio or links in the list. |
| `GET /journal/settings` | `{ maxSeconds }`, so both apps use one server setting. |
| `GET /journal/:id`, `PATCH /journal/:id` | Read; change only `title` and/or `mood`. The audio can never be replaced. |
| `GET /journal/:id/audio-url?variant=original\|playback` | A signed link, valid for **10 minutes**. |
| `GET /journal-audio/:token` | Streams the bytes with `Range` (206 / 416). `Cache-Control: private, no-store`. |
| `DELETE /journal/:id` | Removes the original and any playback copy; old links stop working at once. |

**Saving, step by step:**
1. Check the file by its bytes, not its name: M4A/MP4, WebM or Ogg.
2. Check the size (up to 4 MB) and the length (up to `VOICE_JOURNAL_MAX_SECONDS`, default 60).
3. Check that the SHA-256 matches what the app sent. A mismatch is a retryable error, and nothing is kept.
4. Store the file, then read it back and verify it.
5. Create the entry. If the database write fails, the stored file is deleted. If the file write fails, no entry is created.

The same `clientEntryId` sent twice gives one entry, so a retry from the queue can't make a duplicate.

**Playback copy.** A browser recording (WebM, Ogg, or a fragmented MP4) often has no duration or seek index, and Safari
can't play WebM. For those, the server also makes a repackaged **playback copy** with `ffmpeg` and keeps it alongside
the original. A phone's M4A plays everywhere, so it gets no copy. **Download always gives the original**, byte for byte.

## Storage (`apps/api/src/lib/storage.ts`)

| `STORAGE_DRIVER` | Where | Used by |
| --- | --- | --- |
| `postgres` (default) | `stored_files` table, AES-256-GCM encrypted | Vercel + Neon (live site) |
| `local` | Encrypted files under `STORAGE_DIR` | Docker (`journal_audio` named volume, so recordings survive `docker compose down && up`) and local dev |

**Encryption.** Titles are encrypted like other journal text.

**Deleting.** If deleting a stored file fails, it is recorded and retried later:
- on a long-running server, by an hourly job;
- on Vercel, whenever the patient deletes another note.

**No automatic clean-up.** No job ever deletes recordings on a schedule. A recording goes only when the patient
deletes it or deletes their account.

## Privacy and safety

**Who can see a note**
- Only the owner can see, play or download a note. Anyone else, including admins, gets `404`.
- Voice notes never enter the moderation queue, and no admin or staff screen shows them.
- Links and keys are never logged.

**Safety checks**
- Crisis words are checked in the **typed title only**. A crisis title opens Emergency Support.
- Saving with the **lowest mood face** creates a `comfort` support event (`voice_low_mood`). The Journal then shows a
  gentle card with:
  - Talk to a Helpline
  - Open My Safe Box
  - Talk to the Companion
  - Get support now

  It doesn't redirect, and the patient can close it.
- *Get support now* is always on the recording, review and opened-note screens.

**Risk index**
- A voice note adds **nothing** to the journal or voice parts of the score. Those values stay `null`, never `0`.
- It does count for activity, and for late night by the time it was **recorded**.
- A note uploaded later from the phone's queue counts on the day it was recorded. See [risk-model.md](risk-model.md).

**Reports and data**
- **PDF report:** shows only how many entries were voice notes.
- **Download my data:** each voice note comes with its details and a download link to the original, valid for 24 hours.
- **Delete my data:** removes every recording.

## Configuration

| Variable | Default | |
| --- | --- | --- |
| `VOICE_JOURNAL_MAX_SECONDS` | `60` | 10–300. The apps read it from `/journal/settings`. |
| `STORAGE_DRIVER` | `postgres` | or `local` |
| `STORAGE_DIR` | `./storage-data` | for `local` |

On Vercel, `node_modules/ffmpeg-static/ffmpeg` is bundled with the API function (`vercel.json` → `includeFiles`) for
playback copies. Uploads stay under Vercel's ~4.5 MB request limit because of the 4 MB file cap.

## Tests

| Where | What |
| --- | --- |
| `apps/api/test/integration/voice-journal.test.ts` | Byte-for-byte storage and SHA-256 with `variant=original`; the language model is never called and no transcript is stored or returned; Range 206; owner-only / admin 404 / expired and forged links; duplicate `clientEntryId`; failed DB write → no file, failed file write → no entry; delete removes both files; wrong type, too big, too long; comfort event; crisis title; risk index `null` handling and late uploads |
| `apps/api/test/unit/storage.test.ts` | Local disk driver, sniffing, playback-copy rules, waveform cleaning |
| `apps/web/e2e/voice-journal.spec.ts` | Playwright with Chromium's fake microphone: record → review → save → list → play; offline save then one upload; microphone blocked; expired link renewed mid-play; one note at a time; opened note (seek, skip, speed, rename, mood, download, delete); comfort card; Settings text; **axe WCAG 2.2 AA on every state in light and dark** |
| `apps/web/test/voice.test.mjs` | Format choice, back-off, waveform, queue rules |
| `apps/mobile/test/voice_journal_test.dart`, `voice_playback_test.dart` | Record → save → list → play, refused microphone, offline queue, cancel confirm, comfort card, cache, expired link, filters, opened note; Flutter tap-target / label / contrast guidelines in light and dark |

**Not automated:** playback across real devices (Android app, Chrome, Safari, Firefox, each recording played on the
others). Run that by hand. In tests, Chromium's fake microphone and the Flutter fakes stand in for real hardware.
