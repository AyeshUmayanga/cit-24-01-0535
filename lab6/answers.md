# Lab 6 — Kubernetes Fundamentals with Minikube — Checkpoint Answers

**Name:** Ayesh Umayanga
**Module:** CCS3308 – Virtualization and Containers
**Lab:** Week 7 — Kubernetes Fundamentals with Minikube

---

## Checkpoint Q1
**In your own words, explain the difference between the control plane and a worker node.**

The control plane is the "brain" of the cluster — it makes all the global decisions (scheduling, scaling, responding to cluster events) and stores the cluster's state. It includes components like the API Server (the front door for all `kubectl` commands), etcd (the cluster's database), the Scheduler (decides which node a new Pod should run on), and the Controller Manager (runs the control loops that keep actual state matching desired state).

A worker node is where the actual application containers run. Each worker node has a kubelet (talks to the control plane and manages containers on that node), kube-proxy (handles networking/routing for Services), and a container runtime (e.g. Docker/containerd, which actually pulls images and runs containers).

In short: the control plane *decides*, the worker node *does*.

---

## Checkpoint Q2
**Delete the pod, recreate it from the same manifest, and check its IP. Has the IP changed? Explain why, using the "ephemeral" description of Pods.**

Yes, the IP address changed after the pod was deleted and recreated. This is because Pods are **ephemeral** — they are not meant to be permanent, stable entities. When a Pod is deleted, Kubernetes does not preserve any of its runtime state, including its internal cluster IP. When the Pod is recreated (even from the exact same manifest), Kubernetes treats it as a brand-new object, assigns it a new Pod IP from the cluster's internal network range, and gives it a fresh identity. This is precisely why relying on a Pod's IP directly is unsafe in Kubernetes — it's also why Services exist (see Q5), to give a stable network identity that doesn't change even when the underlying Pods do.

---

## Checkpoint Q3
**Using the control-loop model (Desired State → Controller watches → Actual State → Gap Detected → Reconcile), describe step by step what Kubernetes did when you deleted the pod.**

1. **Desired State:** The Deployment's spec declared that 3 replicas of the frontend Pod should always be running.
2. **Controller watches:** The Deployment Controller continuously watches the actual state of Pods matching its label selector (`app: frontend`) via the API Server.
3. **Actual State changes:** When I ran `kubectl delete pod <name>`, that Pod was terminated, dropping the actual replica count from 3 to 2.
4. **Gap Detected:** The Controller Manager's reconciliation loop compared desired (3) vs actual (2) and detected a mismatch.
5. **Reconcile:** The Deployment Controller immediately created a new Pod to replace the deleted one. The Scheduler assigned it to a node, the kubelet on that node pulled the image and started the container, and within a few seconds the new Pod reached `Running` state, restoring actual replicas back to 3.

This is Kubernetes' self-healing behaviour in action — it happens automatically, with no manual intervention needed.

---

## Checkpoint Q4
**Once you deploy the database tier in Part 7, why will you be able to scale the frontend without touching it?**

Because each tier (frontend, API, cache, database) is deployed as its own independent Kubernetes object (its own Deployment/StatefulSet) with its own scaling configuration. Scaling the frontend Deployment (`kubectl scale deployment frontend --replicas=5`) only changes the replica count for Pods matching the frontend's label selector — it has no effect on the API, cache, or database tiers, since they are entirely separate objects with their own specs and controllers. This mirrors the lecture's point that in a microservices/multi-container architecture, each service can scale independently based on its own load, without any tier depending on or being coupled to another tier's scale.

---

## Checkpoint Q5
**What is the difference between accessing a Pod directly via port-forward and accessing it through a Service? Why do Services matter, given that Pods are ephemeral?**

`kubectl port-forward` creates a temporary, local-machine-only tunnel directly to one specific Pod. It only works while the command is running in the terminal, it targets one Pod's exact identity, and if that Pod is deleted/replaced (getting a new IP, per Q2), the port-forward breaks and has to be restarted pointing at the new Pod.

A **Service**, in contrast, provides a stable, persistent virtual IP and DNS name that sits in front of a *set* of Pods (selected by label, e.g. `app: frontend`). It doesn't care which specific Pod instances are behind it at any moment — kube-proxy automatically updates the routing as Pods are replaced, scaled, or rescheduled. A NodePort Service also exposes that stable endpoint on every node's IP at a fixed port, accessible without any manual tunnel.

Services matter precisely *because* Pods are ephemeral: without a Service, every time a Pod died and was replaced with a new IP, anything trying to reach it would break. Services abstract that churn away and give clients one reliable address to talk to.

---

## Checkpoint Q6
**Referring to the lecture's list of things "Docker Compose Cannot" do, explain why this update-and-rollback would be much harder to do safely with Docker Compose alone.**

Docker Compose has no built-in concept of a **rolling update** — updating an image in Compose typically means stopping and recreating containers, causing downtime, with no automatic control over how many old vs new containers are up at once. Kubernetes' Deployment controller, on the other hand, replaces Pods gradually (a few at a time), continuously checks their readiness, and only proceeds once each new Pod is healthy — giving effectively zero-downtime updates.

Compose also has no built-in **rollback** mechanism. If a bad image is deployed with Compose, reverting means manually editing the compose file back to the old image tag and recreating containers by hand. Kubernetes keeps a revision history for every Deployment automatically, so `kubectl rollout undo` can instantly revert to the last known-good ReplicaSet — no manual tracking of "what was the previous image tag" required.

In short: Kubernetes gives you automated, monitored, reversible rollouts; Compose gives you neither built-in health-checking during updates nor a rollback history.

---

## Checkpoint Q7
**Explain why the frontend and API tiers use a Deployment while the database tier uses a StatefulSet. Refer to the Stateless vs Stateful comparison (pod naming, storage, ordering).**

The frontend and API tiers are **stateless** — any replica can serve any request identically, none of them store unique data locally, and if one is destroyed and replaced by a new Pod with a new name/IP, nothing is lost and no other component cares. This is exactly what a Deployment is built for: replicas are interchangeable, get randomly-suffixed names (e.g. `frontend-9d6559d7-9p2rk`), and can be created/destroyed/rescheduled in any order.

The database tier is **stateful** — postgres holds unique data on disk that must persist across restarts, and losing or duplicating that data would break the application. A StatefulSet gives each replica a **stable, predictable name** (`postgres-0`, not a random suffix), a **stable identity tied to its own PersistentVolumeClaim** (so `postgres-0` always reattaches to the *same* underlying storage volume even after being deleted and recreated — this is what Part 8 demonstrated), and **ordered, sequential creation/scaling/termination** (important for databases where startup order and identity matter, e.g. primary/replica setups). A Deployment could not guarantee any of this, which is why it's the wrong tool for a stateful workload like a database.

---

## Checkpoint Q8
**Would the demo data have survived if postgres had instead been deployed as a plain Deployment without a PersistentVolumeClaim? Explain your reasoning.**

No, it would not have survived. Without a PersistentVolumeClaim, a container's filesystem (including postgres's data directory) is **ephemeral** and tied to that specific container instance — it exists only in the container's writable layer. When a Pod is deleted and a replacement is created (as happened in Part 8 with `kubectl delete pod postgres-0`), the replacement gets a brand-new container instance starting from the image's original state, with no memory of anything written by the previous instance. The `demo` table and its row would simply be gone.

The PersistentVolumeClaim is what decouples the data's lifecycle from the Pod's lifecycle: the volume (backed by real storage, provisioned via the `volumeClaimTemplate`) exists independently and gets **reattached** to the new `postgres-0` Pod when it's recreated, which is exactly why the row survived pod deletion in the Part 8 test. This is the core reason a StatefulSet + PVC combination (not a plain Deployment) is required for any workload that needs durable data.

---

## Checkpoint Q9
**What status did the broken pod show? Compare it against the lecture's Pod Status table (Running / Pending / CrashLoopBackOff / OOMKilled) — does it match one of these exactly, or is it a related status not explicitly listed? Explain what it means.**

The broken pod showed status **`ImagePullBackOff`**. This is not one of the four statuses explicitly listed in the lecture's Pod Status table. It's a related status that occurs while the Pod is still in the broader **Pending** phase — specifically, it appears when Kubernetes cannot even pull the specified container image (in this case because the tag `nginx:definitely-not-a-real-tag` doesn't exist on Docker Hub — confirmed by the `describe pod` Events showing `manifest unknown: manifest unknown`).

Unlike `CrashLoopBackOff` (which happens *after* a container has successfully started but keeps crashing repeatedly), `ImagePullBackOff` happens *before* the container ever runs at all — the container never even starts because kubelet can't obtain the image. The Events also showed the intermediate status `ErrImagePull` on the first attempts, followed by `Pulling` → `Failed` retries, and finally `BackOff`/`ImagePullBackOff` once kubelet started applying an increasing delay between retry attempts (visible from the `(x5 over 14m)`, `(x42 over 14m)` repeat counts in the Events). This back-off behaviour prevents kubelet from hammering the registry with pull requests for an image that clearly does not exist.

---

*(Screenshots referenced above correspond to Task 1.1 through Task 10.1 in the `screenshots/` folder.)*
