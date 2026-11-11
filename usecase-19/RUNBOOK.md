# Claims list error rate runbook

## Alert meaning

`ClaimsListErrorRateHigh` fires when more than 5% of completed `GET /api/claims` requests return `5xx` over five minutes, at least 20 requests occur in that window, and the condition persists for two minutes. It is tied to the Claims list user journey. The lab SLO is 99.5% successful requests over a rolling 30-day window, with a 0.5% request error budget.

## First checks

1. Confirm the Prometheus backend target is UP and the alert expression has a nonzero denominator.
2. Compare the `5xx` count with all `GET /api/claims` requests in Prometheus. Check whether a deployment or database change matches the start time.
3. For the local Docker lab, check `docker compose ps` and `docker logs --tail 100 claims-backend`. For Kubernetes, check pod readiness and recent logs with `kubectl get pods -n [namespace]` and `kubectl logs -n [namespace] deployment/backend --since=15m`.
4. Check the Claims database workload and connectivity in the same environment. A `500` from this route can result from a database query or connection failure.
5. If the alert is firing but missing from Alertmanager, inspect the Prometheus Alertmanager target and Alertmanager silences. The local `lab-inspection` receiver intentionally sends no external notification. The prior Use Case 8 Grafana alert is separate.

## Mitigation and recovery

Restore the failed dependency or roll back the recent change using the project's normal procedure. For the local Docker lab, run `docker compose start database` and wait for the database to be healthy. For an isolated Kubernetes test, restore the database to its recorded replica count and wait for readiness. Send healthy requests to `GET /api/claims`, verify HTTP `200`, then confirm the error rate drops and the alert resolves. Do not scale or modify the shared `claims-dev` database for a demonstration.

## Escalation and record

- Lab owner: local operator running the Use Case 19 test
- Escalation: not configured in this local lab
- Incident record: [Use Case 19 test record](evidence/TEST_RECORD.md)

Record the start and end times, request counts, Prometheus alert state, Alertmanager state if applicable, root cause, mitigation, and any threshold adjustment. Do not commit tokens, database passwords, or private alert receiver URLs.
