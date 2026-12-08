"""MindPulse AI service: the ML risk model v2 (spec §7.7).

POST /ai/risk   score one day (same inputs as rules-v1) with the exported model
POST /ai/train  retrain on a fresh synthetic cohort and return the metrics (does not overwrite the
                exported model; run `python -m app.train` for that, then commit model-v2.json)

The API runs the same exported coefficients in-process (apps/api/src/risk/ml.ts), so the risk
index keeps working on hosts without this service; this endpoint is for tools and evaluation.
"""
from __future__ import annotations

import json
import math
import os
from pathlib import Path
from typing import Optional

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

from .features import COMPONENTS, featurize

MODEL_PATH = Path(os.environ.get("MODEL_PATH") or Path(__file__).resolve().parents[3] / "apps/api/src/risk/model-v2.json")

app = FastAPI(title="MindPulse AI", version="0.2.0")


def load_model() -> Optional[dict]:
    try:
        return json.loads(MODEL_PATH.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None


class Day(BaseModel):
    routine: Optional[float] = None
    mood: Optional[float] = None
    journal: Optional[float] = None
    voice: Optional[float] = None
    games: Optional[float] = None
    sleep: Optional[float] = None


class RiskIn(BaseModel):
    today: Day
    history: list[Day] = Field(default_factory=list, max_length=14)
    missedCheckin: bool = False


def probability_to_score(p: float) -> int:
    """Same mapping as probabilityToScore() in apps/api/src/risk/ml.ts."""
    if p < 0.5:
        s = p / 0.5 * 40
    elif p < 0.8:
        s = 40 + (p - 0.5) / 0.3 * 30
    else:
        s = 70 + (p - 0.8) / 0.2 * 30
    return int(min(100, max(0, math.floor(s))))


def band(score: int) -> str:
    return "low" if score < 40 else "moderate" if score < 70 else "high"


@app.get("/health")
def health() -> dict:
    m = load_model()
    return {"ok": True, "model": m["version"] if m else None}


@app.post("/ai/risk")
def risk(body: RiskIn) -> dict:
    model = load_model()
    if model is None:
        raise HTTPException(503, "Model not available; the API falls back to rules-v1")
    as_dict = lambda d: {c: getattr(d, c) for c in COMPONENTS if getattr(d, c) is not None}  # noqa: E731
    x = featurize(as_dict(body.today), [as_dict(h) for h in body.history], body.missedCheckin)
    if x is None:
        return {"version": model["version"], "p": None, "score": None, "band": None}
    z = model["intercept"] + sum(c * ((v - m) / s) for v, m, s, c in zip(x, model["mean"], model["scale"], model["coef"]))
    p = 1 / (1 + math.exp(-z))
    score = probability_to_score(p)
    return {"version": model["version"], "p": round(p, 6), "score": score, "band": band(score), "features": dict(zip(model["featureNames"], x))}


@app.post("/ai/train")
def retrain(people: int = 400, seed: int = 299) -> dict:
    from .train import train  # sklearn import is slow; only pay for it here

    m = train(n_people=min(max(people, 50), 2000), seed=seed)
    return {"name": m["name"], "version": m["version"], "trainedAt": m["trainedAt"], "metrics": m["metrics"]}
