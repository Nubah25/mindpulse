"""Synthetic cohort for training the v2 risk model (spec §7.7: "trained on the synthetic demo data").

It uses the same generative story as the demo seed (apps/api/prisma/seed.ts): each person has a
wellbeing level w in 0..1 that drifts linearly over the period with daily noise, and every signal
(check-in answers, journal sentiment, games, late-night use) and the weekly check-in score are
drawn from w. No real person's data is used.
"""
from __future__ import annotations

import random
from dataclasses import dataclass

from .features import featurize

BASELINE_DAYS = 14
LABEL_THRESHOLD = 5  # weekly total >= 5 is the "moderate" band or worse (scoring/index.ts weeklyBand)


@dataclass
class Sample:
    person: int
    features: list[float]
    label: int  # 1 = the next weekly check-in (within 7 days) came back moderate or worse


def _clamp(x, lo, hi):
    return min(hi, max(lo, x))


def _ysn(r: random.Random, w: float) -> float:
    return 1.0 if r.random() < w else (0.5 if r.random() < 0.6 else 0.0)


def routine_score(sleep_h: float, usual: float, mood: int, meals: float, activity: float, contact: bool) -> float:
    """Mirror of routineScore() in apps/api/src/scoring/index.ts."""
    gap = abs(_clamp(sleep_h, 0, 12) - usual)
    sleep = 25 * _clamp(1 - gap / 4, 0, 1)
    return round(sleep + 30 * (mood - 1) / 4 + 15 * meals + 15 * activity + (15 if contact else 0), 1)


def simulate_person(r: random.Random, days: int):
    """Returns (daily feature dicts, missed flags, {day_index: weekly_total})."""
    well_start, well_end = r.uniform(0.15, 0.9), r.uniform(0.15, 0.9)
    usual = r.choice([6.5, 7, 7.5, 8, 8.5])
    plays_games = r.uniform(0.3, 0.8)
    writes = r.uniform(0.1, 0.5)
    speaks = r.uniform(0.0, 0.25)
    feats, missed, weekly = [], [], {}
    for d in range(days):
        t = d / (days - 1)
        w = _clamp(well_start + (well_end - well_start) * t + r.gauss(0, 0.12), 0, 1)
        day: dict[str, float] = {}
        late = 0
        did_checkin = r.random() >= 0.1 + 0.1 * (1 - w)  # struggling people skip a little more
        if did_checkin:
            sleep_h = round(_clamp(usual + r.gauss(0, 3 * (1 - w)), 2, 12) * 2) / 2
            mood = int(_clamp(round(1 + w * 4 + r.gauss(0, 0.7)), 1, 5))
            rs = routine_score(sleep_h, usual, mood, _ysn(r, w), _ysn(r, w), r.random() < 0.3 + w * 0.6)
            day["routine"] = 100 - rs
            day["mood"] = 5 - mood
            sleep_gap = abs(sleep_h - usual)
        else:
            sleep_gap = None
        if r.random() < writes:
            sentiment = _clamp(w * 2 - 1 + r.gauss(0, 0.2), -1, 1)
            absolutist = (1 + r.randrange(2)) if w < 0.45 else 0
            first_person = 0.08 + (1 - w) * 0.1
            day["journal"] = -sentiment + 0.25 * absolutist + 2 * (first_person - 0.08)
            if r.random() < 0.08 * (1 - w):
                late += 1
        if r.random() < speaks:
            day["voice"] = r.gauss(0.5 * (0.55 - w), 0.2)
        if r.random() < plays_games:
            completed = r.random() < 0.75 + w * 0.2
            metric = _clamp(1 - w + r.gauss(0, 0.15), 0, 1)
            day["games"] = ((0 if completed else 1) + metric) / 2
            if r.random() < 0.08 * (1 - w):
                late += 1
        if sleep_gap is not None or late:
            day["sleep"] = (sleep_gap or 0) + min(late, 3) * 0.75
        feats.append(day)
        missed.append(not did_checkin)
        if d % 7 == 6:
            weekly[d] = int(round(_clamp((1 - w) * 13 + r.gauss(0, 1.5), 0, 15)))
    return feats, missed, weekly


def build_dataset(n_people: int = 400, days: int = 70, seed: int = 299) -> list[Sample]:
    r = random.Random(seed)
    out: list[Sample] = []
    for p in range(n_people):
        feats, missed, weekly = simulate_person(r, days)
        for d in range(1, days):
            nxt = next((weekly[k] for k in sorted(weekly) if d < k <= d + 7), None)
            if nxt is None:
                continue
            x = featurize(feats[d], feats[max(0, d - BASELINE_DAYS):d], missed[d] and d > 0)
            if x is None:
                continue
            out.append(Sample(p, x, int(nxt >= LABEL_THRESHOLD)))
    return out
