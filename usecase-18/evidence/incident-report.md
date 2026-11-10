# Use Case 18 incident report: missing Claims backend log

## Summary

On 5 November 2026, a controlled collector destination failure made a known Claims backend request unsearchable in Loki. The application remained healthy and kept writing access logs. Restoring Alloy's Loki gateway URL recovered the previously missing line and allowed a new request to be searched. This was an isolated lab in Docker Desktop Kubernetes.

## Timeline and observations

Times below are UTC; Grafana displayed them in local IST.

| Time (UTC) | Event | Observation |
| --- | --- | --- |
| 12:44:05 | Baseline `UC18-BASELINE-20261105T124405Z` | HTTP 200; pod log present; Loki returned one stream/result. |
| 12:45 | Alloy destination changed to `uc18-loki-gateway-missing` | Broken config rendered and deployed; Alloy restarted. |
| 12:46:20 | `UC18-MISSING-20261105T124620Z` | HTTP 200 and pod log present; Loki returned `success` with zero results. |
| 12:46–12:48 | Collector checked | Alloy had opened the backend stream; `loki_write_batch_retries_total` reached 8 for the nonexistent gateway and sent entries were zero. |
| 12:48 | Correct gateway restored | Alloy release upgraded to revision 3 and restarted. |
| 12:49:20 | `UC18-RECOVERED-20261105T124920Z` | HTTP 200; Grafana Explore and Loki API returned its line. The previously missing line also appeared after replay. |

## Root cause and repair

The failure was a wrong `loki.write` endpoint in Alloy: `uc18-loki-gateway-missing.uc18-logging.svc.cluster.local`. The real gateway is `uc18-loki-gateway.uc18-logging.svc.cluster.local`. The request reached the app and its pod log. Alloy discovered and tailed that pod, but writes to the nonexistent destination retried. Loki therefore had no result until the collector was repaired.

The corrected [Alloy values](../alloy-values.yaml) point to the real gateway. The configuration also maps the backend image tag to the `version` label. After the rollout, the missing request was recovered from the pod log stream and a new request was ingested. The temporary [broken values](../alloy-values-broken.yaml) are retained only to make the exercise reproducible; they are not active.

## Evidence

- [App pod lines](app-pod-lines.txt): all three request IDs in Gunicorn access logs.
- [Baseline Loki response](baseline-loki.json): one result before failure.
- [Missing Loki response](missing-loki.json): zero results while the collector endpoint was wrong.
- [Alloy failure metrics](collector-failure-metrics.txt): retries for the nonexistent host and zero sent entries.
- [Recovered missing request](recovered-missing-loki.json): the formerly missing ID became searchable.
- [New request after repair](recovered-new-loki.json): labels include `service=claims-backend`, `environment=dev`, and `version=cors-fix-3`; line includes the request ID.
- [Logging pod status](logging-pods.txt): Alloy, Loki, gateway, and Grafana running after repair.
- [Grafana recovered query screenshot](01-grafana-recovered-query.png): Explore displayed one line for `UC18-RECOVERED-20261105T124920Z` on 10 November 2026.
- [Grafana label fields screenshot](02-grafana-label-fields.png): the result exposed `environment`, `namespace`, `pod`, `service`, and `version` fields.
- Grafana Explore was checked directly at `http://127.0.0.1:3001/explore`. Port 3000 was an unrelated Grafana instance with only Prometheus.

## Common mistake and prevention

Checking only the application pod log can falsely suggest the incident is ready for investigation. A log may exist at the source but be absent from the searchable destination. Use the same unique request ID at each boundary, compare the pod result with Loki, and inspect the collector's target and retry metrics. Also verify the Grafana instance and time range before concluding that Loki is empty.

## Interview answer

“I trace a unique request ID through app output, Kubernetes pod logs, the collector, and the log store. In this run the app and pod had the line, while Loki did not. Alloy had discovered the pod but its writer retried a nonexistent Loki gateway. I corrected the endpoint, restarted Alloy, and confirmed both the missing and a new request in Loki and Grafana with service, environment, version, and pod labels. That showed the failed boundary was collector to destination.”

## Outcome and limit

The logging pipeline was restored and the known missing request was recovered. This validates the controlled Docker Desktop lab. It does not measure production retention, alerting, or a multi-node Loki deployment.
