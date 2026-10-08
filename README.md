# Use Case 4 — Kubernetes deployment

This branch contains the shared three-tier claims application and the Kubernetes deployment for Use Case 4. The manifests deploy PostgreSQL, the backend, and the frontend into the `claims-app` namespace.

## Main files

- `k8s/` — namespace, Deployment, Service, and PostgreSQL Secret manifests.
- `usecase4-backend-final.yaml`, `usecase4-frontend-final.yaml`, and `usecase4-postgres-final.yaml` — recorded final resource definitions for this use case.
- `backend/` and `frontend/` — shared application source.
- `Dockerfile` and `frontend/Dockerfile` — application images used by the deployment.

The backend Deployment uses the image tag `demo.goharbor.io/midhtech-3-tier/3-tier-backend:ci-16`. Check the image references and Secret values for your environment before applying the manifests. Apply `k8s/namespace.yaml` first, then the remaining manifests in `k8s/`.
