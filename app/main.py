import logging
import os
from datetime import datetime, timezone

import psycopg2
import redis
from fastapi import FastAPI, HTTPException
from prometheus_fastapi_instrumentator import Instrumentator

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)

logger = logging.getLogger("post-deployment-api")

app = FastAPI(
    title="Post Deployment Validation API",
    version="5.0.0"
)

# Enable Prometheus metrics
Instrumentator().instrument(app).expose(app)

DATABASE_CONFIG = {
    "host": os.getenv("DATABASE_HOST", "localhost"),
    "port": int(os.getenv("DATABASE_PORT", "5432")),
    "dbname": os.getenv("DATABASE_NAME", "validation_db"),
    "user": os.getenv("DATABASE_USER", "appuser"),
    "password": os.getenv("DATABASE_PASSWORD", "apppassword"),
    "connect_timeout": 3
}

REDIS_HOST = os.getenv("REDIS_HOST", "localhost")
REDIS_PORT = int(os.getenv("REDIS_PORT", "6379"))


@app.get("/")
def home():
    return {
        "message": "Application is running",
        "version": "5.0.0"
    }


@app.get("/health")
def health():
    logger.info("Health check successful")

    return {
        "status": "healthy",
        "timestamp": datetime.now(timezone.utc).isoformat()
    }


@app.get("/ready")
def readiness():
    try:
        with psycopg2.connect(**DATABASE_CONFIG) as connection:
            with connection.cursor() as cursor:
                cursor.execute("SELECT 1")
                cursor.fetchone()

        redis_client = redis.Redis(
            host=REDIS_HOST,
            port=REDIS_PORT,
            socket_connect_timeout=3,
            socket_timeout=3,
            decode_responses=True
        )

        redis_client.ping()
        redis_client.close()

        logger.info("Readiness check successful")

        return {
            "status": "ready",
            "postgresql": "connected",
            "redis": "connected"
        }

    except Exception:
        logger.exception("Readiness check failed")

        raise HTTPException(
            status_code=503,
            detail="Application dependencies are unavailable"
        )


@app.get("/test-error")
def test_error():
    logger.error(
        "Simulated application failure for log validation testing"
    )

    return {
        "message": "Test error logged successfully"
    }
