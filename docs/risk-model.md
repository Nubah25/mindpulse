# Daily risk index — rules v2 + ML v3

Code: [`apps/api/src/risk/rules.ts`](../apps/api/src/risk/rules.ts) (pure, unit-tested) and
[`apps/api/src/risk/engine.ts`](../apps/api/src/risk/engine.ts) (loads data, stores results).

Patients never see the number. They see a soft label — *a good stretch* (low), *steady*
(moderate), *a tougher day* (high) — and a suggested next step. The score is stored so the
trend line can be drawn and so the model can be audited.

> **December 2026: no daily check-in data.** The daily check-in was replaced by Weekly Progress
> (5 questions once a week). Its inputs — the routine score, the mood face, the hours slept and
> the "missed check-in" signal — were removed. Rules v1 → **rules v2** (re-weighted) and ML v2 →
> **ML v3** (retrained without them). Old `daily_risk_index` rows keep their original components.

## How a day is scored

1. **Daily features**, bucketed by the person's own time zone. Each is a "strain" value
   where higher means more strain:

   | Component | Weight | Daily value |
   | --- | --- | --- |
   | Journal | 30% | written entries only: −sentiment + 0.25 × absolutist words + 2 × (first-person ratio − 0.08) |
   | Games | 25% | Echoes of Joy sessions not finished, plus how far voluntary play dropped below the person's own 14-day habit (only once they played on 4+ of those days; retired games never count; only on days with some app activity) |
   | Voice | 15% | older entries only (pause ratio, flat pitch and slow speech, centred on typical values). Voice notes are now kept as recordings and never analysed, so for them this is empty (`null`), never 0 |
   | Chat | 15% | share of that day's messages the safety classifier marked *concern* or *crisis* (the verdict only — never the text) |
   | Late night | 15% | journal entries (a voice note by the time it was recorded), games and chat messages between 1 and 4 AM (max 3); 0 on any day with activity |

   A voice note counts on the day it was **recorded**, even if the phone uploads it later. A day with only voice
   notes has no journal or voice value; it still counts as a day with activity. See [voice-journal.md](voice-journal.md).

2. **Personal z-score.** Today's value is compared with the person's own previous 14 days
   (mean and SD). The SD has a floor of half the reference scale, so a very regular
   fortnight doesn't make small changes look extreme. Each z is capped at ±3. With fewer than
   4 days of history for a component, a fixed reference (neutral value and scale) is used instead.

3. **Combine.** Weighted average of the components that have data (weights re-normalised).
   A day with no activity at all has no index — never a penalty.

4. **Map to 0–100:** `score = 30 + 20 × z`, clamped. A typical day for this person ≈ 30
   (low), one SD worse ≈ 50 (moderate), two SD worse ≈ 70 (high). Bands: low < 40,
   moderate 40–69, high ≥ 70.

Every component's value, z and basis (`personal` / `reference`) is stored in
`daily_risk_index.components`, so any score can be explained.

## When it runs

- Nightly at 02:30 in each user's time zone, for the day that just ended (`src/jobs`, long-running server only).
- On demand: `GET /risk/today`, and after each journal entry, game session and chat message (in the
  background, after the reply has been sent).
- A **high** band creates one `extra_support` event per day (calming plan, Safe Box, helplines).

## Known limitation: slow drift

Because each day is compared with the previous 14 days, a slow, steady decline is partly
absorbed into the baseline. The rules alone mostly show it as *steady*.

The Care Loop covers it elsewhere: **Weekly Progress** (compared with last week, fixed bands and
multi-week pattern flags) and the **monthly PHQ-9/GAD-7**. The ML model (below) catches it in the
daily index too, because it also sees absolute levels and 7-day averages.

## ML model v3

Code: [`apps/ai/app`](../apps/ai/app) (features, synthetic cohort, training, FastAPI `POST /ai/risk`) and
[`apps/api/src/risk/ml.ts`](../apps/api/src/risk/ml.ts) (the same model, run inside the API).

**What it predicts.** The chance that the person's *next Weekly Progress* (within 7 days) comes back
*moderate or higher* (total ≥ 5, "Some signs to watch" or harder).

**Features (17).** For each of the five rules-v2 components: the personal z-score (same as the rules), the
absolute level against the fixed reference (what the rules can't see — this catches slow drift), and whether
there was data today; plus 7-day average levels for journal and games. No check-in inputs.

**Training.** A synthetic cohort of 400 people × 70 days built with the same generative story as the demo
seed (wellbeing drifting up or down with daily noise), now without check-ins and with chat. No real person's
data. Split **by person** (75/25), so the test set is people the model never saw. Logistic regression and
gradient boosting are compared; logistic regression is exported because it scores the same and is
transparent and tiny.

| Held-out people | AUC | Brier | "High" precision | "High" recall |
| --- | --- | --- | --- | --- |
| **v3.1** logistic regression (exported, games revamp) | 0.79 | 0.16 | 92% | 52% |
| v3.1 gradient boosting | 0.79 | 0.16 | 91% | 56% |
| v3.1 rules (rules v2, same days) | 0.53 | | | |
| *v3 logistic regression (old per-game metrics), for comparison* | *0.82* | *0.15* | *91%* | *54%* |
| *v2 logistic regression (with daily check-ins), for comparison* | *0.82* | *0.16* | *92%* | *57%* |

The strongest signals are the 7-day journal tone and chat marked concern; games now contribute less (only
Echoes of Joy and the play-frequency drop feed the model — the new games' other metrics are logged for the
AI team to study and validate first), which is why v3.1 scores a little below v3.

**Games revamp (v3.1, December 2026).** Nine games were retired and four new ones added. Their per-game
formulas are gone; the games input is Echoes of Joy (as before) plus the play-frequency drop. Retraining
used the same pipeline: `python -m app.train` in `apps/ai`; `games_day_value` in `features.py` and
`gamesDayValue` in `apps/api/src/risk/rules.ts` share test vectors (`apps/api/test/fixtures/games-day-vectors.json`).

**Caveat.** In the synthetic cohort every signal is drawn from the same underlying wellbeing level, so it
shows the model *works* without check-ins — not how well it will predict for real people. That is measured
by the evaluation below, once real Weekly Progress answers exist. These are demo numbers, not clinical
validation.

**Score and bands.** The probability maps onto the shared 0–100 scale piecewise: p < 0.5 → low (a harder week
is less likely than not), 0.5–0.8 → moderate, ≥ 0.8 → high.

**How it is used (safety first).**
- The day's band is `max(rules, ML)`: the model can raise a band, never lower what the transparent rules
  gave. Both scores are stored in `components` (`rules`, `ml`) and `model_version` says which model ran.
- A rules-driven *high* day opens the extra-support prompt (once per day). A high that only the ML model
  sees (steady, slow drift) prompts at most **once per 7 days**, so nobody is nudged every day.
- Falls back to rules v2 when the model file is missing or malformed, scored below AUC 0.7 at training, or
  `RISK_MODEL=rules` is set.
- TypeScript and Python must agree: the trainer writes parity fixtures that the API's unit tests check.

**Reports.** `model_reports` holds the training report (one row per model version, including **what changed
and why**) and an evaluation row each time the model is re-checked against real Weekly Progress answers —
weekly on a long-running server (Mon 04:00), or from *Admin → Model reports → Re-evaluate*. Older v2 rows
(checked against the old weekly check-in) stay as history. Retrain with `python -m app.train` in `apps/ai`
and commit the new `risk-model.json` and `apps/api/test/fixtures/ml-fixtures.json`.
