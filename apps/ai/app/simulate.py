"""Synthetic cohort for training the risk model (spec §7.7: "trained on the synthetic demo data").

v3 (December 2026): the daily check-in was removed, so the cohort no longer has check-in answers.
v3.1 (games revamp): games are described by Echoes of Joy completion plus how far a person's voluntary play
drops below their own 14-day habit — people play a little less on harder days.
Each person has a wellbeing level w in 0..1 that drifts linearly over the period with daily noise,
and every remaining signal — journal tone, voice notes, games, chat (the share of messages the
safety classifier marks concern/crisis) and late-night activity — is drawn from w, as is the weekly
Weekly Progress total (0–15). No real person's data is used.
"""
from __future__ import annotations

import random
from dataclasses import dataclass

from .features import featurize, games_day_value

BASELINE_DAYS = 14
LABEL_THRESHOLD = 5  # Weekly Progress total >= 5 is "Some signs to watch" (moderate) or harder


@dataclass
class Sample:
    person: int
    features: list[float]
    label: int  # 1 = the next Weekly Progress (within 7 days) came back moderate or higher


def _clamp(x, lo, hi):
    return min(hi, max(lo, x))


def simulate_person(r: random.Random, days: int):
    """Returns (daily feature dicts, {day_index: weekly_progress_total})."""
    well_start, well_end = r.uniform(0.15, 0.9), r.uniform(0.15, 0.9)
    plays_games = r.uniform(0.3, 0.8)  # how often they reach for a game on an ordinary day
    echoes_share = r.uniform(0.3, 1.0)  # share of their sessions that are Echoes of Joy (the rest: the new games)
    writes = r.uniform(0.1, 0.5)
    speaks = r.uniform(0.0, 0.25)
    chats = r.uniform(0.1, 0.6)
    feats, weekly, plays = [], {}, []
    for d in range(days):
        t = d / (days - 1)
        w = _clamp(well_start + (well_end - well_start) * t + r.gauss(0, 0.12), 0, 1)
        day: dict[str, float] = {}
        late = 0
        active = False
        if r.random() < writes:
            active = True
            sentiment = _clamp(w * 2 - 1 + r.gauss(0, 0.2), -1, 1)
            absolutist = (1 + r.randrange(2)) if w < 0.45 else 0
            first_person = 0.08 + (1 - w) * 0.1
            day["journal"] = -sentiment + 0.25 * absolutist + 2 * (first_person - 0.08)
            if r.random() < 0.08 * (1 - w):
                late += 1
        if r.random() < speaks:
            active = True
            day["voice"] = r.gauss(0.5 * (0.55 - w), 0.2)
        # Harder days → a little less play (the withdrawal the play-frequency signal looks for).
        n_plays = 0
        echoes: list[bool] = []
        if r.random() < plays_games * (0.45 + 0.55 * w):
            n_plays = 1 + (1 if r.random() < 0.35 * w else 0)
            active = True
            for _ in range(n_plays):
                if r.random() < echoes_share:
                    echoes.append(r.random() < 0.75 + w * 0.2)
            if r.random() < 0.08 * (1 - w):
                late += 1
        if r.random() < chats:
            active = True
            n = 1 + r.randrange(6)
            concern = sum(1 for _ in range(n) if r.random() < 0.5 * (1 - w) ** 2)
            day["chat"] = concern / n
            if r.random() < 0.12 * (1 - w):
                late += 1
        if active:
            day["late_night"] = float(min(late, 3))
            previous = plays[-BASELINE_DAYS:]
            g = games_day_value(echoes, n_plays, [0] * (BASELINE_DAYS - len(previous)) + previous)
            if g is not None:
                day["games"] = g
        plays.append(n_plays)
        feats.append(day)
        if d % 7 == 6:
            weekly[d] = int(round(_clamp((1 - w) * 13 + r.gauss(0, 1.5), 0, 15)))
    return feats, weekly


def build_dataset(n_people: int = 400, days: int = 70, seed: int = 299) -> list[Sample]:
    r = random.Random(seed)
    out: list[Sample] = []
    for p in range(n_people):
        feats, weekly = simulate_person(r, days)
        for d in range(1, days):
            nxt = next((weekly[k] for k in sorted(weekly) if d < k <= d + 7), None)
            if nxt is None:
                continue
            x = featurize(feats[d], feats[max(0, d - BASELINE_DAYS):d])
            if x is None:
                continue
            out.append(Sample(p, x, int(nxt >= LABEL_THRESHOLD)))
    return out
