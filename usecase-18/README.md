# Use Case 18: Troubleshoot Logging Pipeline Failure

## Goal

Recover a missing application log before an incident investigation needs it. This lab follows one `checkout-api` request through the app, Logstash, and Elasticsearch. A deliberately wrong destination index makes the log appear missing; the learner finds the boundary and repairs it.

## What runs locally

| Component | Role | Check |
| --- | --- | --- |
| `app` | Emits a structured JSON log to stdout and `/logs/app.log` | `docker compose logs app` |
| `logstash` | Reads the shared log file, parses JSON, and sends events to Elasticsearch | `docker compose logs logstash` |
| `elasticsearch` | Stores searchable logs | `python3 scripts/search.py ...` |

Docker Desktop, Docker Compose, and Python 3 are required. Allow roughly 2 GB of free memory for the Elastic containers. The HTTP services bind to `127.0.0.1`; this is a local learning environment with Elasticsearch security disabled.

## Start the lab

From this folder:

```bash
docker compose up -d --build
docker compose ps
curl -fsS http://127.0.0.1:8000/health
curl -fsS http://127.0.0.1:9200/_cluster/health
```

Wait for `elasticsearch` to be healthy and `logstash` to be running. The first image pull may take several minutes.

## Seven steps, one at a time

Keep these commands in the same terminal. Give every run a new suffix so old Elasticsearch documents cannot be mistaken for new evidence.

### 1. Generate a known app log

```bash
UC18_RUN_ID=$(date +%s)
curl -fsS "http://127.0.0.1:8000/emit?request_id=UC18-BASELINE-${UC18_RUN_ID}"
```

Record the service (`checkout-api`), environment (`lab`), version (`1.0.0`), and generated request ID. **Remaining after this step: 6.**

### 2. Confirm the log exists at the source

```bash
docker compose logs app --tail=30
docker compose exec app tail -n 5 /logs/app.log
```

Both outputs should contain `UC18-BASELINE-${UC18_RUN_ID}`. This proves the app emitted the event and the collector's input file contains it. **Remaining: 5.**

### 3. Search the normal destination

```bash
python3 scripts/search.py logs-checkout-api "UC18-BASELINE-${UC18_RUN_ID}" --wait 60
```

The result should show `service`, `environment`, `version`, `request_id`, and `message_text`. Elasticsearch uses a backing index named `.ds-logs-checkout-api-...` for the `logs-checkout-api` data stream. **Remaining: 4.**

### 4. Introduce a safe destination fault

Change only Logstash's target index and then emit a **new** event:

```bash
TARGET_INDEX=logs-wrong-target docker compose up -d --force-recreate logstash
docker compose logs logstash --tail=30
curl -fsS "http://127.0.0.1:8000/emit?request_id=UC18-MISSING-${UC18_RUN_ID}"
python3 scripts/search.py logs-checkout-api "UC18-MISSING-${UC18_RUN_ID}"
```

The last command should say `No log` and exit with status 1. The known event is missing from the expected destination. This fault is limited to the local lab. **Remaining: 3.**

### 5. Find the boundary where the log went missing

```bash
docker compose logs app --tail=30
docker compose exec app tail -n 5 /logs/app.log
docker compose logs logstash --tail=50
python3 scripts/search.py logs-wrong-target "UC18-MISSING-${UC18_RUN_ID}" --wait 60
```

The app and input file contain the request ID, Logstash runs, and the event is searchable in `logs-wrong-target`. The break is the **Logstash destination index setting**, not log generation or JSON parsing. If the wrong-index search fails, inspect Logstash errors and `logstash/pipeline.conf` before claiming that diagnosis. **Remaining: 2.**

### 6. Repair and rerun the search

Restore the expected index and use a fresh request ID:

```bash
TARGET_INDEX=logs-checkout-api docker compose up -d --force-recreate logstash
docker compose logs logstash --tail=30
curl -fsS "http://127.0.0.1:8000/emit?request_id=UC18-RECOVERED-${UC18_RUN_ID}"
python3 scripts/search.py logs-checkout-api "UC18-RECOVERED-${UC18_RUN_ID}" --wait 60
python3 scripts/search.py logs-checkout-api "UC18-MISSING-${UC18_RUN_ID}"
```

The fresh event must appear in `logs-checkout-api` with the expected fields. The previously missing request must still be absent there; the persistent Logstash file position prevents replay after restart. **Remaining: 1.**

### 7. Save the query and evidence

Reusable search query:

```json
{
  "query": {"term": {"request_id": "UC18-RECOVERED-<run-id>"}},
  "sort": [{"@timestamp": "desc"}]
}
```

Save command outputs or screenshots for the source log, missing expected-index search, wrong-index search, corrected configuration, and recovered search. Fill in [TROUBLESHOOTING_REPORT.md](TROUBLESHOOTING_REPORT.md). **Remaining: 0.**

## If your real app runs in Kubernetes

Replace the local source check with `kubectl logs -n <namespace> <pod> --since=10m` and check the collector pod with `kubectl get pods -n <collector-namespace>`. Then search the real destination for the same service, environment, version, and request ID. Do not change a production collector or destination to reproduce the fault; use a lab namespace or this local environment.

## Clean up

```bash
docker compose down
```

To delete the local Elasticsearch index and app logs as well, run `docker compose down -v` only when the lab evidence is no longer needed.
