# Use Case 9 — Simulate an Incident and Recover

## Overview

In this use case, I simulated a controlled production-style incident in a three-tier Claims Management application built using React, Python Flask, and PostgreSQL.

I intentionally stopped the backend Docker container, investigated the service outage, restored the backend, and verified application recovery.

I also documented the incident timeline, root cause analysis (RCA), and recovery procedures.

## Objectives

- Simulate a safe backend application outage.
- Detect application unavailability.
- Investigate Docker container status and application logs.
- Recover the backend service.
- Verify application health after recovery.
- Document incident timeline and root cause.
- Create a recovery runbook to support future incidents.

## Prerequisites

- VS Code and Terminal
- Docker Desktop and Docker Compose
- Python Flask backend
- React frontend
- PostgreSQL database
- Prometheus and Grafana (optional monitoring)
- Existing 3-Tier Architecture project

## Application Architecture

The application contains three services:

| Component | Technology | Port |
|-----------|------------|------|
| Frontend | React | 5173 |
| Backend | Python Flask | 5001 |
| Database | PostgreSQL | 5432 |

Docker Compose manages the application services.

## Implementation

### Step 1 — Verify Application Status

Checked running Docker containers:

```bash
docker compose ps
```

Identified the backend health endpoint:

```bash
grep -nE '@app.route|@.*route' backend/app.py
```

Correct health endpoint:

```text
http://localhost:5001/api/health
```

### Step 2 — Simulate an Incident

Stopped the backend container intentionally:

```bash
docker compose stop backend
```

The claims-backend container stopped successfully.

### Step 3 — Detect and Investigate

Tested the backend health endpoint:

```bash
curl -i --max-time 5 http://localhost:5001/api/health
```

Observed:

```text
curl: (7) Failed to connect to localhost port 5001
```

This confirmed that the backend was unavailable.

### Step 4 — Recover the Application

Restarted the backend:

```bash
docker compose start backend
```

Docker reported that the claims-backend container started successfully.

### Step 5 — Verify Recovery

Executed:

```bash
curl -i http://localhost:5001/api/health
docker compose ps
docker compose logs --tail=30 backend
```

Observed:

```text
HTTP/1.1 200 OK

{
  "service": "claims-backend",
  "status": "healthy"
}
```

The backend, database, and frontend containers were running.

### Step 6 — Root Cause Analysis

**Incident:** Backend application unavailable.

**Root cause:** Intentional shutdown of the backend container during the controlled simulation.

**Impact:** Requests to the backend could not connect while the container was stopped.

**Resolution:** Restarted the backend container using Docker Compose.

**Verification:** Received HTTP 200 from the health endpoint.

An earlier HTTP 500 response from `/api/claims` was also observed in logs, but it was not established as part of this simulated outage.

### Step 7 — Prevention and Runbook

Reviewed the Docker Compose configuration and verified that the backend already uses:

```yaml
restart: unless-stopped
```

The backend also depends on the PostgreSQL database health status.

Created a recovery runbook covering incident detection, investigation, recovery, and verification.

A deliberate `docker compose stop` is not automatically reversed by the restart policy.

## Evidence

Incident evidence and recovery logs are stored in:

`usecase-9/evidence/`

Files include:

- `incident-timeline.md`
- `backend-recovery-logs.txt`
- `health-after-recovery.txt`
- `recovery-status.txt`

## Documentation

- [Incident Report](usecase-9/incident-report.md)
- [Incident Timeline](usecase-9/evidence/incident-timeline.md)
- [Recovery Runbook](usecase-9/recovery-runbook.md)

## Issues and Resolutions

| Issue | Resolution |
|-------|------------|
| Port 8000 connection refused | Identified the actual backend port, 5001 |
| `/health` returned HTTP 404 | Found the correct endpoint, `/api/health` |
| Backend connection refused during simulation | Restarted the backend container |
| Recovery needed verification | Confirmed HTTP 200 and healthy JSON response |

## Outcome

Successfully simulated a controlled backend outage and recovered the Claims Management application.

Confirmed that the backend health endpoint returned HTTP 200 after recovery.

Documented the incident, root cause analysis, recovery steps, and prevention recommendations.

**Note:** Automated recovery and Grafana alert firing were not demonstrated as part of this exercise.
