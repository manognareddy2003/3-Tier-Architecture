# Use Case 19 test record

## Environment and result

Test date: **11 November 2026 (Asia/Kolkata)**. The controlled test used the local Docker Compose `claims-backend` and `claims-database` containers. It did not alter the Kubernetes `claims-dev` database.

| Item | Observed value |
|---|---|
| Backend | `claims-backend`, rebuilt from `backend/app.py` after changing the database host to read `DB_HOST=database` from Docker Compose |
| Prometheus | `usecase8-prometheus`, image `prom/prometheus:v3.7.0`, scraping `host.docker.internal:5001/metrics`; target was **UP (1/1)** |
| Rule | `ClaimsListErrorRateHigh` loaded from `/etc/prometheus/slo-alerts.yml`; `promtool check config` passed and found one rule |
| Healthy baseline | 30 `GET /api/claims` requests returned HTTP `200` |
| Failure injection | `docker compose stop database`; the Compose database volume was retained |
| User impact | 30 `GET /api/claims` requests returned HTTP `500` |
| Alert | Prometheus recorded `ALERTS{alertname="ClaimsListErrorRateHigh",alertstate="firing"}=1`; see [alert-fired.json](alert-fired.json) |
| Recovery | The command's exit trap ran `docker compose start database`; a later `GET /api/claims` returned HTTP `200` |
| Resolved state | The Prometheus Alerts page showed the rule **Inactive** after recovery |
| Alertmanager | No Alertmanager routing is present in this lab's Prometheus configuration; notification delivery was not tested |
| Threshold tuning | None. The existing threshold (>5% bad requests, at least 20 requests in 5 minutes, sustained for 2 minutes) fired during the controlled failure |

The firing evidence query was captured at **15:15:49 IST**. It proves the alert fired within the preceding hour; it does not establish the exact first firing time. Exact first `500`, Pending, Firing, and resolution timestamps were not captured. The terminal screenshots in the chat show the baseline, failure count, database restart, and recovered `200`; add exported copies here if those are required for review.

## SLI and error budget

The lab's user journey is `GET /api/claims`. A `200` response is good; a `5xx` response is bad. The request success SLI is `1 - bad / eligible`, where eligible responses are `200` or `5xx`. The proposed SLO is **99.5% success over a rolling 30 days**, leaving a **0.5% request error budget** (500 failed requests per 100,000 eligible requests). This is a proposed target, not a measured 30-day result.

```promql
1 - (
  sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"5.."}[30d]))
  /
  clamp_min(sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"200|5.."}[30d])), 1)
)
```

The alert evaluates the corresponding five-minute bad-request fraction from [slo-alerts.yml](../slo-alerts.yml).

## Conclusion

The rule detected user-visible Claims list failures and returned to Inactive after the local database recovered. The Docker backend initially returned `500` because it connected to `localhost` inside its container; rebuilding it with the Compose database host restored the healthy baseline. The lab has no Alertmanager notification route, and a full 30-day SLO measurement is not available from this short test.
