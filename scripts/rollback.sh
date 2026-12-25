
#!/bin/bash

set -e

CONTAINER_NAME="post-deployment-app"
STABLE_IMAGE="post-deployment-api:stable"
PORT="8000"

echo "Starting rollback..."

# Remove failed container if it exists
if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    docker rm -f "$CONTAINER_NAME"
fi

echo "Deploying previous stable image..."

docker run -d \
    --name "$CONTAINER_NAME" \
    -p "${PORT}:8000" \
    "$STABLE_IMAGE"

echo "Waiting for application health..."

for i in {1..15}; do

    STATUS=$(docker inspect \
        --format='{{.State.Health.Status}}' \
        "$CONTAINER_NAME" 2>/dev/null || echo "starting")

    echo "Health status: $STATUS"

    if [ "$STATUS" = "healthy" ]; then
        echo "Rollback successful!"
        exit 0
    fi

    if [ "$STATUS" = "unhealthy" ]; then
        echo "Rollback failed: Application is unhealthy."
        exit 1
    fi

    sleep 5

done

echo "Rollback failed: Health check timed out."
exit 1
