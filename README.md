# MindPulse

A mental-wellbeing platform (CSE 299, Group 4 "Code & Co") built around a five-step **Care Loop**:
Detect → Support → Check in → Suggest → Monitor.

> **Clinical disclaimer:** MindPulse supports wellbeing. It does not diagnose and does not replace a doctor.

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

Both clients go through the same REST API (`/api/v1`). Firebase is used only for push.

| Path | What |
| --- | --- |
| `apps/api` | Express + TypeScript + Prisma API |
| `apps/ai` | Python FastAPI service (NLP/voice features, ML risk model) |
| `apps/web` | React + Vite portal (patient `/app`, admin `/admin`) |
| `apps/mobile` | Flutter patient app |
| `packages/games` | The 10 Flame games (mobile + Flutter-web embed) |
| `packages/api-contract` | OpenAPI spec (source for generated TS and Dart clients) |
| `infra` | Docker Compose, `.env.example` |

## Status

| Phase | Scope | State |
| --- | --- | --- |
| 1 (wk 1–2) | Monorepo, Docker, Prisma schema + migration, seed, auth, OpenAPI skeleton | **done** |
| 2 (wk 3–4) | Flutter + React shells, onboarding end to end | next |
| 3 (wk 5–6) | Gemini chat + crisis pipeline, rule-based risk index, games package | planned |
| 4 (wk 7–8) | Voice journal, Safe Box, check-ins with escalation | planned |
| 5 (wk 9–10) | Medicine workflow, reminders, monthly assessments, reports/PDF | planned |
| 6 (wk 11–12) | ML risk v2, analytics, realtime, full test suite, security pass | planned |

## Setup

### With Docker

```bash
cp infra/.env.example infra/.env     # fill JWT_SECRET, JWT_REFRESH_SECRET, ENCRYPTION_KEY
docker compose -f infra/docker-compose.yml up --build
docker compose -f infra/docker-compose.yml exec api npx tsx prisma/seed.ts
```

### Without Docker (Windows/macOS/Linux)

`embedded-postgres` runs a real PostgreSQL server from npm:

```bash
npm install
cp infra/.env.example apps/api/.env  # fill in secrets
npm run db:dev                       # terminal 1: Postgres on :5432 (dbs mindpulse + mindpulse_test)
cd apps/api
npx prisma migrate deploy
npm run seed
npm run dev                          # API on http://localhost:4000, docs at /api/docs
```

Generate an encryption key with:
`node -e "console.log(require('crypto').randomBytes(32).toString('base64'))"`

## Demo accounts

All use the password **`MindPulse!2026`** (dev seed only).

| Email | Role | Six-week story |
| --- | --- | --- |
| `admin@mindpulse.dev` | admin | |
| `reviewer@mindpulse.dev` | pharmacist_reviewer | |
| `ayesha@demo.mindpulse.dev` | patient | improving (PHQ-9 14 → 8) |
| `rafi@demo.mindpulse.dev` | patient | stable (allergic to fish) |
| `nadia@demo.mindpulse.dev` | patient | worsening (PHQ-9 6 → 12) |

## Tests

```bash
cd apps/api
npm run test:unit   # scoring rules, encryption, crisis matching (no DB)
npm test            # + Supertest integration tests against mindpulse_test
```

## Safety design

- **Server-side crisis rules.** Crisis words (English + Bangla, normalised), PHQ-9 item 9 > 0,
  weekly Q5 > 0 and a severe baseline are evaluated in the API inside the write, never only in a client.
  Each write response carries any `supportEvent` it triggered.
- **Scoring is pure and unit-tested** (`apps/api/src/scoring`): routine score, weekly bands and
  trend, PHQ-9/GAD-7 bands, monthly verdict, escalation triggers, risk bands.
- **Encryption at rest.** Journal text, transcripts, chat content and game free text are stored as
  AES-256-GCM ciphertext (`src/lib/crypto.ts`).
- **Auth.** bcrypt (cost 12), 15-minute JWT access tokens, rotating opaque refresh tokens stored as
  SHA-256 hashes. Re-using a rotated token revokes the whole token family.
  Public registration can only create patients.
- **Medicine.** Every library row starts as `draft`; only `approved` rows (set by a
  `pharmacist_reviewer`) can be suggested. No dose is ever stored or computed.
- **Helplines are placeholders** and marked `verified=false` until an admin checks the real numbers.
- The Bangla crisis-keyword list is a starter list that needs native-speaker and clinical review.
  PHQ-9/GAD-7 Bangla text is left empty on purpose: use a published, validated translation.
