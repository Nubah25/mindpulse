# Daily risk index — rules v1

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
drift. The ML model (v2, Phase 6) is validated against those weekly scores.
