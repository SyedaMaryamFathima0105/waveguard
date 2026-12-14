import sys
from pathlib import Path

from fastapi.testclient import TestClient

backend_path = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(backend_path))

from app.core.config import settings
from app.main import app

client = TestClient(app)


def test_public_mode_blocks_mutations_but_keeps_reads_and_routing(monkeypatch):
    monkeypatch.setattr(settings, "PUBLIC_READ_ONLY", True)

    blocked = client.post("/api/simulator/reset")
    assert blocked.status_code == 403
    assert blocked.json()["detail"] == "This public WaveGuard demo is read-only."

    locations = client.get("/api/locations")
    assert locations.status_code == 200

    route = client.post(
        "/api/routes/calculate",
        json={
            "origin_node_id": "node-majestic",
            "destination_node_id": "node-hebbal",
            "avoid_blocked": True,
        },
    )
    assert route.status_code == 200
    assert route.json()["success"] is True


def test_local_mode_keeps_mutations_enabled(monkeypatch):
    monkeypatch.setattr(settings, "PUBLIC_READ_ONLY", False)

    response = client.post("/api/simulator/step")
    assert response.status_code == 200


def test_public_settings_do_not_expose_database_url_or_ai_key(monkeypatch):
    monkeypatch.setattr(settings, "PUBLIC_READ_ONLY", True)
    monkeypatch.setattr(settings, "DATABASE_URL", "postgresql://user:secret@db.example/waveguard")
    monkeypatch.setattr(settings, "GROQ_API_KEY", "sensitive-api-key-value")

    response = client.get("/api/settings")
    assert response.status_code == 200
    data = response.json()
    assert data["database_url"] == "postgresql"
    assert data["groq_configured"] is False
    assert data["groq_key_preview"] == ""


def test_cors_allows_explicit_local_origin_without_credentials():
    response = client.options(
        "/api/locations",
        headers={
            "Origin": "http://localhost:5173",
            "Access-Control-Request-Method": "POST",
        },
    )

    assert response.status_code == 200
    assert response.headers["access-control-allow-origin"] == "http://localhost:5173"
    assert "access-control-allow-credentials" not in response.headers
