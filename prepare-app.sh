#!/bin/bash
# prepare-app.sh
# Builds the custom web app image and creates the network + volume
# needed by the application. Safe to re-run.

set -e

echo "Preparing app ..."

# 1. Build the custom web app image from ./app
docker build -t webapp:latest ./app

# 2. Create a dedicated bridge network so the containers can talk
#    to each other by container name
if ! docker network inspect app-net >/dev/null 2>&1; then
    docker network create app-net
    echo "Created network: app-net"
else
    echo "Network app-net already exists"
fi

# 3. Create a named volume so Redis data survives container restarts
if ! docker volume inspect redis-data >/dev/null 2>&1; then
    docker volume create redis-data
    echo "Created volume: redis-data"
else
    echo "Volume redis-data already exists"
fi

echo "App resources prepared successfully."
