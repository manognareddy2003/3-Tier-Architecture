# Use Case 5 — Helm and GitOps scaling

This branch contains the shared three-tier claims application and the Helm chart for Use Case 5. The chart deploys PostgreSQL, the backend, and the frontend. Its development values set the backend to two replicas, recording the GitOps scaling change.

## Main files

- `charts/claims-app/` — Helm chart templates and default values.
- `charts/claims-app/values-dev.yaml` — development override with `backend.replicaCount: 2`.
- `backend/` and `frontend/` — shared application source.
- `Dockerfile` and `frontend/Dockerfile` — application image definitions.

Review the image repositories, tags, and `postgres.existingSecret` in the chart values for your cluster. The chart expects a Secret named `postgres-secret` with `POSTGRES_DB`, `POSTGRES_USER`, and `POSTGRES_PASSWORD` keys.
