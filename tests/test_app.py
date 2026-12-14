from types import SimpleNamespace

from fastapi.testclient import TestClient

import app.main as main


def test_health_and_root():
    c = TestClient(main.app)
    assert c.get("/healthz").json() == {"status": "ok"}
    assert c.get("/").json()["cloud"] == "azure"


def test_config_without_key_vault_returns_503(monkeypatch):
    monkeypatch.setattr(main, "KEY_VAULT_URL", "")
    assert TestClient(main.app).get("/config").status_code == 503


def test_config_reads_secret_without_exposing_value(monkeypatch):
    fake = SimpleNamespace(value="s3cr3t", properties=SimpleNamespace(version="v1"))
    monkeypatch.setattr(main, "KEY_VAULT_URL", "https://kv-test.vault.azure.net/")
    monkeypatch.setattr(main, "secret_client", lambda: SimpleNamespace(get_secret=lambda name: fake))
    r = TestClient(main.app).get("/config")
    assert r.status_code == 200
    assert r.json() == {"secret": "greeting", "loaded": True, "version": "v1"}
    assert "s3cr3t" not in r.text


def test_config_key_vault_error_returns_502(monkeypatch):
    def boom(name):
        raise RuntimeError("forbidden")

    monkeypatch.setattr(main, "KEY_VAULT_URL", "https://kv-test.vault.azure.net/")
    monkeypatch.setattr(main, "secret_client", lambda: SimpleNamespace(get_secret=boom))
    r = TestClient(main.app).get("/config")
    assert r.status_code == 502
    assert "forbidden" not in r.text


def test_readyz_reports_configuration(monkeypatch):
    monkeypatch.setattr(main, "KEY_VAULT_URL", "")
    assert TestClient(main.app).get("/readyz").json()["key_vault_configured"] is False
