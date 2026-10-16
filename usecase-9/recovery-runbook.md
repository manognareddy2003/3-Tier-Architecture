# Use Case 9 - Backend Incident Recovery Runbook

## Purpose
Restore the Claims Management backend after an outage.

## 1. Detect the Incident
Check the backend health endpoint:

curl -i --max-time 5 http://localhost:5001/api/health

Expected healthy response: HTTP 200.

## 2. Check Container Status
docker compose ps

Identify stopped or unhealthy containers.

## 3. Investigate
docker compose logs --tail=100 backend

Review recent errors and application startup logs.

## 4. Recover the Backend
docker compose start backend

If a container is already running but its application is
unresponsive, investigate the logs before considering a restart.

## 5. Verify Recovery
curl -i http://localhost:5001/api/health

Expected:
HTTP 200
status: healthy

## 6. Prevent Future Incidents
- Keep Docker restart policy: unless-stopped.
- Maintain the database health dependency.
- Monitor the backend using Prometheus and Grafana.
- Capture logs and timestamps during incidents.
- Follow this runbook during future outages.

## Important
Docker restart policies do not reverse a deliberate
docker compose stop operation.
