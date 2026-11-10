# Use Case 18: Troubleshoot Logging Pipeline Failure

## Objective and result

Recover a known Claims backend log that disappears between the application pod and the searchable destination. This exercise uses the existing Kubernetes Claims backend, Grafana Alloy as the collector, and Grafana Loki as the log store. The controlled failure changes only Alloy's destination URL in the isolated `uc18-logging` namespace. The backend stays available.

**Result on 5 November 2026:** completed. A baseline request appeared in the backend pod log and Loki. During the broken collector configuration, a second request appeared in the pod log but returned zero Loki results. After restoring the destination, that previously missing request and a new request were both searchable. See [incident report](usecase-18/evidence/incident-report.md).

For the complete execution record, commands, results, and Grafana screenshots, see the [detailed Markdown report](usecase-18/FINAL_REPORT.md) or [Word report](usecase-18/Use_Case_18_Detailed_Report.docx).

## Pipeline and scope

```text
Claims backend (claims-dev/backend, Gunicorn stdout)
  -> Kubernetes Pod log API
  -> Grafana Alloy (uc18-logging/uc18-alloy)
  -> Loki gateway (uc18-logging/uc18-loki-gateway)
  -> Loki storage
  -> Grafana Explore (uc18-logging/uc18-grafana)
```

The collector keeps only pods named `backend-*` in `claims-dev`. It attaches `namespace`, `pod`, `container`, `service=claims-backend`, `environment=dev`, and `version` (from the backend image tag). The unique request ID stays in the Gunicorn access-log line, so it can be searched without making every ID an indexed label.

Configuration files: [Loki](usecase-18/loki-values.yaml), [Alloy repaired](usecase-18/alloy-values.yaml), [Alloy failure test](usecase-18/alloy-values-broken.yaml), and [Grafana](usecase-18/grafana-values.yaml). The broken file is **for a controlled test only**; the running release must use `alloy-values.yaml`.

## Prerequisites and access

- Docker Desktop Kubernetes context `docker-desktop`, `kubectl`, Helm, and `curl`.
- `claims-dev` namespace with `deployment/backend` and `service/backend` on port 5000.
- Gunicorn access logging enabled on the backend: `GUNICORN_CMD_ARGS='--access-logfile -'`.
- Helm repositories `grafana-community` and `grafana` installed. Chart versions used here: Loki `21.0.0`, Alloy `1.15.0`, Grafana `14.3.1`.

Check the existing installation:

```bash
kubectl get pods -n claims-dev
kubectl get pods,services,pvc -n uc18-logging
helm list -n uc18-logging
```

If installing from scratch, use the three values files and the pinned charts:

```bash
helm repo add grafana-community https://grafana-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
helm upgrade --install uc18-loki grafana-community/loki --version 21.0.0 -n uc18-logging --create-namespace -f usecase-18/loki-values.yaml --wait --timeout 10m
helm upgrade --install uc18-alloy grafana/alloy --version 1.15.0 -n uc18-logging -f usecase-18/alloy-values.yaml --wait --timeout 10m
helm upgrade --install uc18-grafana grafana-community/grafana --version 14.3.1 -n uc18-logging -f usecase-18/grafana-values.yaml --wait --timeout 10m
```

Run each port forward in its own terminal and leave it running:

```bash
kubectl port-forward -n claims-dev service/backend 15003:5000
kubectl port-forward -n uc18-logging service/uc18-loki 3102:3100
kubectl port-forward -n uc18-logging service/uc18-grafana 3001:80
```

Open `http://127.0.0.1:3001/explore` for the **Use Case 18 Grafana**. Another Grafana may already occupy port 3000. Sign in as `admin`; on macOS, copy the generated password without displaying it:

```bash
kubectl get secret uc18-grafana -n uc18-logging -o jsonpath='{.data.admin-password}' | base64 -D | pbcopy
```

`http://127.0.0.1:3102/ready` confirms Loki health; it is not the log viewer.

## Seven troubleshooting steps

### 1. Generate a known application log

With the backend port forward active, send a health request with a unique marker. `request_id` is a query parameter intentionally included in the Gunicorn access log.

```bash
UC18_ID="UC18-BASELINE-$(date -u +%Y%m%dT%H%M%SZ)"
curl -i -G --data-urlencode "request_id=$UC18_ID" http://127.0.0.1:15003/api/health
printf 'Request ID: %s\n' "$UC18_ID"
```

Expected: HTTP `200` and `{"service":"claims-backend","status":"healthy"}`.

### 2. Confirm Kubernetes can see the log at pod level

```bash
kubectl logs -n claims-dev deployment/backend --since=10m --timestamps | grep -F "$UC18_ID"
```

Expected: one access-log line containing the request ID. If it is absent, fix app log generation or Gunicorn access logging before checking the collector.

### 3. Search the destination

In Grafana Explore, select the provisioned **Loki** source, switch the editor to **Code**, set the time range to cover the request, and run:

```logql
{namespace="claims-dev",service="claims-backend"} |= "UC18-BASELINE-<your timestamp>"
```

The same search through Loki's API is useful for saving machine-readable evidence:

```bash
curl -G --data-urlencode "query={namespace=\"claims-dev\",service=\"claims-backend\"} |= \"$UC18_ID\"" --data-urlencode 'since=30m' http://127.0.0.1:3102/loki/api/v1/query_range
```

Expected: one result. Inspect its `service`, `environment`, `version`, `namespace`, `pod`, and `container` labels and the request ID in the line. The exact baseline ID in this run was `UC18-BASELINE-20261105T124405Z`.

### 4. Break one safe pipeline part

Apply the test-only file, which points Alloy at the nonexistent service `uc18-loki-gateway-missing`:

```bash
helm upgrade uc18-alloy grafana/alloy --version 1.15.0 -n uc18-logging -f usecase-18/alloy-values-broken.yaml --wait --timeout 5m
kubectl rollout restart deployment/uc18-alloy -n uc18-logging
kubectl rollout status deployment/uc18-alloy -n uc18-logging --timeout=120s
```

Generate a different request ID and verify it in the pod log as in steps 1 and 2. This run used `UC18-MISSING-20261105T124620Z`.

### 5. Locate where the log stopped

Search Loki for the missing ID with the same LogQL selector. During the test it returned **zero results**, while `kubectl logs` showed the access-log line. Check Alloy's writer retry metric:

```bash
kubectl port-forward -n uc18-logging deployment/uc18-alloy 12346:12345
```

In another terminal:

```bash
curl -fsS http://127.0.0.1:12346/metrics | grep '^loki_write_batch_retries_total'
kubectl get service uc18-loki-gateway-missing -n uc18-logging
```

The retry metric increased for the nonexistent host; the service lookup fails. Therefore the boundary is **Alloy -> Loki gateway**, not app -> Kubernetes or Kubernetes -> Alloy. See [saved failure evidence](usecase-18/evidence/collector-failure-metrics.txt) and [empty Loki result](usecase-18/evidence/missing-loki.json).

### 6. Repair and rerun the search

Restore the correct destination with `alloy-values.yaml`. Restart the collector to force the configuration and replay the pod log stream. Generate a new `UC18-RECOVERED-*` request, then search for both the missing and recovered IDs.

```bash
helm upgrade uc18-alloy grafana/alloy --version 1.15.0 -n uc18-logging -f usecase-18/alloy-values.yaml --wait --timeout 5m
kubectl rollout restart deployment/uc18-alloy -n uc18-logging
kubectl rollout status deployment/uc18-alloy -n uc18-logging --timeout=120s
```

This run recovered the prior missing ID and found `UC18-RECOVERED-20261105T124920Z`. Both results included `service=claims-backend`, `environment=dev`, and `version=cors-fix-3`.

### 7. Save proof and explain the outcome

Save the pod log lines, Loki query responses, collector retry metric, corrected config, running pod status, and a Grafana Explore screenshot of the recovered query. The [Grafana query screenshot](usecase-18/evidence/01-grafana-recovered-query.png), [label fields screenshot](usecase-18/evidence/02-grafana-label-fields.png), other evidence files, and [incident report](usecase-18/evidence/incident-report.md) in the `usecase-18` folder record the observed run. In Grafana, the useful final query is:

```logql
{namespace="claims-dev",service="claims-backend",environment="dev",version="cors-fix-3"} |= "UC18-RECOVERED-20261105T124920Z"
```

The screenshots were captured on 10 November 2026 after restarting Docker Desktop Kubernetes. They show one recovered log line and the available label fields. Take a new screenshot with the query, result line, and labels visible if this lab is repeated. The Explore page is the visual proof; the JSON files are the exact query responses from the original run.

## Visual proof

![Grafana Loki query showing the recovered request log](usecase-18/evidence/01-grafana-recovered-query.png)

The [detailed report](usecase-18/FINAL_REPORT.md) includes all 13 screenshots, from the original lab brief through the final recovered search.

## Troubleshooting shortcuts

| Symptom | Check | Likely boundary |
| --- | --- | --- |
| No line in `kubectl logs` | Request reached the app; Gunicorn access logging is enabled | App -> pod log |
| Line in pod, Alloy has no target | Alloy discovery rule and `claims-dev` namespace | Pod -> collector |
| Alloy retries and Loki has zero results | `loki.write` URL and gateway Service | Collector -> Loki |
| Loki API finds line but Grafana does not | Correct Grafana port, Loki data source, time range, and labels | Query/UI |

The screenshot requirement for this use case is a Grafana Explore result, not the Loki `/ready` page. Helm is a package manager and has no separate web UI.

## Previous use case

- [Use Case 17: Build Backup and Restore Evidence](usecase-17/README.md)
