# Use Case 18 Detailed Execution Report

## Purpose and completed result

I traced a known Claims backend request through application logs, Kubernetes, Grafana Alloy, and Loki. I then introduced one controlled collector failure, proved where the log stopped, repaired the destination, and confirmed the missing log was searchable again. The application stayed healthy throughout the failure test.

The lab ran on Docker Desktop Kubernetes in `claims-dev` and `uc18-logging`. The failure and repair were performed on **5 November 2026**. I reopened Grafana on **10 November 2026** and captured the final screenshots below. No troubleshooting steps remain.

| Item | Value |
| --- | --- |
| Application | Claims backend, `deployment/backend` in `claims-dev` |
| Log source | Gunicorn access logs on container stdout |
| Collector | Grafana Alloy `1.15.0` chart, app `v1.21.3` |
| Destination | Grafana Loki `21.0.0` chart, app `3.7.9` |
| Visual search | Grafana `14.3.1` chart, app `13.3.0`, Explore with Loki data source |
| Final condition | Baseline, formerly missing, and new requests searchable |

## Logging path

```text
Claims backend request
  -> Gunicorn access log on stdout
  -> Kubernetes pod log API
  -> Alloy discovery and log source
  -> Alloy loki.write
  -> Loki gateway and Loki storage
  -> Grafana Explore query
```

Alloy selected only `backend-*` pods in `claims-dev`. It attached `namespace`, `pod`, `container`, `service=claims-backend`, `environment=dev`, and `version=cors-fix-3` to the logs. The request ID remained in the log line, where it could be searched without creating a high-cardinality label.

## Setup performed before the failure test

### Confirm the existing application

The Claims application was already running in Kubernetes. I checked its backend deployment and service:

```bash
kubectl config current-context
kubectl get pods -n claims-dev
kubectl get deployments,services -n claims-dev
```

The backend was `1/1 Running`, and `service/backend` exposed port `5000`. Gunicorn initially wrote startup messages but did not provide a useful request access line. I enabled access logging and waited for the rollout:

```bash
kubectl set env deployment/backend -n claims-dev GUNICORN_CMD_ARGS='--access-logfile -'
kubectl rollout status deployment/backend -n claims-dev --timeout=120s
```

This setting made a health request visible in `kubectl logs` with its request ID and HTTP status.

### Install and check Loki

I used the values in `loki-values.yaml` for a single-binary local deployment with a `2Gi` persistent volume on the `standard` storage class. The first Helm render failed because the chart required Loki Canary for its test. Adding `test.enabled: false` to the values file resolved that validation error. I rendered the chart, installed it, and checked its pods and volume:

```bash
helm repo add grafana-community https://grafana-community.github.io/helm-charts
helm repo update
helm template uc18-loki grafana-community/loki --version 21.0.0 \
  -n uc18-logging -f usecase-18/loki-values.yaml > /tmp/uc18-loki-rendered.yaml
helm upgrade --install uc18-loki grafana-community/loki --version 21.0.0 \
  -n uc18-logging --create-namespace -f usecase-18/loki-values.yaml \
  --wait --timeout 10m
kubectl get pods,services,pvc -n uc18-logging
```

`uc18-loki-0` and `uc18-loki-gateway` reached `Running`, and the Loki volume was `Bound`. I forwarded the Loki service to inspect its readiness endpoint:

```bash
kubectl port-forward -n uc18-logging service/uc18-loki 3102:3100
curl -fsS http://127.0.0.1:3102/ready
```

The endpoint returned `ready`. This proved Loki was healthy; it did not yet prove the Claims logs were arriving.

### Install Alloy and Grafana

I configured Alloy in `alloy-values.yaml` to discover the Claims backend pod through the Kubernetes API and push logs to the Loki gateway. One Alloy `Deployment` replica avoids duplicate collection from several nodes. I rendered and installed the chart:

```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update
helm template uc18-alloy grafana/alloy --version 1.15.0 \
  -n uc18-logging -f usecase-18/alloy-values.yaml > /tmp/uc18-alloy-rendered.yaml
helm upgrade --install uc18-alloy grafana/alloy --version 1.15.0 \
  -n uc18-logging -f usecase-18/alloy-values.yaml --wait --timeout 10m
kubectl get pods -n uc18-logging
```

Alloy reached `2/2 Running`. Its log showed that it opened the `claims-dev/backend` stream. I then installed Grafana with `grafana-values.yaml`, which provisions Loki as its data source:

```bash
helm upgrade --install uc18-grafana grafana-community/grafana --version 14.3.1 \
  -n uc18-logging -f usecase-18/grafana-values.yaml --wait --timeout 10m
kubectl get pods -n uc18-logging
kubectl port-forward -n uc18-logging service/uc18-grafana 3001:80
```

Grafana opened at `http://127.0.0.1:3001/explore`. I used the generated `admin` password stored in the Kubernetes Secret. The password is not included in this report. Port `3000` showed a different Grafana instance with Prometheus, so I used port `3001` for this lab.

## Seven troubleshooting steps completed

### Step 1 Generate a known request

I forwarded the backend service in a separate terminal and sent a request with a unique ID:

```bash
kubectl port-forward -n claims-dev service/backend 15003:5000
UC18_BASELINE_ID="UC18-BASELINE-$(date -u +%Y%m%dT%H%M%SZ)"
curl -i -G --data-urlencode "request_id=$UC18_BASELINE_ID" \
  http://127.0.0.1:15003/api/health
```

The actual ID was `UC18-BASELINE-20261105T124405Z`. The application returned HTTP `200` with `{"service":"claims-backend","status":"healthy"}`.

### Step 2 Confirm the app log at pod level

```bash
kubectl logs -n claims-dev deployment/backend --since=10m --timestamps \
  | grep -F 'UC18-BASELINE-20261105T124405Z'
```

The pod log contained the health request, HTTP `200`, and the exact ID. This established that the application and Kubernetes logging boundary worked. The [saved pod log lines](evidence/app-pod-lines.txt) include the baseline, missing, and post-repair requests.

### Step 3 Search the destination before breaking it

I searched Loki for the baseline ID using the same `service` and `namespace` labels:

```bash
curl -fsS -G \
  --data-urlencode 'query={namespace="claims-dev",service="claims-backend"} |= "UC18-BASELINE-20261105T124405Z"' \
  --data-urlencode 'since=30m' \
  http://127.0.0.1:3102/loki/api/v1/query_range
```

Loki returned `status=success` with **one result**. This was the control result: before the failure, the known log could be found at the destination. The exact response is saved as [baseline Loki evidence](evidence/baseline-loki.json).

### Step 4 Break one safe part of the pipeline

I changed only Alloy's Loki push destination in the test-only `alloy-values-broken.yaml` file. It used the nonexistent host `uc18-loki-gateway-missing.uc18-logging.svc.cluster.local`. The Claims app and Loki were not changed. I applied it and restarted Alloy so the broken config was active:

```bash
helm upgrade uc18-alloy grafana/alloy --version 1.15.0 \
  -n uc18-logging -f usecase-18/alloy-values-broken.yaml \
  --wait --timeout 5m
kubectl rollout restart deployment/uc18-alloy -n uc18-logging
kubectl rollout status deployment/uc18-alloy -n uc18-logging --timeout=120s
```

While that config was active, I sent another health request. Its ID was `UC18-MISSING-20261105T124620Z`, and the application still returned HTTP `200`.

### Step 5 Find where the missing log stopped

The pod log contained the missing request, but this Loki search returned `status=success` with **zero results**:

```bash
kubectl logs -n claims-dev deployment/backend --since=10m --timestamps \
  | grep -F 'UC18-MISSING-20261105T124620Z'
curl -fsS -G \
  --data-urlencode 'query={namespace="claims-dev",service="claims-backend"} |= "UC18-MISSING-20261105T124620Z"' \
  --data-urlencode 'since=30m' \
  http://127.0.0.1:3102/loki/api/v1/query_range
```

I then inspected the collector writer metric through a temporary Alloy port forward:

```bash
kubectl port-forward -n uc18-logging deployment/uc18-alloy 12346:12345
curl -fsS http://127.0.0.1:12346/metrics \
  | grep '^loki_write_batch_retries_total'
```

`loki_write_batch_retries_total` reached **8** for the nonexistent gateway, while sent entries for that host were **0**. The [empty Loki response](evidence/missing-loki.json) and [collector metrics](evidence/collector-failure-metrics.txt) locate the failed boundary at **Alloy to Loki gateway**.

### Step 6 Repair the pipeline and search again

I restored the correct gateway URL in `alloy-values.yaml` and added a `version` label derived from the backend container image tag. Then I upgraded and restarted Alloy:

```bash
helm template uc18-alloy grafana/alloy --version 1.15.0 \
  -n uc18-logging -f usecase-18/alloy-values.yaml > /tmp/uc18-alloy-repaired.yaml
helm upgrade uc18-alloy grafana/alloy --version 1.15.0 \
  -n uc18-logging -f usecase-18/alloy-values.yaml \
  --wait --timeout 5m
kubectl rollout restart deployment/uc18-alloy -n uc18-logging
kubectl rollout status deployment/uc18-alloy -n uc18-logging --timeout=120s
```

After repair, the previously missing ID returned **one result** in Loki. I also generated `UC18-RECOVERED-20261105T124920Z`; it returned HTTP `200` and **one Loki result**. Both recovered streams had `service=claims-backend`, `environment=dev`, and `version=cors-fix-3`. The request IDs appeared in their log lines. The exact responses are [recovered missing request](evidence/recovered-missing-loki.json) and [new request after repair](evidence/recovered-new-loki.json).

### Step 7 Save proof and verify in Grafana

I saved pod log lines, four Loki query responses, Alloy retry metrics, corrected configuration, and the final logging pod status. On 10 November, I reopened Grafana, selected the Loki data source, set the time range to **Last 7 days**, and ran:

```logql
{namespace="claims-dev",service="claims-backend"} |= "UC18-RECOVERED-20261105T124920Z"
```

Grafana displayed **one line**. The highlighted request ID and HTTP `200` are visible in the first screenshot. The second screenshot shows the available `environment`, `namespace`, `pod`, `service`, and `version` fields. The five-day gap explains why **Last 1 hour** initially showed no historical result.

## Outcome and lesson

The missing log was in the application pod but absent from Loki while Alloy pointed to a nonexistent gateway. The collector retry counter identified the failed boundary. Restoring the gateway recovered the old line and delivered a new line. The pipeline was healthy after repair, and the evidence was saved for review.

The main troubleshooting lesson is to follow **one unique request ID** across every boundary. A line in `kubectl logs` proves the app emitted it; it does not prove the destination indexed it. Compare the pod result with Loki, then inspect collector targets, config, and retry metrics. In Grafana, verify the correct instance, data source, and time range before concluding the log is missing.

## Evidence files

| File | What it proves |
| --- | --- |
| `evidence/app-pod-lines.txt` | All three IDs appeared in backend pod logs |
| `evidence/baseline-loki.json` | Baseline searchable before failure |
| `evidence/missing-loki.json` | Failure-time query returned zero results |
| `evidence/collector-failure-metrics.txt` | Alloy retried the bad gateway |
| `evidence/recovered-missing-loki.json` | Previously missing log recovered |
| `evidence/recovered-new-loki.json` | New log delivered with useful labels |
| `evidence/logging-pods.txt` | Logging pods were healthy after repair |
| `evidence/01-grafana-recovered-query.png` | Visual query and matching log line |
| `evidence/02-grafana-label-fields.png` | Visual list of fields available on the log |
| `evidence/03-original-usecase-brief.png` through `evidence/13-loki-datasource-values.png` | Earlier screenshots from the setup and investigation |

This lab validates the local Docker Desktop Kubernetes logging path. It does not establish production retention, alerting, or multi-node Loki behavior.

## Visual evidence

### Original lab brief

![Original Use Case 18 brief](evidence/03-original-usecase-brief.png)

*Screenshot 1. The supplied brief defines the seven-step missing-log investigation and proof required.*

### Backend request and access logging

![Backend health request returning HTTP 200](evidence/04-backend-health-request.png)

*Screenshot 2. The Claims backend health endpoint returned HTTP 200 and a healthy response with a unique request ID.*

![Gunicorn access logging rollout completed](evidence/05-access-log-rollout.png)

*Screenshot 3. The backend rollout completed after enabling Gunicorn access logging.*

![Kubernetes backend pod log containing a request ID](evidence/06-pod-request-log.png)

*Screenshot 4. The Kubernetes pod log contained a health request with its request ID and HTTP 200.*

### Logging platform setup

![Kubernetes context and Claims pods](evidence/07-kubernetes-context-pods.png)

*Screenshot 5. The docker-desktop context and running Claims pods were confirmed before installing the logging tools.*

![Helm Loki Canary validation error](evidence/08-loki-canary-validation.png)

*Screenshot 6. The first Loki template render reported a Canary test validation error, which was resolved in the values file.*

![Loki pods running and persistent volume bound](evidence/09-loki-running-pvc-bound.png)

*Screenshot 7. Loki and its gateway were Running, and the persistent volume claim was Bound.*

![Alloy pod running](evidence/10-alloy-running.png)

*Screenshot 8. Grafana Alloy reached 2/2 Running alongside Loki.*

![Grafana pod running](evidence/11-grafana-running.png)

*Screenshot 9. The Grafana pod reached 1/1 Running in the logging namespace.*

![Grafana welcome dashboard](evidence/12-grafana-dashboard.png)

*Screenshot 10. The dedicated Grafana dashboard opened successfully.*

![Grafana Helm values provisioning Loki](evidence/13-loki-datasource-values.png)

*Screenshot 11. The Grafana Helm values provisioned Loki as a data source.*

### Final recovered search on 10 November

### Recovered query

![Grafana Explore query returning one recovered log line](evidence/01-grafana-recovered-query.png)

*Screenshot 12. The recovered request ID appears in a Grafana Loki log result.*

### Log fields

![Grafana Explore showing available log fields](evidence/02-grafana-label-fields.png)

*Screenshot 13. Grafana lists the environment, namespace, pod, service, and version fields for the result.*
