# Use Case 8 — Incident Investigation

## Incident
Claims backend was intentionally stopped during a controlled local test.

## First Three Checks
1. Check Grafana availability, traffic, errors, and latency panels.
2. Query Prometheus for backend availability.
3. Inspect backend logs and Docker container status.

## Investigation
- Application health before failure: HTTP 200, healthy.
- Prometheus target during failure: DOWN.
- Prometheus error: Connection refused at /metrics.
- Grafana alert during failure: Firing — Claims Backend Unavailable.
- Log evidence: backend-investigation.log and health-request-logs.txt.
- Notification delivery: Not verified due to SMTP configuration issue.

## Prometheus Query
up{job="claims-backend"}

## Log Search
docker logs --tail 500 --timestamps claims-backend 2>&1 | grep -F '/api/health'

## Recovery
- Action: Restarted claims-backend container.
- Application health after recovery: HTTP 200, healthy.
- Prometheus after recovery: UP — verified.
- Grafana after recovery: Normal — verified.

## Root Cause
The backend container was intentionally stopped to simulate an outage.

## Prevention
Maintain health checks, Prometheus metrics, Grafana dashboards,
searchable application logs, and actionable availability alerts.

## Limitations
Email notifications were not verified because SMTP configuration failed.
Structured log correlation fields were not demonstrated.
