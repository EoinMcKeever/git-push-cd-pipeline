from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health():
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "healthy"}

def test_root():
    response = client.get("/")

    assert response.status_code == 200

    data = response.json()

    assert data["message"].strip()
    assert data["version"] == app.version

def test_root_with_revision(monkeypatch):
    monkeypatch.setenv("APP_REVISION", "test-commit-123")

    response = client.get("/")

    assert response.status_code == 200
    assert response.json()["revision"] == "test-commit-123"


def test_root_without_revision(monkeypatch):
    monkeypatch.delenv("APP_REVISION", raising=False)

    response = client.get("/")

    assert response.status_code == 200
    assert response.json()["revision"] == "unknown"