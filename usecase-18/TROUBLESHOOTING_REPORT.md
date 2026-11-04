# Use Case 18 Troubleshooting Report

## Incident summary

A known `checkout-api` event appeared in the application log but was absent from the expected `logs-checkout-api` Elasticsearch index. The collector was deliberately pointed at `logs-wrong-target`. Restoring the target index and emitting a new request recovered searchability.

## Log identity

| Field | Value |
| --- | --- |
| Service | `checkout-api` |
| Environment | `lab` |
| Version | `1.0.0` |
| Baseline request ID | `UC18-BASELINE` |
| Missing request ID | `UC18-MISSING` |
| Recovery request ID | `UC18-RECOVERED` |

## Evidence checklist

| Evidence | Command | Finding |
| --- | --- | --- |
| App source | `docker compose logs app --tail=8` | `UC18-BASELINE` and `UC18-MISSING` appeared with service, environment, version, and request ID. |
| Collector input | `docker compose exec -T app tail -n 5 /logs/app.log` | `UC18-BASELINE`, `UC18-MISSING`, and `UC18-RECOVERED` appeared in the shared file. |
| Baseline search | `python3 scripts/search.py logs-checkout-api UC18-BASELINE` | Found in `.ds-logs-checkout-api-2026.11.04-000001`. |
| Missing expected search | `python3 scripts/search.py logs-checkout-api UC18-MISSING` | `No log for UC18-MISSING in logs-checkout-api` (exit status 1). |
| Wrong destination setting | `docker compose exec -T logstash printenv TARGET_INDEX` | `logs-wrong-target`. |
| Wrong destination search | `python3 scripts/search.py logs-wrong-target UC18-MISSING --wait 60` | Found in `.ds-logs-wrong-target-2026.11.04-000001`. |
| Recovery search | `python3 scripts/search.py logs-checkout-api UC18-RECOVERED --wait 60` | Found in `.ds-logs-checkout-api-2026.11.04-000001` with expected fields. |
| Repaired setting | `docker compose exec -T logstash printenv TARGET_INDEX` | `logs-checkout-api`. |

## Root cause and fix

The Logstash `TARGET_INDEX` setting controls the Elasticsearch destination index. With `TARGET_INDEX=logs-wrong-target`, parsed events were stored under the wrong name, so a search in `logs-checkout-api` returned nothing. Restoring `TARGET_INDEX=logs-checkout-api` and checking a fresh request ID verifies the repair.

The baseline event was emitted at `2026-11-04T12:30:12.517Z`, the missing event at `2026-11-04T12:33:40.710Z`, and the recovered event at `2026-11-04T12:34:14.220Z`. Elasticsearch stored the structured fields `service`, `environment`, `version`, `request_id`, `message_text`, and `@timestamp`.

## Reusable search

```json
{"query":{"term":{"request_id":"UC18-RECOVERED"}},"sort":[{"@timestamp":"desc"}]}
```

## Interview explanation

“I traced one known request ID through app output, the collector input, collector status, and Elasticsearch. The app and collector input contained the event, and a wider destination search found it in the wrong index. I corrected the destination index and proved a new event was searchable in the intended index.”
