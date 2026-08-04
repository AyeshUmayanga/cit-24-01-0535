# Lab 6 — Kubernetes Fundamentals with Minikube

**Module:** CCS3308 – Virtualization and Containers
**Student:** Ayesh Umayanga
**Week:** 7 — Container Orchestration & Kubernetes

## Overview

This lab moves from Docker (Weeks 3–5) to Kubernetes, using a local single-node cluster created with **Minikube**. A small multi-tier application — frontend, API, cache, and database — is deployed entirely from public Docker Hub images (no custom builds), demonstrating core Kubernetes concepts: Pods, Deployments, Services, StatefulSets, self-healing, scaling, rolling updates/rollbacks, persistent storage, and troubleshooting.

## Architecture

| Tier | Image | Port | Kubernetes Object |
|---|---|---|---|
| Frontend | `nginx:alpine` | 80 | Pod (Part 2) → Deployment (3 replicas) + NodePort Service |
| API | `kennethreitz/httpbin` | 80 | Deployment (2 replicas) + ClusterIP Service |
| Cache | `redis:7-alpine` | 6379 | Deployment (1 replica) + ClusterIP Service |
| Database | `postgres:16-alpine` | 5432 | StatefulSet (1 replica) + PVC (1Gi) + headless Service |

## Folder Structure

```
lab6/
├── k8s/                        # All Kubernetes YAML manifests
│   ├── pod-frontend.yaml
│   ├── deployment-frontend.yaml
│   ├── service-frontend.yaml
│   ├── api-deployment.yaml
│   ├── api-service.yaml
│   ├── cache-deployment.yaml
│   ├── cache-service.yaml
│   ├── postgres-statefulset.yaml
│   └── postgres-service.yaml
├── screenshots/                 # One screenshot per numbered task (Task 1.1 – 10.1)
├── answers.md                   # Written answers to Checkpoint Questions 1–9
└── README.md                    # This file
```

## How to Run This Lab

1. Start Minikube:
   ```
   minikube start --driver=docker
   kubectl get nodes
   ```
2. Apply all manifests:
   ```
   kubectl apply -f k8s/
   ```
3. Verify everything is running:
   ```
   kubectl get all
   ```
4. Access the frontend:
   ```
   minikube service frontend --url
   ```
5. Clean up when done:
   ```
   kubectl delete -f k8s/
   minikube stop
   ```

## What Was Demonstrated

- **Part 1** — Explored cluster architecture (control plane vs worker node components) via `kubectl cluster-info` and `kubectl get pods -n kube-system`.
- **Part 2** — Deployed a single frontend Pod, inspected it, and accessed it via `port-forward`.
- **Part 3** — Converted the Pod into a 3-replica Deployment and observed Kubernetes' self-healing behaviour after manually deleting a Pod.
- **Part 4** — Scaled the frontend Deployment up to 5 replicas and back down to 2.
- **Part 5** — Exposed the frontend via a NodePort Service and accessed it without `port-forward`.
- **Part 6** — Performed a rolling update (`nginx:1.27-alpine`) and a rollback using `kubectl rollout`.
- **Part 7** — Deployed the remaining tiers (API, cache, database) as Deployments/StatefulSet with Services, and verified internal connectivity using a temporary `busybox` debug Pod.
- **Part 8** — Verified data persistence: inserted a row into Postgres, deleted the `postgres-0` Pod, and confirmed the row survived thanks to the PersistentVolumeClaim.
- **Part 9** — Enabled the `metrics-server` addon, checked live CPU/memory usage with `kubectl top`, and deliberately broke a Pod with an invalid image tag to observe `ImagePullBackOff`.
- **Part 10** — Cleaned up all application resources and stopped the Minikube cluster.

## Key Learnings

- Kubernetes' control-loop model continuously reconciles actual state with desired state, enabling automatic self-healing without manual intervention.
- Pods are ephemeral (new IP on every recreation); Services provide the stable network identity applications actually depend on.
- Deployments suit stateless, interchangeable replicas; StatefulSets (with PVCs) are required for stateful workloads like databases where identity and storage must persist across Pod restarts.
- Kubernetes provides built-in rolling updates and one-command rollbacks — capabilities Docker Compose does not offer natively.
- Kubernetes surfaces detailed troubleshooting information (Pod status, Events) that make diagnosing failures like `ImagePullBackOff` straightforward.

See `answers.md` for full written responses to all 9 Checkpoint Questions.
