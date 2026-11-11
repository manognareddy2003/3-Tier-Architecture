# Use Case 19: Define SLOs, Error Budget, and Alert Rules

This guide is for adding a user-facing reliability objective to the existing **`3-Tier-Architecture`** repository. The example measures `GET /api/claims` in the Flask Claims backend. The current `backend/app.py` already exposes `/metrics` and a request counter labeled `method`, `endpoint`, and `status`. Use Case 8 contains a Prometheus scrape configuration and a Grafana infrastructure alert; Use Case 19 adds a separate alert based on failed user requests. You will calculate a 30-day error budget, test a controlled failure in an isolated lab environment, record recovery, and push the completed use-case folder to the existing GitHub and GitLab remotes.

**Lab result (11 November 2026):** The local Docker Compose test produced 30 healthy `200` responses, 30 controlled `500` responses, a Firing Prometheus alert, and a recovered `200` response. A second controlled failure was received by local Alertmanager, and Grafana displayed the Claims success SLI. The rule later returned to Inactive. See [the test record](evidence/TEST_RECORD.md), [firing evidence](evidence/alert-fired.json), and [Grafana dashboard export](grafana/claims-slo-dashboard.json). The Kubernetes `claims-dev` deployment was not used for the failure test.

## 1. What you will deliver

- One SLI definition, one SLO target, and one error budget calculation.
- One verified PromQL query and one Prometheus alert rule tied to user impact.
- A test record showing normal traffic, a controlled failure, alert firing, recovery, and any threshold tuning.
- A short runbook note and screenshots or command output as evidence.
- The committed changes pushed to both GitHub and GitLab repositories for this project.

## 2. Prerequisites and project discovery

You need the existing application repository at `~/3-Tier-Architecture`, a running Claims backend, Prometheus access, and a disposable lab deployment for the failure test. The repository has `origin` as GitHub and `gitlab` as GitLab. The lab work was done on branch `usecase-19`; if it already exists, stay on that branch rather than recreating it. Confirm whether Prometheus, Grafana, and Alertmanager are running before changing configuration.

From the project root, run the discovery commands and create the branch. Then copy the prepared `usecase-19` folder from this workspace into the project:

```bash
cd ~/3-Tier-Architecture
git status --short --branch
git remote -v
git switch usecase-19  # use git switch -c usecase-19 only if the branch does not exist
mkdir -p usecase-19
cp -R "/Users/midhtech04/Documents/ChatGPT/usecase 19/usecase-19/." usecase-19/
rg -n 'prometheus|alertmanager|grafana|metrics|http_requests_total|requests_total' .
rg --files | rg 'prometheus|alert|grafana|docker-compose|compose|helm|k8s|README'
```

The repository currently has a `claims-dev` backend deployment and service on port 5000, a `GET /api/claims` handler, and an `app_http_requests_total` counter. `usecase-8/prometheus/prometheus.yml` scrapes `host.docker.internal:5001` under job `claims-backend`; that file is for the earlier Docker based setup and may not scrape the Kubernetes backend you are testing. Record the **actual** Prometheus target, namespace, and service before using the queries below. Do not create a second monitoring stack if one already works.

## 3. Choose one user-facing path

Use `GET /api/claims`, the Claims list request used by the application. A health endpoint can stay healthy even when claims cannot be retrieved. Count a completed `200` response as good and a backend `5xx` as bad. The route's `status` label comes from Flask's response code. If a timeout or network failure occurs before Flask returns a response, this counter will not record it; use an ingress or client metric for those failures in a future, more complete SLI.

**Decision record to fill in:**

| Field | Value |
|---|---|
| User journey | Read the Claims list |
| Route or operation label | `method="GET", endpoint="/api/claims"` |
| Good event | HTTP `200` from `GET /api/claims` |
| Bad event | HTTP `5xx` from `GET /api/claims` |
| Measurement source | `app_http_requests_total{method,endpoint,status}`; verify the scrape job |
| Owner | `[team or person]` |

## 4. Verify that the metric exists

Start the backend using the project's existing deployment instructions. Port-forward the Kubernetes service and make several requests to `GET /api/claims`. Confirm it returns `200`, then inspect the actual metric lines. In the Prometheus UI, open **Status → Targets** and confirm the backend scrape target is **UP**. In **Graph**, query `app_http_requests_total{method="GET",endpoint="/api/claims",status=~"200|5.."}` and inspect its `status` values. The existing Flask middleware uses the route template as the endpoint label, which keeps label values stable.

```bash
kubectl get deployments,services -n claims-dev
kubectl -n claims-dev port-forward service/backend 15003:5000
# In another terminal:
curl -i http://127.0.0.1:15003/api/claims
curl -fsS http://127.0.0.1:15003/metrics | rg 'app_http_requests_total.*endpoint="/api/claims"'
```

If `/api/claims` returns `500` even before the test, fix the backend and database connection first; an SLO baseline cannot be established from a broken service. If the metric is absent from Prometheus but visible at `/metrics`, fix the scrape target before writing an alert.

For a Kubernetes Prometheus service, adapt the screenshot's port-forward example after discovering its actual namespace and service name:

```bash
kubectl -n [namespace] port-forward svc/[prometheus-service] 9090:9090
curl -fsS http://localhost:9090/-/healthy
curl -fsS 'http://localhost:9090/api/v1/query?query=up'
```

If you use the earlier Docker Compose monitoring setup instead, check `http://localhost:9090/targets` and verify it is scraping the same backend you send test traffic to. If port `9090` is already in use, forward to another local port and use that port consistently.

## 5. Define the SLI and SLO

Use a **request success ratio** for the chosen route:

```text
SLI = good requests / eligible requests
    = 1 - (bad requests / eligible requests)
```

Start with a **99.5% success SLO over a rolling 30-day window** for the lab. This is a lab target to review with the service owner, not a claim that the application already meets it. The allowed failure fraction is `1 - 0.995 = 0.005`, or **0.5%**.

For `N` eligible requests in 30 days, the request error budget is `0.005 × N`. At 100,000 eligible requests, 500 may fail before the SLO is missed. A time-based approximation is `30 days × 24 hours × 60 minutes × 0.005 = 216 minutes`, or 3.6 hours, **only when availability is measured as time**. Do not treat this time figure as the request budget for uneven traffic.

## 6. Build and check the PromQL query

The following query uses the counter and labels found in the repository. Verify that the deployed image exports the same metric and that Prometheus scrapes it. It treats `5xx` as bad and counts `200` and `5xx` responses to `GET /api/claims` as eligible.

```promql
1 - (
  sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"5.."}[30d]))
  /
  clamp_min(sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"200|5.."}[30d])), 1)
)
```

For a short test window, replace both `[30d]` ranges with `[5m]`. Query the numerator and denominator separately first. The denominator must rise when you generate traffic; the numerator should rise only on `5xx`. The thirty-day query will only have a full window after thirty days of retained samples; label early results as partial history. Record the exact final query in the repository.

An empty result or a zero denominator means **no usable measurement**, not perfect availability. Add a separate telemetry or low-traffic check if the service needs one. Keep that check separate from the user-impact alert in this use case.

## 7. Add one user-impact alert

The prepared `usecase-19/slo-alerts.yml` contains the rule below. If you use the existing file based Prometheus configuration, add `rule_files: ["/etc/prometheus/slo-alerts.yml"]` to a **Use Case 19 copy** of `usecase-8/prometheus/prometheus.yml` and mount the rule file at that path. If the Kubernetes Prometheus is managed by an operator, convert this rule into a `PrometheusRule` resource instead. Confirm which form the running Prometheus supports before applying it. Verify the runbook URL after pushing.

```yaml
groups:
  - name: claims-user-journey-slo
    rules:
      - alert: ClaimsListErrorRateHigh
        expr: |
          (
            sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"5.."}[5m]))
            /
            clamp_min(sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"200|5.."}[5m])), 1)
          ) > 0.05
          and
          sum(increase(app_http_requests_total{method="GET",endpoint="/api/claims",status=~"200|5.."}[5m])) >= 20
        for: 2m
        labels:
          severity: page
          service: claims-backend
        annotations:
          summary: Claims list failures exceed 5 percent
          description: More than 5 percent of Claims list requests failed over 5 minutes, with at least 20 requests.
          runbook_url: https://github.com/manognareddy2003/3-Tier-Architecture/blob/usecase-19/usecase-19/RUNBOOK.md
```

The volume gate avoids paging on one failure among a handful of requests. This rule is a short-window user-impact alert for the lab; it is **not** a complete multiwindow burn-rate policy. The alert expression must match the SLI's bad-event definition. If the route has low traffic, use a longer window or a different alert severity after reviewing real request volume.

Validate and reload using the project's deployment method:

```bash
promtool check rules usecase-19/slo-alerts.yml
promtool check config [path-to-prometheus.yml]
```

For a containerized Prometheus, run `promtool` inside the Prometheus container if it is not installed locally. Apply the chart or manifest, or reload Prometheus as the project normally does. Confirm the rule appears under **Status → Rules** and evaluates without errors. In Kubernetes, you may need to update a `PrometheusRule` resource instead of a file; follow the existing operator pattern.

## 8. Check Alertmanager routing

In the verified local lab, `usecase-19/prometheus.yml` points Prometheus to `host.docker.internal:9093`. The `usecase-19/alertmanager.yml` route uses the `lab-inspection` receiver. Alertmanager v0.35.0 received `ClaimsListErrorRateHigh` as an active alert and later cleared it after recovery. This receiver has no external integration, so it does not send email or chat notifications. Prometheus reported four alert updates sent and zero delivery errors; Alertmanager reported two firing and two resolved receipts. The five-minute Claims success panel was also saved in Grafana as **Use Case 19 - Claims SLO** and exported to `grafana/claims-slo-dashboard.json`.

Check whether the running Prometheus has an Alertmanager target configured. Use Case 8 contains a **Grafana-managed** backend-down alert, which does not by itself prove that Prometheus sends alerts to Alertmanager. If Alertmanager is not installed, you can still complete the required Prometheus alert-rule test, but record notification routing as not configured. If it is installed, confirm that a route matches `severity=page,service=claims-backend` and use a test receiver in the lab. A rule can fire in Prometheus while no notification is delivered if routing is absent or the alert is silenced.

Record the receiver name, grouping and wait settings, and any active silence that could affect the test. Do not paste webhook URLs, tokens, or credentials into the document or Git history.

## 9. Prove the alert and recovery

For the verified local Docker lab, `usecase-19/prometheus.yml` mounted the rule file into the existing `usecase8-prometheus` container and retained the `usecase8-prometheus-data` volume. The backend in `backend/app.py` was rebuilt after changing its database host to read the Compose `DB_HOST` environment variable. Both tests stopped only the local Compose `database` service and restarted it automatically. The observations are in [the test record](evidence/TEST_RECORD.md).

1. Capture a baseline: the correct backend target is UP, `GET /api/claims` returns `200`, the five-minute success ratio is near normal, and `ClaimsListErrorRateHigh` is inactive.
2. Generate at least 20 `GET /api/claims` requests within five minutes against the isolated test backend. With the port-forward above, an example is `for i in {1..30}; do curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:15003/api/claims; sleep 2; done`. Count `200` and `5xx` responses.
3. Introduce a **controlled, reversible** database failure only in an isolated lab namespace or local test environment. First record the database workload kind, name, and replica count with `kubectl get deployments,statefulsets -n [lab-namespace]`. If that database serves only the disposable backend, scale it to zero and save the original replica count. Never run this against the shared `claims-dev` database. If your lab uses a different mechanism, document the exact reversible change.
4. Continue traffic until the bad fraction exceeds 5%. Wait through the five-minute query window and the rule's two-minute `for` duration. Observe **Pending**, then **Firing** in Prometheus.
5. Confirm the alert appears in Alertmanager and reaches the test receiver if routing is configured.
6. Restore the database to its saved replica count, wait for readiness, and confirm `GET /api/claims` returns `200` again. Continue healthy traffic. Confirm the bad-event rate falls, the alert resolves, and the receiver gets a resolved notification if configured.
7. Save timestamps and evidence. The exact time to resolve depends on the query window, scrape interval, rule evaluation interval, and Alertmanager settings.

Keep a test table in the repository:

| Time | Action | Total requests in 5m | Bad requests in 5m | Alert state | Evidence |
|---|---|---:|---:|---|---|
| `[time]` | Baseline | `[n]` | `[n]` | Inactive | `[link or file]` |
| `[time]` | Failure injected | `[n]` | `[n]` | Pending | `[link or file]` |
| `[time]` | Failure sustained | `[n]` | `[n]` | Firing | `[link or file]` |
| `[time]` | Failure removed | `[n]` | `[n]` | Resolved | `[link or file]` |

## 10. Tune and document the decision

Review whether the alert fired too early, too late, or too often. Change one parameter at a time: error-rate threshold, observation window, minimum request count, or `for` duration. Re-run the controlled test after each change. Write down the original value, revised value, reason, and observed result. Avoid an alert based only on CPU or pod restarts for this use case; those are useful diagnostic signals but do not prove user impact.

Add `usecase-19/RUNBOOK.md` with the affected Claims list journey, SLI query, SLO target, alert meaning, first checks, database and backend checks, mitigation, and escalation owner. A responder should be able to identify whether users are failing and where to look next.

## 11. Final verification checklist

- [x] Chosen journey and good/bad events are written down.
- [x] Metric and labels match actual Prometheus series.
- [x] The five-minute SLI query displayed 100.0% after healthy traffic; no-traffic windows are not treated as successful requests.
- [x] 99.5% 30-day SLO and 0.5% request error budget are explained as a proposed target, not a measured 30-day result.
- [x] Rule passes `promtool` validation and appears in Prometheus.
- [x] Controlled failure moves the rule to Firing and recovery resolves it.
- [x] Alertmanager received the firing and resolved alert; the local receiver has no external notification integration.
- [x] Evidence and the no-change tuning decision are recorded without secrets.

## 12. Commit and push to GitHub and GitLab

Run these commands **in `~/3-Tier-Architecture` after copying the updated README and test record from this workspace**. The folder includes this Markdown guide, a Word guide, a rule file, the Prometheus config, a runbook, and test evidence. The repository already has GitHub `origin` and GitLab `gitlab` remotes. Review the working tree before staging: it currently contains unrelated untracked files, including `.env` and Terraform state. Stage **only** `backend/app.py` and `usecase-19/` so credentials and local state are not committed.

```bash
git status --short --branch
git remote -v
git add backend/app.py usecase-19/
git diff --cached --stat
git diff --cached --check
git commit -m "Document Claims list SLO and add user impact alert"
```

The existing remote names can be used directly. If your branch policy requires a pull or merge request, push `usecase-19` and open a review on each platform.

```bash
git remote get-url origin
git remote get-url gitlab
git push -u origin usecase-19
git push -u gitlab usecase-19
git ls-remote origin refs/heads/usecase-19
git ls-remote gitlab refs/heads/usecase-19
```

Confirm that both `ls-remote` commands return the commit you just pushed and that both websites show the guide, rule, runbook, and evidence. The local GitHub CLI currently reports an invalid login token; if your GitHub push fails, reauthenticate with `gh auth login -h github.com` or your normal credential manager. GitLab may require a separate login. Do not place access tokens in remote URLs or committed files.

## References

- [Prometheus alerting rules](https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/)
- [Prometheus recording rules and promtool validation](https://prometheus.io/docs/prometheus/latest/configuration/recording_rules/)
- [Prometheus query functions](https://prometheus.io/docs/prometheus/latest/querying/functions/)
- [Alertmanager configuration and routing](https://prometheus.io/docs/alerting/latest/configuration/)
