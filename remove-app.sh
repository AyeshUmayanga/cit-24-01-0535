#!/bin/bash
# remove-app.sh
# Removes every resource created by prepare-app.sh / start-app.sh:
# containers, network, volume and the custom image.
# WARNING: this permanently deletes the Redis data volume.

echo "Removing app ..."

docker rm -f webapp-container redis-container 2>/dev/null

docker network rm app-net 2>/dev/null

docker volume rm redis-data 2>/dev/null

docker rmi webapp:latest 2>/dev/null

echo "Removed app."
