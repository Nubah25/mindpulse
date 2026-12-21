<p align="center">
  <img src="assets/brand/mindpulse-mark.png" alt="MindPulse logo" width="96">
</p>

# MindPulse

MindPulse is a mental-wellbeing platform for Android and the web, in English and Bangla. It is built around a
five-step **Care Loop**: Detect → Support → Check in → Suggest → Monitor.

**[Live site](https://mindpulse-care.vercel.app)** · **[Android app](https://mindpulse-care.vercel.app/download)** · **[Demo walkthrough](#demo-walkthrough)** · **[Setup](#setup)**

> **Clinical disclaimer:** MindPulse supports wellbeing. It does not diagnose and does not replace a doctor.

<p align="center">
  <img src="docs/ui/companion-top-actions/after-web-desktop-light.png" alt="Companion chat on the web" width="68%">
  <img src="docs/ui/companion-top-actions/after-phone-393-light.png" alt="Companion chat on Android" width="24%">
</p>

## Features

- **Companion chat** with a crisis check that points people to helplines
- **Weekly Progress** check-ins, monthly assessments and PDF reports
- **Voice journal**, stored encrypted, and a private Safe Box
- **Medicines:** prescription scanning the patient confirms, with reminders on the phone
- **Five calming games** and music for your mood
- **Staff portal** for medicine review, analytics, moderation and audit logs

## Team

Built for CSE 299 by Group 4, "Code & Co": [Nubah25](https://github.com/Nubah25),
[sunjidaislam](https://github.com/sunjidaislam) and [Tanzila0710](https://github.com/Tanzila0710).

## Architecture

```
┌──────────────────┐   ┌──────────────────────────────┐
│ Flutter mobile   │   │ React web portal             │
│ (patient)        │   │ /app (patient) /admin (admin)│
└────────┬─────────┘   └──────────────┬───────────────┘
         │  HTTPS REST + JWT           │
         ▼                             ▼
┌──────────────────────────────────────────────────────┐
│ Node.js / Express API (TypeScript, Prisma, Zod)      │
└───────┬───────────────┬──────────────────┬───────────┘
        ▼               ▼                  ▼
  PostgreSQL       AI service (FastAPI)   Gemini · STT · FCM
  (single source   scikit-learn, librosa
   of truth)
```

Both clients go through the same REST API (`/api/v1`). Firebase is used only for push. When the API runs as
a long-lived server it also offers **realtime sync**: a Socket.IO room per user (`user:{id}`) gets a
`data.changed` event after every write, so the phone and the web refresh each other at once (`GET /realtime`
tells clients whether it's available — it isn't on serverless hosting such as Vercel, where they simply refetch
on focus).

| Path | What |
| --- | --- |
| `apps/api` | Express + TypeScript + Prisma API |
| `apps/ai` | Python FastAPI service (NLP features, ML risk model) |
| `apps/web` | React + Vite portal (patient `/app`, admin `/admin`) |
| `apps/mobile` | Flutter patient app |
| `packages/games` | The five calming games (mobile + Flutter-web embed) — see [docs/games.md](docs/games.md) |
| `packages/api-contract` | OpenAPI spec (source for generated TS and Dart clients) |
| `infra` | Docker Compose, `.env.example` |

## Setup

### With Docker

```bash
cp infra/.env.example infra/.env     # fill JWT_SECRET, JWT_REFRESH_SECRET, ENCRYPTION_KEY
docker compose -f infra/docker-compose.yml up --build
docker compose -f infra/docker-compose.yml exec api npx tsx prisma/seed.ts
```

That starts Postgres, Redis, the AI service (`:8000`), the API (`:4000`, with the reminder jobs and realtime
sync) and the web portal on **http://localhost:5173** (nginx serves the build and proxies `/api` and the
realtime socket, so it's all one origin). Generate `ENCRYPTION_KEY` with
`node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"`. CI builds and starts this whole
stack on every push. Point the phone at it with `--dart-define=API_BASE_URL=http://<your-pc-ip>:4000/api/v1`.

### Without Docker (Windows/macOS/Linux)

`embedded-postgres` runs a real PostgreSQL server from npm:

```bash
npm install
cp apps/api/.env.example apps/api/.env  # fill in the secrets (see comments inside)
npm run db:dev                       # terminal 1: Postgres on :5432 (dbs mindpulse + mindpulse_test)
cd apps/api
npx prisma migrate deploy
npm run seed
npm run dev                          # API on http://localhost:4000, docs at /api/docs
```

Re-seeding wipes everything, so restart the API afterwards (it caches saved music tracks in memory). A fresh
seed leaves `rafi@` and `nadia@` due for Weekly Progress, which the full e2e run and the cross-platform test use.

Web portal (second terminal): `npm run dev -w apps/web` → http://localhost:5173
(patients at `/app`, staff at `/admin`; `/api` is proxied to the API).

Games (Flutter + Flame, `packages/games`): the web portal plays them from a Flutter web build in
`apps/web/public/games/` (not committed). Build it once, and again after changing a game:

```bash
npm run build:games -w apps/web       # needs Flutter on PATH; ~2 min
```

The sounds are synthesised by `node packages/games/tool/gen_sounds.mjs` (no third-party recordings).

Music: works out of the box. The live catalogue is Audius (no key needed), then Jamendo when `JAMENDO_CLIENT_ID`
is set in `apps/api/.env`, then 8 tracks composed for MindPulse (CC0). See [docs/music.md](docs/music.md). No audio
is ever stored; saved songs keep a reference and a label. *My Library* (songs, playlists, Recently Played) is
shared by the web and the phone.

**Open music risks** (details in [docs/music-licences.md](docs/music-licences.md)):
- Audius's terms allow only per-session caching. It's unclear whether a saved song's title and artist label, or
  the 5–15 minute shared page cache, fits that. Both can be switched off (`MUSIC_STORE_TRACK_LABELS=false`,
  `MUSIC_*_CACHE_SECONDS=0`).
- Audius's rate limits couldn't be confirmed.
- Jamendo is free for non-commercial use only.

Voice journal: recordings are stored encrypted in Postgres by default (`STORAGE_DRIVER=postgres`, also on
Vercel). Docker uses `STORAGE_DRIVER=local` with the `journal_audio` volume, so recordings survive
`docker compose down && up`. `VOICE_JOURNAL_MAX_SECONDS` (default 60) sets the length limit for both apps. See
[docs/voice-journal.md](docs/voice-journal.md).

Mobile: see [apps/mobile/README.md](apps/mobile/README.md).

### Regenerating clients

`npm run gen:api` regenerates the TypeScript types (web) and the Dart client
(`packages/api-contract/dart`, used by mobile) from `packages/api-contract/openapi.yaml`.
Shared strings: edit `apps/web/src/i18n/*.json`, then `npm run sync:i18n`.

### Reminders and push notifications

- **On the phone (always on).** Each medicine's reminder times are scheduled as local notifications on the
  device, with **Taken** and **Skipped** buttons that are logged to the API (`source: mobile`). They work
  offline and with any hosting, and follow edits made on the web.
- **From the server (spec §10).** The long-running API (`npm run dev` / `start` / Docker) runs a job every
  15 minutes: it pushes each medicine dose when it's due and marks it *missed* if nobody answers within 2
  hours; sends the Weekly Progress reminder on the person's chosen day and time once it is due (7 days after
  the last one), with at most one gentle nudge 24 hours later and never during quiet hours (22:00–08:00);
  and announces the monthly check at 10:00 local on the day it becomes due. There is no daily reminder. Vercel can't run these
  timers, so on the hosted demo the phone's own reminders do the work.
- **FCM delivery** needs a Firebase project: set `FCM_PROJECT_ID`, `FCM_CLIENT_EMAIL` and `FCM_PRIVATE_KEY`
  (from *Project settings → Service accounts → Generate new private key*). Without them pushes are a dry run.
  The app registers its token with `POST /devices` once Firebase is added to the mobile app.

### Gemini (AI companion)

**The companion needs a Gemini API key** — free from <https://aistudio.google.com/apikey>. Put it in
`apps/api/.env` as `GEMINI_API_KEY=…` (and, for the live site, in Vercel → Settings → Environment Variables).
`GEMINI_MODEL` is optional (default `gemini-flash-lite-latest` — fast, rarely overloaded on the free plan; Google's
rolling alias, so a retired version can't break it); `GEMINI_FALLBACK_MODEL` (default `gemini-flash-latest`) is tried if it keeps failing. Without a key the app stays safe (crisis keywords are still caught) but every reply is a fixed
"try again" message.

How a reply is made (`src/routes/chat.ts`, `src/lib/companion.ts`):
1. **Safety first** — keyword match + Gemini classifier. A crisis gets a fixed, human-reviewable safety message
   with helplines and the trusted-contact button; the model never improvises there.
2. **Understanding** — in parallel, a structured call reads the newest message in context: emotions (sadness,
   loneliness, stress, anxiety, anger, frustration, fear, boredom, low motivation, hopelessness, happiness,
   excitement, confusion, exhaustion), intensity, what they need (listening, comfort, motivation, information,
   distraction, practical help, celebration), language (English / Bangla / Banglish), whether it's too vague to
   act on, and any new durable preference worth remembering.
3. **Reply** — generated with the companion instructions (empathy without stock phrases, one small achievable
   step, mood-matched music, faith only when meaningful to them, medical boundaries) plus private notes for this
   turn: the understanding above, what they told the companion before, today's mood and time of day.
4. **Memory** — preferences they share ("music helps when I'm stressed", "I pray", "I go to the gym") are kept
   encrypted per person and used in later conversations; they can see and delete them in Settings.

Reliability: the last ~15 exchanges are sent as context (failed replies are left out), retries on temporary
errors with a fallback model, a 30-second timeout, a larger output limit for "thinking" models, and a
**Try again** button that regenerates a failed reply without posting the message twice.

Check reply quality against the spec's example conversations (needs the key):
`cd apps/api && npx tsx scripts/companion-eval.ts`

Generate an encryption key with:
`node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"`

## Getting the Android app

**Public download (no GitHub account needed): https://mindpulse-care.vercel.app/download**. It's also linked
as *Get the Android app* on the sign-in page. Open it on an Android phone (7.0 or newer), tap *Download*, open
the file, and allow installing from that source when asked. The app connects to the live site. The build
number and commit are shown at the bottom of *Settings*.

How it stays current:
1. Every push to `main` that passes CI builds the app (`android-release` workflow) and publishes it on the
   [android-latest release](https://github.com/Nubah25/mindpulse/releases/tag/android-latest), with an
   `app.json` (version, build, size, date).
2. That workflow then starts a site deploy, which copies both files into the site at `/download/`.

Both steps need the signing key as repository secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`).
Without them the workflow skips, and releases are built by hand with the same key and a higher build number.

To build it yourself: `cd apps/mobile && flutter build apk --release --dart-define=API_BASE_URL=https://mindpulse-care.vercel.app/api/v1`
(on an 8 GB machine, close other heavy apps first — Gradle needs ~3 GB).

## Deploying (live site)

Live at **https://mindpulse-care.vercel.app** — one Vercel project (`code-and-co1/mindpulse-care`):

- the web portal is served as static files (`apps/web/dist`);
- the API runs as a serverless function (`api/index.ts` → the same Express app), reached at `/api/v1/*`;
- the database is **Neon Postgres** via Vercel's integration (its variables are prefixed `DATABASE_URL_…`;
  `api/db-env.ts` maps them to `DATABASE_URL`).

Deploy from this folder (Flutter is needed once to build the games, which Vercel can't build):

```bash
npm run build:games -w apps/web       # only after changing a game
npx vercel@latest deploy --prod
```

`.vercelignore` keeps `.env` files, the local database and other private files out of the upload.
During the production build `apps/api/scripts/deploy-db.ts` applies migrations, loads the demo seed **only if the
database is empty** (redeploys never wipe data), and sets the staff passwords from `STAFF_ADMIN_PASSWORD` /
`STAFF_REVIEWER_PASSWORD`. It also adds the synthetic analytics cohort once (`seed.ts --cohort-only`, never wipes
anything). Production secrets (`JWT_SECRET`, `JWT_REFRESH_SECRET`, `ENCRYPTION_KEY`, staff
passwords) live only in Vercel's environment variables. The nightly risk job doesn't run on Vercel; the risk
index is still recomputed whenever a patient checks in, journals or plays.

## Demo walkthrough

About ten minutes, on the live site or a local stack. Use the demo accounts below.

1. **Sign up on the phone** (or `/register` on the web): name, age, email, an emergency contact, the
   disclaimer, then the 5-question screening. Answering the self-harm question above *Not at all* opens
   Emergency Support straight away — try it once to see the helplines and the *Call my trusted person* button.
2. **Play a game** on the phone (*Home → Calming games*), **record a voice journal** (*Home → Journal → Voice*,
   mic button; it is kept as a recording you can play back on the web too) and **chat** with the companion. In *Settings*, pick the day and time for your Weekly
   Progress reminder.
3. **Log in on the web** with the same account: Today shows the soft risk label; *Journal*, *Chat* and
   *Progress* show what you did on the phone. With a local stack, keep both open:
   changes on one appear on the other within a second (realtime sync).
4. **Weekly Progress** (*Weekly Progress* tab) — five questions about the past 7 days, under a minute. A new
   account is first due a week after sign-up, so use `rafi@` or `nadia@` (both due on a fresh seed). Pick
   *Not so good* for mood and the gentle safety question appears; **Yes** opens Emergency Support at once on
   that device, and the other device shows it as soon as it refreshes. The result shows the week's band,
   the trend, a 12-week chart and the not-a-diagnosis note.
5. **Medicines:** on the phone, *Home → Medicines → Add a medicine* with a reminder a minute from now. The
   notification arrives with **Taken / Skipped**; the answer shows on the web's Medicines page.
6. **Admin (web, `admin@mindpulse.dev`):** *Medicine library → New medicine → Submit for review*. Then sign
   in as `reviewer@mindpulse.dev` and **Approve** it. A patient of the right age, not on an interacting
   medicine, now sees it under *Reviewed suggestions* with the disclaimer.
7. **Admin insights:** *Analytics* (groups under 10 hidden), *Moderation* (flagged text hidden until you
   give a reason), *Model reports* (ML v2 vs rules v1), *Audit log* (every one of the steps above),
   *Question sets* (edit wording → new version).
8. **Music:** *Music* (web menu, or *Home → Music for your mood* on the phone) → pick *Anxious* → *Play all*.
   The mini-player keeps playing while you move around; open it for the sleep timer and *Breathe with it*.
   ♥ a song, *Playlists → Copy* a starter, reorder it. In the chat, say *"exam stress is too much, can you play some music?"*
   to get a music card. Then search *rain piano*, play a song, ♥ it, put it in a new playlist called *Sleep* on the
   phone, and open *My Library* on the web: the song and the playlist are there.
9. **Delete my data:** *Settings → Delete my data* (password + type DELETE) removes the account and every
   row about it; on the phone it also clears the Safe Box.

## Demo accounts

All use the password **`MindPulse!2026`** (dev seed only). On the live site the two staff accounts have private passwords.

| Email | Role | Six-week story |
| --- | --- | --- |
| `admin@mindpulse.dev` | admin | |
| `reviewer@mindpulse.dev` | pharmacist_reviewer | |
| `ayesha@demo.mindpulse.dev` | patient | improving (PHQ-9 14 → 8) |
| `rafi@demo.mindpulse.dev` | patient | stable (takes Vitamin D3) |
| `nadia@demo.mindpulse.dev` | patient | worsening (PHQ-9 6 → 12) |
| `member01…24@cohort.mindpulse.dev` | patient | synthetic cohort (random paths) so the admin analytics have groups of 10+ |

## Tests

```bash
cd apps/api
npm run test:unit   # scoring rules, encryption, crisis matching (no DB)
npm test            # + Supertest integration tests against mindpulse_test

cd apps/web
npm run test:unit   # player queue, SSE decoding, every string in English and Bangla (no server needed)
npx playwright install chromium   # once
npm run test:e2e    # browser tests; needs the API running on :4000 with the seed loaded
                    # (voice-journal.spec.ts records with Chromium's fake microphone and runs axe on every voice state)

cd apps/mobile && flutter test     # widget tests
cd packages/games && flutter test  # plays each game to the end, checks metrics, sound levels, assets, a11y and Bangla

# Cross-platform: Weekly Progress reminder settings and the music library saved with the mobile API client are
# returned by the web endpoints, and "Yes" to the safety question from the phone reaches the web as an emergency. Needs the API
# running with a fresh seed (Nadia must be due):
cd apps/mobile && flutter test test/cross_platform_test.dart --dart-define=CROSS_PLATFORM_API=http://localhost:4000/api/v1

# AI service (risk model v2): trains/exports with scikit-learn, tests the endpoint against parity fixtures
cd apps/ai && python -m venv .venv && .venv/Scripts/pip install -r requirements.txt   # (.venv/bin on macOS/Linux)
.venv/Scripts/python -m app.train     # retrain → apps/api/src/risk/risk-model.json + test fixtures
.venv/Scripts/python -m pytest -q tests
```

CI runs all of these, including the cross-platform test against a seeded Postgres and a running API. Of the
browser tests, CI runs the accessibility scan (`e2e/a11y.spec.ts`) and the music flow (`e2e/music.spec.ts`);
run the full `npm run test:e2e` locally before a release.

## Accessibility

- **Web:** every page (public, patient, admin, reviewer) is scanned with axe against **WCAG 2.2 AA**,
  including 24×24 px touch targets, in light **and** dark mode (`apps/web/e2e/a11y.spec.ts`, CI job
  `a11y-web`). Secondary text uses a grey that lightens in dark mode; charts have a screen-reader table.
- **Mobile:** each main screen is rendered with the app's real light and dark themes and checked against
  Flutter's guidelines — Android 48 dp / iOS 44 pt tap targets, a screen-reader label on everything tappable,
  and WCAG text contrast (`apps/mobile/test/a11y_test.dart`, in the mobile CI job). This audit found and fixed
  chip labels that rendered white on light surfaces, and rose text that was too dark in dark mode.
- **Voice journal:** every state (ready, recording, paused, review, saved with the support card, playing, the opened
  note, the empty list) is scanned with axe in light and dark (`apps/web/e2e/voice-journal.spec.ts`), and the
  phone's recording, review, list and player screens pass the same Flutter guidelines. Recording state is shown
  with text and an icon, not colour alone; the seek bar works with the keyboard and announces "0:12 of 0:45".
  This found a too-faint speed selector before a note plays, now fixed.
- Calm palette, 17 px body text, reduced-motion respected, English and Bangla throughout.

## Safety design

- **Emergency Support can't be skipped.** The onboarding response carries the support event and the
  client opens Emergency Support before home. As a second safety net, Today opens it automatically for
  any emergency event that was never shown (e.g. triggered on the other device), then keeps a banner
  until the user acknowledges it. Opening and acknowledging are both logged.
- **AI companion safety.** Every chat message, game free-text, written journal entry and voice-note title goes through the
  crisis pipeline on the server before any LLM reply: English/Bangla keyword match, then a
  Gemini classifier with structured JSON output. If either says *crisis*, the LLM reply is skipped,
  a fixed human-reviewable safety message is returned with helplines, the trusted-contact button
  and an emergency support event. If the classifier fails, the keyword result stands. Only first
  name, goals, today's soft band and the latest Weekly Progress (band, trend and themes in everyday
  words — never a diagnostic label) are sent as context — never email, phone or contacts
  (tested). Conversation history is encrypted at rest and shared across devices.
- **Weekly Progress** — replaces the old daily and weekly check-ins: five questions once a week (overall,
  sleep, interest, energy, mood) scored on the server into *Doing okay / Some signs to watch / Having a hard
  time*, with a trend against the previous week and gentle pattern notes. It is a self-check, not a
  diagnosis, and every result screen says so. The safety follow-up appears when mood is 2+, overall is
  *Poor* or the total is 10+; *Yes* always opens Emergency Support. Old check-ins are kept as history and
  still appear in Progress and the PDF as *Earlier answers*.
- **Daily risk index** — transparent rules (v1) plus an ML model (v2) that can only *raise* a day's band,
  never lower it; see [docs/risk-model.md](docs/risk-model.md). Patients see only a soft label.
- **Voice journal.** A voice note is the patient's own recording, kept byte for byte so they can listen again on the
  web or the phone. It is never transcribed, never sent to a speech or AI service, and never analysed. Only the owner
  can play it (others, admins included, get 404); playback uses 10-minute signed links. The lowest mood face brings a
  gentle support card, and crisis words are checked in the typed title. Details: [docs/voice-journal.md](docs/voice-journal.md).
- **Admin privacy.** Analytics are aggregates only and any figure resting on fewer than 10 people is
  hidden (`null`). No admin screen shows a single patient's journal, chat or answers; the moderation queue
  hides flagged text until an admin gives a reason, and every reveal is audit-logged. Patients appear only
  as a pseudonym (`P-XXXXXX`). The question-set editor changes wording only — keys, option values and
  safety items are fixed — and creates a new version, so past answers keep the wording they were given.
- **Server-side crisis rules.** Crisis words (English + Bangla, normalised), PHQ-9 item 9 > 0,
  weekly Q5 > 0 and a severe baseline are evaluated in the API inside the write, never only in a client.
  Each write response carries any `supportEvent` it triggered.
- **Scoring is pure and unit-tested** (`apps/api/src/scoring`): routine score, weekly bands and
  trend, PHQ-9/GAD-7 bands, monthly verdict, escalation triggers, risk bands.
- **Encryption at rest.** Journal text, voice-note titles, older transcripts, chat content and game free text are stored as
  AES-256-GCM ciphertext (`src/lib/crypto.ts`); voice recordings are stored encrypted too (`src/lib/storage.ts`).
- **Auth.** bcrypt (cost 12), 15-minute JWT access tokens (HS256 pinned), rotating opaque refresh tokens
  stored as SHA-256 hashes. Re-using a rotated token revokes the whole token family.
  Public registration can only create patients.
- **Security pass (Phase 6).** helmet headers, CORS limited to the web origin, rate limits on auth, chat and
  (broadly) every API route, 1 MB body limit (8 MB only for synced MoodCanvas pictures; on Vercel the platform
  refuses any request over about 4.5 MB, so a picture bigger than that stays on the device), no stack traces or SQL in errors. A test sweeps **every**
  endpoint in the OpenAPI spec: without a token each answers 401, and every `/admin` route refuses a patient
  (403); forged and `alg: none` tokens are rejected. `npm audit` (production): the remaining advisories are in
  zod 3 (needs the zod 4 rewrite; mitigated by the 1 MB body limit) and in Prisma's CLI-only build tools.
- **Download my data.** `GET /me/export` gives the person one JSON file with everything kept about them (text decrypted for them); *Settings → Download my data* on web and phone. What is left out, and why, is listed inside the file — see [docs/games.md](docs/games.md#download-my-data).
- **Delete my data.** `DELETE /me/account` (password required) removes the account and every row about
  the person in one transaction — moderation flags included, which have no foreign key. The audit log keeps
  only a one-way pseudonym. The phone also wipes its Safe Box (files and key) and its reminders.
- **Medicine.** Every library row starts as `draft`; only `approved` rows (set by a
  `pharmacist_reviewer`) can be suggested. No dose is ever computed: doses are stored exactly as the
  patient confirmed them from their prescription. Staff never see prescriptions or scans.
- **Helplines are placeholders** and marked `verified=false` until an admin checks the real numbers.
- The Bangla crisis-keyword list is a starter list that needs native-speaker and clinical review.
  PHQ-9/GAD-7 Bangla text is left empty on purpose: use a published, validated translation.

## Development history

| Phase | Scope | State |
| --- | --- | --- |
| 1 (wk 1–2) | Monorepo, Docker, Prisma schema + migration, seed, auth, OpenAPI skeleton | **done** |
| 2 (wk 3–4) | React patient + admin shells, Flutter app shell, onboarding end to end on both, Emergency Support | **done** (mobile analyzed and widget-tested; not yet run on a phone) |
| 3a (wk 5–6) | Gemini companion + crisis pipeline, rule-based risk index + nightly job, game-session logging, admin crisis/helpline/game-content editors | **done** (mobile analyzed and widget-tested; not yet run on a phone) |
| 3b (wk 5–6) | The 10 Flame games (packages/games) + web embed | **done** (web embed tested in Chrome; mobile not yet run on a phone) |
| 4 (wk 7–8) | Voice journal, Safe Box, check-ins with escalation (since replaced by Weekly Progress) | **done** (web + mobile; mobile tested with widget tests and in a browser preview, not yet on a phone) |
| 5 (wk 9–10) | Medicine workflow, reminders, monthly assessments, reports/PDF | **done** (two-person medicine approval, monthly PHQ-9/GAD-7, Progress + PDF on web and mobile; the pharmacist prescription queue was later replaced by prescription scanning) |
| 6 (wk 11–12) | ML risk v2, analytics, realtime, full test suite, security pass | **done** (scikit-learn risk model v2 with rules-v1 fallback, admin analytics/moderation/model reports/audit log/question-set editor, Socket.IO sync between phone and web, cross-platform + security tests) |
| 7 (wrap-up) | Definition of done: medicine on mobile, reminder jobs, push | **done** (mobile Medicine screen with Taken/Skipped, phone-side dose reminders with action buttons, 15-minute reminder jobs, FCM HTTP v1 sender — needs your Firebase keys to deliver) |
| 8 | Spec compliance: delete my data, Docker web portal, demo walkthrough, zod 4 | **done** |
| 9 | Accessibility audit (web + mobile) | **done** (axe WCAG 2.2 AA on every web page in light and dark; Flutter tap-target, label and contrast guidelines on every main screen; both in CI) |
| 10 | Release & distribution | **done** (Android APK built by CI and published on GitHub Releases; version 1.0.0 + commit shown in the apps and at `/health`; web first download cut by a third) |
| 11 | Music for your mood | **done** (mood mixes, favourites, playlists, YouTube links, mini-player on web and mobile, chat music card; free and legal sources only — see [docs/music.md](docs/music.md)) |
| 12 | Games revamp | **done** (five games: Echoes of Joy, MindWord, Candy Bloom, Fresh Slash, MoodCanvas; one sound setting, original art and sounds, phone and web in step, offline on the phone — see [docs/games.md](docs/games.md)) |
| 13 | Prescription scanning | **done** (photo or PDF read by Gemini, a deterministic parser proposes each schedule, the patient checks and confirms every medicine before any reminder; reminders follow their own daily times; photos private and cleaned up — see [docs/prescription-scanning.md](docs/prescription-scanning.md) and the [accuracy report](docs/prescription-scan-accuracy.md)) |
