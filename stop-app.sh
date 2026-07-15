#!/bin/bash
# stop-app.sh
# Stops the running containers WITHOUT removing them, so all persistent
# data (Redis volume) and configuration is preserved for next time.

echo "Stopping app ..."

docker stop webapp-container redis-container 2>/dev/null

echo "App stopped. State preserved - run start-app.sh to resume."
