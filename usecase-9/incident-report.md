# Use Case 9 — Simulate an Incident and Recover

## Incident Summary
A controlled backend outage was simulated in the local
3-Tier Architecture training environment.

## Environment
- Backend: Python Flask
- Database: PostgreSQL
- Frontend: React
- Orchestration: Docker Compose
- Observability: Prometheus and Grafana

## Incident Timeline
1. Identified the claims-backend Docker service.
2. Stopped the backend using docker compose stop backend.
3. Restarted it using docker compose start backend.
4. Verified the health endpoint.
5. Reviewed container status and application logs.

## Root Cause
The simulated outage was caused by intentionally stopping
the backend Docker container during a training exercise.

## Recovery
Command: docker compose start backend

## Verification
Endpoint: http://localhost:5001/api/health
Result: Healthy
Container status: Backend, database, and frontend running.

## Limitations
The failed health check during the stopped-container
interval was not captured.
An earlier HTTP 500 on /api/claims requires separate
investigation; its cause is not established.

## Prevention
Proposed preventive measures:
- Add automated health checks.
- Configure appropriate restart policies.
- Monitor backend availability.
- Maintain an incident recovery runbook.
