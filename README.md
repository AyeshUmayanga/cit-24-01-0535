# CCS3308 - Assignment 1: Dockerized Web App (Flask + Redis)

## Application Description
A simple visit-counter web application made of two independent services:

- **webapp** - a Python Flask web server that renders an HTML page showing
  how many times it has been visited.
- **redis** - a Redis database that stores the visit counter. Its data is
  kept in a persistent Docker volume so the counter survives restarts.

Every time you refresh the page, the Flask container asks the Redis
container to increment a counter, then displays the new value. This
demonstrates two containers running as separate services, communicating
with each other over a Docker network, and persisting state on disk.

## Deployment Requirements
- Docker Engine (>= 20.10)
- Bash shell (Linux/macOS/WSL)
- (Optional) Docker Compose v2, only needed if you prefer
  `docker compose` instead of the shell scripts

## Network and Volume Details
- **Network:** `app-net` - a custom bridge network created by
  `prepare-app.sh`. Both containers join this network, which lets them
  reach each other using their container names as hostnames
  (`webapp-container` -> `redis-container`).
- **Volume:** `redis-data` - a named Docker volume mounted at `/data`
  inside the Redis container. Redis is started with `--appendonly yes`
  so every write is persisted to this volume. Stopping, restarting or
  removing the *containers* does not delete this volume, so the visit
  count is never lost unless `remove-app.sh` is run.

## Container Configuration
| Setting            | webapp-container            | redis-container              |
|---------------------|------------------------------|-------------------------------|
| Image                | built locally: `webapp:latest` | `redis:7-alpine` (Docker Hub) |
| Port (host:container)| `5000:5000`                  | `6379:6379`                   |
| Network               | `app-net`                    | `app-net`                     |
| Volume                | -                            | `redis-data:/data`            |
| Restart policy         | `unless-stopped`             | `unless-stopped`              |
| Config method          | environment variables (`REDIS_HOST`, `REDIS_PORT`) | startup argument (`--appendonly yes`) |

## Container List
1. **webapp-container** - Flask web server, serves the UI on port 5000.
2. **redis-container** - Redis database, stores the visit counter, exposed on port 6379.

## Instructions

### Prepare (build image, create network & volume)
```bash
./prepare-app.sh
```

### Run the application
```bash
./start-app.sh
```
Then open a web browser and go to **http://localhost:5000**

### Pause the application (data is kept)
```bash
./stop-app.sh
```
Running `./start-app.sh` again resumes with the same data and config.

### Delete everything (containers, network, volume, image)
```bash
./remove-app.sh
```

### (Optional) Using Docker Compose instead
```bash
docker compose up -d --build   # prepare + start
docker compose stop            # pause
docker compose down --volumes  # remove everything
```

## Example Workflow
```
# Create application resources
./prepare-app.sh
Preparing app ...
App resources prepared successfully.

# Run the application
./start-app.sh
Running app ...
The app is available at http://localhost:5000

# Open a web browser and interact with the application

# Pause the application
./stop-app.sh
Stopping app ...
App stopped. State preserved - run start-app.sh to resume.

# Delete all application resources
./remove-app.sh
Removed app.
```

## Project Structure
```
.
├── app/
│   ├── app.py
│   ├── requirements.txt
│   └── Dockerfile
├── prepare-app.sh
├── start-app.sh
├── stop-app.sh
├── remove-app.sh
├── docker-compose.yaml
└── README.md
```
