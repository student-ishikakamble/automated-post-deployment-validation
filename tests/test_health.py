
from fastapi.testclient import TestClient
from unittest.mock import patch, MagicMock

from app.main import app

client = TestClient(app)


def test_home_endpoint():
    response = client.get("/")

    assert response.status_code == 200
    assert response.json()["message"] == "Application is running"


def test_health_endpoint():
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json()["status"] == "healthy"
    assert "timestamp" in response.json()


@patch("app.main.redis.Redis")
@patch("app.main.psycopg2.connect")
def test_readiness_endpoint_success(mock_db, mock_redis):
    mock_connection = MagicMock()
    mock_cursor = MagicMock()

    mock_db.return_value.__enter__.return_value = mock_connection
    mock_connection.cursor.return_value.__enter__.return_value = mock_cursor

    mock_redis_instance = MagicMock()
    mock_redis.return_value = mock_redis_instance

    response = client.get("/ready")

    assert response.status_code == 200
    assert response.json()["status"] == "ready"
    assert response.json()["postgresql"] == "connected"
    assert response.json()["redis"] == "connected"

    mock_db.assert_called_once()
    mock_redis_instance.ping.assert_called_once()


@patch("app.main.redis.Redis")
@patch("app.main.psycopg2.connect")
def test_readiness_endpoint_database_failure(mock_db, mock_redis):
    mock_db.side_effect = Exception("Database unavailable")

    response = client.get("/ready")

    assert response.status_code == 503
    assert response.json()["detail"] == (
        "Application dependencies are unavailable"
    )

    mock_redis.assert_not_called()
