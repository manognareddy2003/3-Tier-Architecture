# Use Case 8 — Observe, Alert, and Investigate the App

## Overview

In this use case, I implemented observability for a three-tier Claims Management application built using React, Flask, and PostgreSQL.

I used Prometheus to collect application metrics, Grafana to visualize health and performance, and Docker logs to investigate application activity.

I also configured an availability alert, simulated a backend failure, verified that monitoring detected the outage, and restored the application.

## Objectives

- Verify application health and metrics endpoints.
- Monitor backend availability, request traffic, HTTP errors, and latency.
- Configure Prometheus and Grafana.
- Investigate application logs.
- Create and test an availability alert.
- Simulate a backend outage and confirm recovery.
- Document the investigation and troubleshooting process.

## Prerequisites

- macOS and VS Code
- Docker Desktop
- Git and GitHub
- Python 3 and pip
- Three-tier Claims Management application
- Flask backend, React frontend, PostgreSQL database

## Tools Used

| Tool | Purpose |
|---|---|
| Prometheus | Metrics collection and PromQL |
| Grafana | Dashboards and alerting |
| Python Prometheus Client | Exposing backend metrics |
| Docker | Running application and monitoring containers |
| Docker Logs | Application log investigation |
| Git and GitHub | Source control |

## Implementation

### Step 1 — Health and Metrics

I verified the Flask health endpoint:

`curl -i http://localhost:5001/api/health`

The application returned HTTP 200 with a healthy status.

I instrumented the backend using `prometheus-client` and exposed a `/metrics` endpoint.

### Step 2 — Prometheus

I configured Prometheus to scrape:

`host.docker.internal:5001/metrics`

I verified that the `claims-backend` target was UP.

PromQL:

`up{job="claims-backend"}`

### Step 3 — Grafana Dashboard

I created the dashboard **Use Case 8 - Claims Management Observability** with four panels:

1. Claims Backend Availability
2. HTTP Request Traffic
3. HTTP 5xx Errors
4. P95 Response Latency

The dashboard was exported to `usecase-8/grafana/application-observability.json`.

### Step 4 — Log Investigation

I searched backend logs using:

`docker logs --tail 500 --timestamps claims-backend`

I saved the log evidence in the `usecase-8/evidence` directory.

### Step 5 — Availability Alert

I created the Grafana alert **Claims Backend Unavailable**.

Query: `up{job="claims-backend"}`

Condition: **IS BELOW 1**

The exported alert definition is stored in `usecase-8/grafana/backend-alert-rule.json`.

### Step 6 — Controlled Failure Test

I stopped the backend using:

`docker stop claims-backend`

Prometheus detected the target as DOWN, and Grafana changed the alert state to Firing.

I recovered the application using:

`docker start claims-backend`

The health endpoint returned HTTP 200, Prometheus returned to UP, and Grafana returned to Normal.

### Step 7 — Incident Investigation

I documented the first three investigation checks, backend logs, failure evidence, root cause, recovery, and prevention steps.

Report: `usecase-8/evidence/incident-investigation.md`

## Issues and Limitations

I encountered Docker configuration issues, Grafana query configuration difficulties, log-search filtering issues, and SMTP notification problems.

The SMTP configuration caused a Grafana restart loop. I restored the previously working Grafana container.

**Email notification delivery was not verified.** Structured request-ID log correlation was also not demonstrated.

## Project Structure

```text
usecase-8/
├── prometheus/
│   └── prometheus.yml
├── grafana/
│   ├── application-observability.json
│   └── backend-alert-rule.json
└── evidence/
    ├── backend-investigation.log
    ├── health-request-logs.txt
    └── incident-investigation.md
```

## Outcome

I successfully demonstrated application health monitoring, metrics collection, dashboard visualization, log investigation, alert firing, and recovery using Prometheus, Grafana, Docker, and Flask.

The implementation and evidence are maintained in the `usecase-8` Git branch.