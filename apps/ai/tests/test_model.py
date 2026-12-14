import json
from pathlib import Path

from fastapi.testclient import TestClient

from app.features import COMPONENTS, FEATURE_NAMES, featurize
from app.main import MODEL_PATH, app

client = TestClient(app)
FIXTURES = Path(__file__).resolve().parents[3] / "apps/api/test/fixtures/ml-fixtures.json"


def test_feature_vector_shape():
    x = featurize({"journal": 0.8, "games": 0.6}, [{"journal": 0.1, "games": 0.3}] * 5)
    assert x is not None and len(x) == len(FEATURE_NAMES)
    assert featurize({}, []) is None


def test_no_daily_check_in_inputs_remain():
    # The daily check-in was removed: nothing may depend on it.
    assert not any(k in " ".join(FEATURE_NAMES) for k in ("routine", "mood", "missed_checkin", "sleep_gap"))
    assert set(COMPONENTS) == {"journal", "voice", "games", "chat", "late_night"}


def test_exported_model_meets_the_quality_bar():
    m = json.loads(MODEL_PATH.read_text())
    assert m["version"].startswith("ml-v3")
    assert m["featureNames"] == FEATURE_NAMES
    assert m["metrics"]["logisticRegression"]["auc"] >= 0.75
    assert m["metrics"]["logisticRegression"]["auc"] > m["metrics"]["rulesAuc"]
    assert "Weekly Progress" in m["label"] and "Weekly Progress" in m["change"]


def test_risk_endpoint_matches_fixtures():
    for case in json.loads(FIXTURES.read_text()):
        r = client.post("/ai/risk", json={"today": case["today"], "history": case["history"]})
        assert r.status_code == 200
        assert abs(r.json()["p"] - case["p"]) < 1e-5


def test_a_hard_fortnight_scores_higher_than_a_good_one():
    good = {"journal": -0.6, "games": 0.1, "chat": 0.0, "late_night": 0.0}
    hard = {"journal": 1.2, "games": 0.9, "chat": 0.5, "late_night": 2.0}
    p_good = client.post("/ai/risk", json={"today": good, "history": [good] * 14}).json()["p"]
    p_hard = client.post("/ai/risk", json={"today": hard, "history": [hard] * 14}).json()["p"]
    assert p_hard > 0.8 > 0.5 > p_good


def test_games_day_value_matches_the_api():
    """Same vectors as the API's vitest suite (apps/api/test/unit/risk.test.ts)."""
    import json
    from app.features import games_day_value

    vectors = json.loads((Path(__file__).resolve().parents[3] / "apps/api/test/fixtures/games-day-vectors.json").read_text(encoding="utf-8"))
    for v in vectors:
        assert games_day_value(v["echoes"], v["playsToday"], v["previous"]) == v["expected"], v["case"]
