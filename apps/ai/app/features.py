"""Feature vector for the ML risk model (v3 — no daily check-in data).

This MUST stay in step with `apps/api/src/risk/ml.ts`: the API scores with the exported
coefficients in-process, and `ml-fixtures.json` (written by `train.py`) is checked by a vitest
test so the two implementations can't drift apart silently.

The daily check-in was removed (Weekly Progress replaced it), so a day is described by the
five "strain" components that remain (higher = more strain), the same as rules-v2:
  journal    - journal tone (sentiment, absolutist words, first-person focus)
  voice      - voice-note features (flat pitch, slow speech, long pauses)
  games      - Echoes of Joy (not finishing) plus how far voluntary play dropped below the person's own
               14-day habit (games revamp, December 2026; see games_day_value)
  chat       - share of that day's chat messages the safety classifier marked concern/crisis
  late_night - activity between 01:00 and 04:00 (journal, games, chat), 0–3
For each component the model sees
  z_<c>   - today against the person's own previous 14 days (same z as rules-v2)
  lvl_<c> - today against a fixed reference (absolute level; this is what catches slow drift)
  has_<c> - whether there was data today
plus a 7-day average level for journal and games.
"""
from __future__ import annotations

from typing import Mapping, Optional, Sequence

COMPONENTS = ("journal", "voice", "games", "chat", "late_night")

# Same numbers as REFERENCE in apps/api/src/risk/rules.ts
REFERENCE = {
    "journal": (0.0, 0.6),
    "voice": (0.0, 0.5),
    "games": (0.3, 0.25),
    "chat": (0.05, 0.25),
    "late_night": (0.2, 0.8),
}
MIN_BASELINE_DAYS = 4
SD_FLOOR_FRACTION = 0.5
Z_CAP = 3.0
DRIFT_DAYS = 7
DRIFT_COMPONENTS = ("journal", "games")

FEATURE_NAMES = (
    [f"z_{c}" for c in COMPONENTS]
    + [f"lvl_{c}" for c in COMPONENTS]
    + [f"has_{c}" for c in COMPONENTS]
    + [f"lvl7_{c}" for c in DRIFT_COMPONENTS]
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


def games_day_value(echoes_completed: Sequence[bool], plays_today: int, previous_days: Sequence[int]) -> Optional[float]:
    """A day's games value. MUST match gamesDayValue in apps/api/src/risk/rules.ts (shared test vectors:
    apps/api/test/fixtures/games-day-vectors.json).

    Echoes of Joy as before (an unfinished session = 1), plus the drop below the person's own play habit:
    (usual - today) / usual over the previous 14 days, clamped to 0..1, only once they played on at least
    MIN_BASELINE_DAYS of those days. None when there is nothing to go on.
    """
    parts = [0.0 if c else 1.0 for c in echoes_completed]
    if sum(1 for n in previous_days if n > 0) >= MIN_BASELINE_DAYS:
        usual = sum(previous_days) / len(previous_days)
        if usual > 0:
            parts.append(_clamp((usual - plays_today) / usual, 0.0, 1.0))
    if not parts:
        return None
    return round(sum(parts) / len(parts) * 1000) / 1000


def featurize(today: Day, history: Sequence[Day]) -> Optional[list[float]]:
    """history: up to 14 previous days, oldest first. Returns None when today has no data at all."""
    if not any(today.get(c) is not None for c in COMPONENTS):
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
    return [round(x, 6) for x in z + lvl + has + drift]
