# Daily risk index — rules v1 + ML v2

Code: [`apps/api/src/risk/rules.ts`](../apps/api/src/risk/rules.ts) (pure, unit-tested) and
[`apps/api/src/risk/engine.ts`](../apps/api/src/risk/engine.ts) (loads data, stores results).

Patients never see the number. They see a soft label — *a good stretch* (low), *steady*
(moderate), *a tougher day* (high) — and a suggested next step. The score is stored so the
trend line can be drawn and so the model can be audited.

## How a day is scored

1. **Daily features**, bucketed by the person's own time zone. Each is a "strain" value
   where higher means more strain:

   | Component | Weight | Daily value |
   | --- | --- | --- |
   | Routine | 25% | 100 − routine score from the daily check-in |
   | Mood | 20% | 5 − mood (1–5 faces) |
   | Journal text | 20% | −sentiment + 0.25 × absolutist words + 2 × (first-person ratio − 0.08) |
   | Voice | 10% | pause ratio, flat pitch and slow speech, centred on typical values |
   | Games | 15% | per session: not completed, negative bias, self-blame share, small Perspective Lens relief, erratic tapping, slow first gratitude pick, few quests done |
   | Sleep & late night | 10% | hours away from usual sleep + 0.75 per late-night (1–4 AM) session, journal or chat (max 3) |

2. **Personal z-score.** Today's value is compared with the person's own previous 14 days
   (mean and SD). The SD has a floor of half the reference scale, so a very regular
   fortnight doesn't make small changes look extreme. Each z is capped at ±3. With fewer than
   4 days of history for a component, a fixed reference (neutral value and scale) is used instead.

3. **Combine.** Weighted average of the components that have data (weights re-normalised).
   A missed check-in stands in for routine as a mild signal (z = +0.3) — never a penalty.

4. **Map to 0–100:** `score = 30 + 20 × z`, clamped. A typical day for this person ≈ 30
   (low), one SD worse ≈ 50 (moderate), two SD worse ≈ 70 (high). Bands: low < 40,
   moderate 40–69, high ≥ 70.

Every component's value, z and basis (`personal` / `reference`) is stored in
`daily_risk_index.components`, so any score can be explained.

## When it runs

- Nightly at 02:30 in each user's time zone, for the day that just ended (`src/jobs`).
- On demand: `GET /risk/today`, and after each game session.
- A **high** band creates one `extra_support` event per day (calming plan, Safe Box, helplines).

## Known limitation: slow drift

Because each day is compared with the previous 14 days, a slow, steady decline is partly
absorbed into the baseline. In the demo data, Nadia's gradual worsening over six weeks shows
mostly as *steady* with occasional tougher days rather than a sustained high band.

This is by design (the spec asks for a personal rolling baseline), and the Care Loop covers it
elsewhere: the **weekly check-in** (compared with last week, plus fixed bands) and the
**monthly PHQ-9/GAD-7** (compared with the person's onboarding baseline) are what catch slow
drift. The ML model (v2, below) was added to catch it in the daily index too.

## ML model v2

Code: [`apps/ai/app`](../apps/ai/app) (features, synthetic cohort, training, FastAPI `POST /ai/risk`) and
[`apps/api/src/risk/ml.ts`](../apps/api/src/risk/ml.ts) (the same model, run inside the API).

**What it predicts.** The chance that the person's *next weekly check-in* (within 7 days) comes back
*moderate or worse* (total ≥ 5). That is the "validated against the weekly scores" target from the spec.

**Features (21).** For each of the six rules-v1 components: the personal z-score (same as v1), the
absolute level against the fixed reference (what v1 can't see — this catches slow drift), and whether there
was data today; plus 7-day average levels for routine and mood, and a missed-check-in flag.

**Training.** A synthetic cohort of 400 people × 70 days built with the same generative story as the demo
seed (wellbeing drifting up or down with daily noise). No real person's data. Split **by person** (75/25),
so the test set is people the model never saw. Logistic regression and gradient boosting are compared;
logistic regression is exported because it scores the same and is transparent and tiny.

| Held-out people | AUC | Brier | "High" precision | "High" recall |
| --- | --- | --- | --- | --- |
| Logistic regression (exported) | 0.82 | 0.16 | 92% | 57% |
| Gradient boosting | 0.81 | 0.16 | 91% | 58% |
| Rules v1 (same days) | 0.55 | | | |

On the demo database (27 people, ~1,100 labelled days) the weekly re-evaluation gives ML AUC ≈ 0.95 vs rules
v1 ≈ 0.57. These are demo numbers, not clinical validation.

**Score and bands.** The probability maps onto the shared 0–100 scale piecewise: p < 0.5 → low (a harder week
is less likely than not), 0.5–0.8 → moderate, ≥ 0.8 → high.

**How it is used (safety first).**
- The day's band is `max(rules-v1, ML v2)`: the model can raise a band, never lower what the transparent rules
  gave. Both scores are stored in `components` (`rulesV1`, `ml`) and `model_version` says which model ran.
- A rules-driven *high* day opens the extra-support prompt (once per day, as before). A high that only the
  ML model sees (steady, slow drift) prompts at most **once per 7 days**, so nobody is nudged every day.
- Falls back to rules-v1 when the model file is missing or malformed, scored below AUC 0.7 at training, or
  `RISK_MODEL=rules-v1` is set.
- TypeScript and Python must agree: the trainer writes parity fixtures that the API's unit tests check.

**Reports.** `model_reports` holds the training report (one row per model version) and an evaluation row each
time the model is re-checked against real weekly check-ins — weekly on a long-running server (Mon 04:00), or
from *Admin → Model reports → Re-evaluate*. Retrain with `python -m app.train` in `apps/ai` and commit the new
`model-v2.json`.
