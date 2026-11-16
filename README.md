# Use Case 20: Onboard a New App Using Platform Standards

## Objective

Onboard a second, small application through the same platform delivery and operations path used for earlier use cases. The new application is the separate Flask project [`platform-demo`](https://gitlab.com/midhtech-group4/platform-demo); it does not reuse the Claims app in this repository.

## Completed lab result

All seven steps in the Use Case 20 brief were completed for the local lab:

1. Created the separate GitLab project and Flask app with `/`, `/health`, and `/metrics` endpoints.
2. Ran unit tests, Docker build, Trivy scan, and a private Harbor image push through Jenkins.
3. Validated the Helm chart and configured Argo CD to deploy it.
4. Created a Kubernetes image pull secret for the private Harbor image. The app itself needs no runtime secret.
5. Verified the Argo CD Application was **Synced** and **Healthy**, with one available Kubernetes replica and a working health endpoint.
6. Checked Prometheus metrics, Grafana panels, pod logs, and a controlled availability alert that fired and cleared after recovery.
7. Saved the handover and restart instructions in the app repository.

The deployed image is `demo.goharbor.io/platform-demo-uc20/platform-demo:d2e863e`. The final app handover commit is `246b695`. The release is a local Docker Desktop lab: access on `127.0.0.1:30080` depends on the documented `kubectl port-forward` command running.

## Guide and evidence

| File | Contents |
| --- | --- |
| [Use Case 20 Word guide](usecase-20/Use%20Case%2020%20New%20Application%20Onboarding.docx) | Seven completed steps, VS Code commands, verification, restart path, and all **26 saved screenshots** |
| [App handover](https://gitlab.com/midhtech-group4/platform-demo/-/blob/main/HANDOVER.md) | App-specific deployment, operations, and troubleshooting notes |

The Word guide labels intermediate setup and failed attempts separately from the verified final result. It does not include Harbor robot passwords or other secret values.

## Quick verification after a Mac restart

Start Docker Desktop, then run these commands from a VS Code terminal:

```sh
kubectl -n argocd get application platform-demo
kubectl -n platform-demo get deploy,pods,svc
kubectl -n platform-demo port-forward --address 127.0.0.1 service/platform-demo 30080:8080
```

Keep the port forward running. In another terminal:

```sh
curl -fsS http://127.0.0.1:30080/health
curl -fsS http://127.0.0.1:30080/metrics
kubectl -n platform-demo logs deploy/platform-demo --tail=30
```

The scoped Harbor robot and Argo CD read key expire around **13 December 2026**. The scoped GitLab write key on the Mac expires **14 December 2026**. Rotate them before expiry if this lab must keep running.

## Previous use case

- [Use Case 19: Define SLOs, Error Budget, and Alert Rules](usecase-19/README.md)
