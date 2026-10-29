# Use Case 15: Design Multi-Environment Promotion

## Objective
Design and validate environment-specific deployments for Dev, QA, and Stage using Helm and Kubernetes.

## Tools Used
- Docker
- Kubernetes
- Helm
- kubectl
- Bash
- VS Code

## Environment Configuration

| Setting | Dev | QA | Stage |
|---|---|---|---|
| Namespace | claims-dev | claims-qa | claims-stage |
| Replicas | 1 | 2 | 3 |
| CPU Request | 100m | 200m | 300m |
| Memory Request | 128Mi | 256Mi | 512Mi |
| LOG_LEVEL | DEBUG | INFO | WARN |
| APP_ENV | dev | qa | stage |
| Image | Same SHA256 digest | Same SHA256 digest | Same SHA256 digest |

## Implementation Steps

1. Created an environment configuration matrix.
2. Created a Helm chart using `helm create claims-chart`.
3. Created common and environment-specific values files.
4. Configured an immutable Nginx image digest.
5. Deployed the application to separate Kubernetes namespaces.
6. Implemented a local manual approval script for Stage promotion.
7. Verified replicas, resource requests, image digests, and environment variables.
8. Tested rollback and restoration across all three environments.

## Helm Values Files
- `claims-chart/values-common.yaml`
- `claims-chart/values-dev.yaml`
- `claims-chart/values-qa.yaml`
- `claims-chart/values-stage.yaml`

## Deployment Verification

Dev:
- Helm release: uc15-dev
- Replicas: 1/1

QA:
- Helm release: uc15-qa
- Replicas: 2/2

Stage:
- Helm release: uc15-stage
- Replicas: 3/3

## Stage Approval
The `approve-stage.sh` script requires an explicit yes/no response before Stage deployment.

## Rollback Testing
- Dev: Rollback and restoration successful.
- QA: Rollback and restoration successful.
- Stage: Manual rollback approval tested, rollback and restoration successful.

All environments were restored to their updated configurations.

## Troubleshooting
- Docker daemon connection issue.
- Missing local Nginx image.
- Missing QA namespace.
- VS Code `code` command unavailable in PATH.
- Missing environment variables in the original Helm deployment template.
- Kubernetes connection refused after restarting the Mac.

## Result
Successfully demonstrated multi-environment Helm configuration, immutable image promotion, environment isolation, approval-controlled Stage changes, and rollback recovery.

## Scope Notes
This lab uses Nginx as a demonstration application. Production secret management, database isolation, and CI/CD-enforced approval controls were not implemented.
