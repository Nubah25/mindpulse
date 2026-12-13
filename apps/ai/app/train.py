"""Train the risk model and export it for the API.

    cd apps/ai && .venv/Scripts/python -m app.train      (Windows)
    cd apps/ai && .venv/bin/python -m app.train          (macOS/Linux)

Writes
  apps/api/src/risk/risk-model.json            - coefficients + metrics (the API scores with these)
  apps/api/test/fixtures/ml-fixtures.json      - parity cases checked by the API's vitest suite

v3 (December 2026): trained without daily check-in data (the daily check-in was replaced by Weekly
Progress); the label is the next Weekly Progress total >= 5.

Two candidates are compared on people the model never saw (split by person, not by day):
logistic regression and gradient boosting. Logistic regression is exported: it is transparent
(one weight per feature), small enough to run inside the API on any host, and scores within a
point or two of gradient boosting on this data. Both sets of metrics go into model_reports.
"""
from __future__ import annotations

import json
import random
from datetime import datetime, timezone
from pathlib import Path

import numpy as np
from sklearn.ensemble import GradientBoostingClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, brier_score_loss, precision_score, recall_score, roc_auc_score
from sklearn.model_selection import GroupShuffleSplit
from sklearn.preprocessing import StandardScaler

from .features import COMPONENTS, FEATURE_NAMES, featurize
from .simulate import LABEL_THRESHOLD, build_dataset, simulate_person

VERSION = "ml-v3.0"
CHANGE = (
    "Daily check-in removed (replaced by Weekly Progress): the routine, mood and missed-check-in inputs "
    "and the sleep-hours part of the sleep signal are gone. Added chat (share of messages the safety "
    "classifier marked concern/crisis); sleep became late-night activity. Rules re-weighted (rules-v2); "
    "label is now the next Weekly Progress total >= 5."
)
ROOT = Path(__file__).resolve().parents[3]
MODEL_OUT = ROOT / "apps/api/src/risk/risk-model.json"
FIXTURES_OUT = ROOT / "apps/api/test/fixtures/ml-fixtures.json"
HIGH = 0.80  # p >= 0.80 maps to the "high" band (apps/api/src/risk/ml.ts probabilityToScore)

# Same as WEIGHTS in apps/api/src/risk/rules.ts (rules-v2)
WEIGHTS = {"journal": 0.3, "voice": 0.15, "games": 0.25, "chat": 0.15, "late_night": 0.15}


def rules_score(x: list[float]) -> float:
    """rules-v2 on the same feature row, for comparison (uses only the personal z-scores)."""
    f = dict(zip(FEATURE_NAMES, x))
    w_sum = z_sum = 0.0
    for c in COMPONENTS:
        if f[f"has_{c}"]:
            w_sum += WEIGHTS[c]
            z_sum += WEIGHTS[c] * f[f"z_{c}"]
    z = z_sum / w_sum if w_sum else 0.0
    return min(100.0, max(0.0, 30 + 20 * z))


def metrics(y: np.ndarray, p: np.ndarray) -> dict:
    hi = p >= HIGH
    return {
        "auc": round(float(roc_auc_score(y, p)), 4),
        "brier": round(float(brier_score_loss(y, p)), 4),
        "accuracy": round(float(accuracy_score(y, p >= 0.5)), 4),
        "precisionHigh": round(float(precision_score(y, hi, zero_division=0)), 4),
        "recallHigh": round(float(recall_score(y, hi, zero_division=0)), 4),
    }


def train(n_people: int = 400, seed: int = 299) -> dict:
    data = build_dataset(n_people=n_people, seed=seed)
    X = np.array([s.features for s in data])
    y = np.array([s.label for s in data])
    groups = np.array([s.person for s in data])
    tr, te = next(GroupShuffleSplit(n_splits=1, test_size=0.25, random_state=seed).split(X, y, groups))

    scaler = StandardScaler().fit(X[tr])
    lr = LogisticRegression(C=1.0, max_iter=2000).fit(scaler.transform(X[tr]), y[tr])
    p_lr = lr.predict_proba(scaler.transform(X[te]))[:, 1]

    gb = GradientBoostingClassifier(n_estimators=150, max_depth=3, random_state=seed).fit(X[tr], y[tr])
    p_gb = gb.predict_proba(X[te])[:, 1]

    v1 = np.array([rules_score(list(x)) for x in X[te]])
    v1_auc = round(float(roc_auc_score(y[te], v1)), 4)

    coef = lr.coef_[0]
    model = {
        "name": "risk-ml",
        "version": VERSION,
        "algorithm": "logistic_regression",
        "trainedAt": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "bands": {"moderateFrom": 0.5, "highFrom": HIGH},
        "label": f"next Weekly Progress (within 7 days) total >= {LABEL_THRESHOLD} (moderate band or higher)",
        "change": CHANGE,
        "featureNames": FEATURE_NAMES,
        "mean": [round(float(v), 6) for v in scaler.mean_],
        "scale": [round(float(v), 6) for v in scaler.scale_],
        "coef": [round(float(v), 6) for v in coef],
        "intercept": round(float(lr.intercept_[0]), 6),
        "metrics": {
            "data": "synthetic cohort, same generative story as the demo seed (no daily check-ins)",
            "people": n_people,
            "trainRows": int(len(tr)),
            "testRows": int(len(te)),
            "testPeople": int(len(set(groups[te]))),
            "prevalence": round(float(y.mean()), 4),
            "logisticRegression": metrics(y[te], p_lr),
            "gradientBoosting": metrics(y[te], p_gb),
            "rulesAuc": v1_auc,
            "rulesVersion": "rules-v2",
            "topFeatures": sorted(
                ({"feature": n, "weight": round(float(w), 3)} for n, w in zip(FEATURE_NAMES, coef)),
                key=lambda d: -abs(d["weight"]),
            )[:6],
        },
    }
    return model


def predict(model: dict, x: list[float]) -> float:
    z = model["intercept"] + sum(
        c * ((v - m) / s) for v, m, s, c in zip(x, model["mean"], model["scale"], model["coef"])
    )
    return 1 / (1 + np.exp(-z))


def fixtures(model: dict, n: int = 12) -> list[dict]:
    r = random.Random(7)
    cases = []
    while len(cases) < n:
        feats, _ = simulate_person(r, 30)
        d = r.randrange(1, 30)
        today, history = feats[d], feats[max(0, d - 14):d]
        x = featurize(today, history)
        if x is None:
            continue
        cases.append({"today": today, "history": history, "features": x, "p": round(float(predict(model, x)), 6)})
    return cases


def main() -> None:
    model = train()
    MODEL_OUT.write_text(json.dumps(model, indent=2) + "\n", encoding="utf-8")
    FIXTURES_OUT.parent.mkdir(parents=True, exist_ok=True)
    FIXTURES_OUT.write_text(json.dumps(fixtures(model), indent=1) + "\n", encoding="utf-8")
    m = model["metrics"]
    print(f"{VERSION}: LR {m['logisticRegression']}  GB {m['gradientBoosting']}  rules-v2 AUC {m['rulesAuc']}")
    print(f"wrote {MODEL_OUT.relative_to(ROOT)} and {FIXTURES_OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
