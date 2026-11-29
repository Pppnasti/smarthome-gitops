"""Тесты HTTP API через TestClient."""
import pytest
from fastapi.testclient import TestClient

from rules import config
from rules.main import app


@pytest.fixture
def client(monkeypatch):
    monkeypatch.setattr(config, "ALERT_THRESHOLD_C", 32.0)
    with TestClient(app) as test_client:
        yield test_client


def test_health(client):
    assert client.get("/health/live").json() == {"status": "alive"}
    assert client.get("/health/ready").status_code == 200


def test_index_reports_version(client):
    body = client.get("/").json()
    assert body["service"] == "smarthome-rules"
    assert body["version"] == config.APP_VERSION


def test_rules_list_matches_count(client):
    body = client.get("/rules").json()
    assert body["count"] == len(body["rules"])
    assert {"overheat", "high-temperature", "freeze"} <= {r["name"] for r in body["rules"]}


def test_evaluate_warning(client):
    response = client.post("/evaluate", json={"device_id": "thermo-01", "temperature_c": 33.0})
    assert response.status_code == 200
    assert response.json()["verdict"] == "warning"
    assert response.json()["alert"] is True


def test_evaluate_rejects_invalid_reading(client):
    assert client.post("/evaluate", json={"device_id": "", "temperature_c": 500}).status_code == 422


def test_secret_value_is_not_exposed(client, monkeypatch):
    monkeypatch.setattr(config, "DB_PASSWORD", "test-only-value")
    response = client.get("/config")
    assert response.json()["db_password_present"] is True
    assert "test-only-value" not in response.text


def test_metrics(client):
    client.post("/evaluate", json={"device_id": "thermo-01", "temperature_c": 20.0})
    assert "smarthome_evaluations_total" in client.get("/metrics").text
