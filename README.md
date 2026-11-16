# Use Case 19: Define SLOs, Error Budget, and Alert Rules

## Objective

Measure whether users can read the Claims list through `GET /api/claims`, define a request success SLO, and alert when failed requests affect that journey. This use case builds on the existing Flask request metric, Prometheus, Grafana, and Alertmanager.

## Completed lab result

On **11 November 2026**, the isolated Docker Compose lab produced 30 healthy HTTP `200` responses, then 30 controlled HTTP `500` responses when the local database was stopped. The `ClaimsListErrorRateHigh` rule reached **Firing** in Prometheus. After the database restarted, the route returned `200` and the rule returned to **Inactive**. In a second controlled failure, Alertmanager received the firing alert and later its resolved update. Grafana displayed the five-minute Claims success SLI.

The test used the local Compose backend and database. It did not disrupt the Kubernetes `claims-dev` database. The lab receiver did not send external notifications.

## SLI, SLO, and error budget

| Item | Definition |
| --- | --- |
| User journey | Read the Claims list with `GET /api/claims` |
| Good event | Completed HTTP `200` response |
| Bad event | Completed HTTP `5xx` response |
| Measurement | `app_http_requests_total{method="GET",endpoint="/api/claims",status}` |
| SLI | `1 - (5xx requests / eligible requests)`; eligible responses are `200` or `5xx` |
| Proposed SLO | **99.5%** successful eligible requests over a rolling **30 days** |
| Request error budget | **0.5%**, or 500 failed requests per 100,000 eligible requests |

The 30-day target is a **proposal**, not a measured 30-day performance result. A window with no eligible requests is not evidence of 100% success. Timeouts and network failures that never reach Flask need an ingress or client metric to be included in a future SLI.

## User-impact alert

`ClaimsListErrorRateHigh` fires when more than **5%** of eligible Claims list requests fail over **5 minutes**, with at least **20** eligible requests, and that condition lasts **2 minutes**. It detects user-visible errors rather than relying only on CPU usage or pod restarts. The lab Alertmanager route uses the `lab-inspection` receiver and has no external notification integration.

## Files and evidence

| File | Purpose |
| --- | --- |
| [Use Case 19 guide](usecase-19/README.md) | Detailed setup, commands, PromQL, alert test, and verification |
| [Word guide](usecase-19/Use_Case_19_SLO_Guide.docx) | Shareable document version |
| [Test record](usecase-19/evidence/TEST_RECORD.md) | Baseline, controlled failure, firing alert, Alertmanager receipt, and recovery |
| [Firing alert JSON](usecase-19/evidence/alert-fired.json) | Saved Prometheus alert evidence |
| [Alert rule](usecase-19/slo-alerts.yml) | `ClaimsListErrorRateHigh` Prometheus rule |
| [Prometheus configuration](usecase-19/prometheus.yml) | Scrape and Alertmanager configuration used in the lab |
| [Alertmanager configuration](usecase-19/alertmanager.yml) | Local inspection route and receiver |
| [Grafana dashboard export](usecase-19/grafana/claims-slo-dashboard.json) | Claims success SLI panel |
| [Runbook](usecase-19/RUNBOOK.md) | First checks, mitigation, recovery, and escalation notes |

The local test verified alert firing, routing to Alertmanager, recovery, and the five-minute Grafana SLI. It did not establish a full 30-day SLO history or external notification delivery.

## Previous use case

- [Use Case 18: Troubleshoot Logging Pipeline Failure](usecase-18/README.md)
