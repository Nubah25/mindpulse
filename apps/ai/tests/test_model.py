import json
from pathlib import Path

from fastapi.testclient import TestClient

from app.features import FEATURE_NAMES, featurize
from app.main import MODEL_PATH, app

client = TestClient(app)
FIXTURES = Path(__file__).resolve().parents[3] / "apps/api/test/fixtures/ml-v2-fixtures.json"


def test_feature_vector_shape():
    x = featurize({"routine": 50, "mood": 2}, [{"routine": 30, "mood": 1}] * 5, False)
    assert x is not None and len(x) == len(FEATURE_NAMES)
    assert featurize({}, [], False) is None


def test_exported_model_meets_the_quality_bar():
    m = json.loads(MODEL_PATH.read_text())
    assert m["featureNames"] == FEATURE_NAMES
    assert m["metrics"]["logisticRegression"]["auc"] >= 0.75
    assert m["metrics"]["logisticRegression"]["auc"] > m["metrics"]["rulesV1Auc"]


def test_risk_endpoint_matches_fixtures():
    for case in json.loads(FIXTURES.read_text()):
        r = client.post("/ai/risk", json={"today": case["today"], "history": case["history"], "missedCheckin": case["missedCheckin"]})
        assert r.status_code == 200
        assert abs(r.json()["p"] - case["p"]) < 1e-5


def test_a_hard_fortnight_scores_higher_than_a_good_one():
    good = {"routine": 15, "mood": 0, "sleep": 0.5}
    hard = {"routine": 75, "mood": 3, "sleep": 3, "journal": 1.2}
    p_good = client.post("/ai/risk", json={"today": good, "history": [good] * 14}).json()["p"]
    p_hard = client.post("/ai/risk", json={"today": hard, "history": [hard] * 14}).json()["p"]
    assert p_hard > 0.8 > 0.5 > p_good
