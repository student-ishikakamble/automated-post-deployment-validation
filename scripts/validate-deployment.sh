

#!/bin/bash

set -u

# Configuration
CONTAINER_NAME="${CONTAINER_NAME:-post-deployment-app}"
APP_URL="${APP_URL:-http://localhost:8000}"

MAX_ATTEMPTS="${MAX_ATTEMPTS:-12}"
WAIT_TIME="${WAIT_TIME:-5}"

MAX_CPU="${MAX_CPU:-80}"
MAX_MEMORY="${MAX_MEMORY:-80}"

AUTO_ROLLBACK="${AUTO_ROLLBACK:-true}"

echo "======================================"
echo " Starting Post-Deployment Validation"
echo "======================================"

echo "Target Container: $CONTAINER_NAME"
echo "Application URL: $APP_URL"
echo "Automatic Rollback: $AUTO_ROLLBACK"

# Capture initial restart count before validation
INITIAL_RESTART_COUNT=$(docker inspect \
    --format='{{.RestartCount}}' \
    "$CONTAINER_NAME" 2>/dev/null || echo "unknown")

echo "Initial Restart Count: $INITIAL_RESTART_COUNT"

for i in $(seq 1 "$MAX_ATTEMPTS"); do

    echo ""
    echo "Validation attempt: $i/$MAX_ATTEMPTS"

    CONTAINER_STATUS=$(docker inspect \
        --format='{{.State.Status}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "missing")

    HEALTH_STATUS=$(docker inspect \
        --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "missing")

    RESTART_COUNT=$(docker inspect \
        --format='{{.RestartCount}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "unknown")

    STATS=$(docker stats --no-stream \
        --format '{{.CPUPerc}} {{.MemPerc}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "0% 0%")

    CPU_USAGE=$(echo "$STATS" | awk '{gsub(/%/,"",$1); print $1}')
    MEMORY_USAGE=$(echo "$STATS" | awk '{gsub(/%/,"",$2); print $2}')

    CPU_USAGE=${CPU_USAGE:-0}
    MEMORY_USAGE=${MEMORY_USAGE:-0}

    CONTAINER_STARTED_AT=$(docker inspect \
        --format='{{.State.StartedAt}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "")

    APP_LOGS=$(docker logs --since "$CONTAINER_STARTED_AT" \
        "$CONTAINER_NAME" 2>&1 || true)

    if echo "$APP_LOGS" | grep -Eiq '(^|[[:space:]])(ERROR|CRITICAL)([[:space:]]|:|$)'; then
        LOG_STATUS="failed"
    else
        LOG_STATUS="passed"
    fi

    echo "Container: $CONTAINER_STATUS"
    echo "Health: $HEALTH_STATUS"
    echo "Initial Restart Count: $INITIAL_RESTART_COUNT"
    echo "Current Restart Count: $RESTART_COUNT"
    echo "CPU Usage: ${CPU_USAGE}%"
    echo "Memory Usage: ${MEMORY_USAGE}%"
    echo "Log Status: $LOG_STATUS"

    if [ "$CONTAINER_STATUS" = "running" ] && \
       [ "$HEALTH_STATUS" = "healthy" ] && \
       [ "$INITIAL_RESTART_COUNT" != "unknown" ] && \
       [ "$RESTART_COUNT" = "$INITIAL_RESTART_COUNT" ] && \
       [ "$LOG_STATUS" = "passed" ] && \
       awk -v cpu="$CPU_USAGE" -v max="$MAX_CPU" 'BEGIN {exit !(cpu <= max)}' && \
       awk -v mem="$MEMORY_USAGE" -v max="$MAX_MEMORY" 'BEGIN {exit !(mem <= max)}' && \
       curl -fsS "$APP_URL/health" > /dev/null && \
       curl -fsS "$APP_URL/ready" > /dev/null; then

        echo ""
        echo "SUCCESS: Deployment validation passed!"
        exit 0
    fi

    echo "Validation pending..."
    sleep "$WAIT_TIME"

done

echo ""
echo "======================================"
echo "Deployment validation FAILED!"
echo "======================================"

if [ "$AUTO_ROLLBACK" = "true" ]; then

    echo "Starting automatic rollback..."
    ./scripts/rollback.sh

else

    echo "Automatic rollback is disabled."
    echo "Manual investigation is required."

fi

exit 1
