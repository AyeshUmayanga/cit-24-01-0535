#!/bin/bash
# start-app.sh
# Starts (or resumes) all service containers.
# If a container already exists (e.g. after stop-app.sh) it is simply
# started again so no state/config is lost. Otherwise it is created fresh.

set -e

echo "Running app ..."

start_or_run() {
    local name="$1"
    shift
    if docker ps -a --format '{{.Names}}' | grep -Eq "^${name}\$"; then
        echo "Starting existing container: ${name}"
        docker start "${name}" >/dev/null
    else
        echo "Creating and starting container: ${name}"
        docker run -d --name "${name}" "$@" >/dev/null
    fi
}

# Database service (Redis) - keeps its data in the redis-data volume
start_or_run redis-container \
    --network app-net \
    --restart unless-stopped \
    -p 6379:6379 \
    -v redis-data:/data \
    redis:7-alpine redis-server --appendonly yes

# Web service (Flask) - talks to Redis over the app-net network
start_or_run webapp-container \
    --network app-net \
    --restart unless-stopped \
    -p 5000:5000 \
    -e REDIS_HOST=redis-container \
    -e REDIS_PORT=6379 \
    webapp:latest

echo "The app is available at http://localhost:5000"
