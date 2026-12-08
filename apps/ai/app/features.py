"""Feature vector for the ML risk model (v2).

This MUST stay in step with `apps/api/src/risk/ml.ts`: the API scores with the exported
coefficients in-process, and `fixtures.json` (written by `train.py`) is checked by a vitest
test so the two implementations can't drift apart silently.

A day is described by the same six "strain" components as rules-v1 (higher = more strain):
routine, mood, journal, voice, games, sleep. For each component the model sees
  z_<c>   - today against the person's own previous 14 days (same z as rules-v1)
  lvl_<c> - today against a fixed reference (absolute level; this is what catches slow drift)
  has_<c> - whether there was data today
plus a 7-day average level for routine and mood, and a missed-check-in flag.
"""
from __future__ import annotations

from typing import Mapping, Optional, Sequence

COMPONENTS = ("routine", "mood", "journal", "voice", "games", "sleep")

# Same numbers as REFERENCE in apps/api/src/risk/rules.ts
REFERENCE = {
    "routine": (35.0, 20.0),
    "mood": (1.5, 1.0),
    "journal": (0.0, 0.6),
    "voice": (0.0, 0.5),
    "games": (0.3, 0.25),
    "sleep": (1.0, 1.5),
}
MIN_BASELINE_DAYS = 4
SD_FLOOR_FRACTION = 0.5
Z_CAP = 3.0
DRIFT_DAYS = 7
DRIFT_COMPONENTS = ("routine", "mood")

FEATURE_NAMES = (
    [f"z_{c}" for c in COMPONENTS]
    + [f"lvl_{c}" for c in COMPONENTS]
    + [f"has_{c}" for c in COMPONENTS]
    + [f"lvl7_{c}" for c in DRIFT_COMPONENTS]
    + ["missed_checkin"]
)

Day = Mapping[str, float]


def _clamp(x: float, lo: float, hi: float) -> float:
    return min(hi, max(lo, x))


def _sd(xs: Sequence[float]) -> float:
    m = sum(xs) / len(xs)
    return (sum((x - m) ** 2 for x in xs) / max(1, len(xs) - 1)) ** 0.5


def component_z(c: str, today: float, history: Sequence[float]) -> float:
    neutral, scale = REFERENCE[c]
    if len(history) < MIN_BASELINE_DAYS:
        return _clamp((today - neutral) / scale, -Z_CAP, Z_CAP)
    s = max(_sd(history), scale * SD_FLOOR_FRACTION)
    m = sum(history) / len(history)
    return _clamp((today - m) / s, -Z_CAP, Z_CAP)


def level(c: str, value: float) -> float:
    neutral, scale = REFERENCE[c]
    return _clamp((value - neutral) / scale, -Z_CAP, Z_CAP)


def featurize(today: Day, history: Sequence[Day], missed_checkin: bool) -> Optional[list[float]]:
    """history: up to 14 previous days, oldest first. Returns None when today has no data at all."""
    present = [c for c in COMPONENTS if today.get(c) is not None]
    if not present and not missed_checkin:
        return None
    z, lvl, has = [], [], []
    for c in COMPONENTS:
        v = today.get(c)
        if v is None:
            z.append(0.0), lvl.append(0.0), has.append(0.0)
            continue
        hist = [h[c] for h in history if h.get(c) is not None]
        z.append(component_z(c, v, hist))
        lvl.append(level(c, v))
        has.append(1.0)
    window = list(history[-(DRIFT_DAYS - 1):]) + [today]
    drift = []
    for c in DRIFT_COMPONENTS:
        vals = [level(c, d[c]) for d in window if d.get(c) is not None]
        drift.append(sum(vals) / len(vals) if vals else 0.0)
    missed = 1.0 if missed_checkin and today.get("routine") is None else 0.0
    return [round(x, 6) for x in z + lvl + has + drift] + [missed]
