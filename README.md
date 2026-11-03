
# Use Case 16: Detect and Fix Configuration Drift

## Objective

Detect configuration drift between an approved Git configuration and a live Kubernetes deployment, inspect the differences, and restore the desired state using Argo CD.

## Tools Used

- Git and GitLab – Version control and desired-state repository
- Kubernetes – Container orchestration
- kubectl – Kubernetes command-line management
- Argo CD v3.5.3 – GitOps deployment and drift detection
- Docker Desktop – Local Kubernetes environment
- VS Code – Configuration management
- Nginx 1.27-alpine – Demonstration workload

**Approach selected:** Argo CD-managed Kubernetes configuration rather than Terraform-managed AWS infrastructure.

## Prerequisites

1. Docker Desktop and Kubernetes running.
2. Argo CD installed in the `argocd` namespace.
3. GitLab repository access with a read-only deploy token.
4. Git branch `usecase-16`.
5. Kubernetes deployment manifest containing `replicas: 2`.

## Project Structure

```text
usecase-16/
├── README.md
├── application.yaml
├── manifests/
│   └── deployment.yaml
└── screenshots/
    ├── 01-gitlab-repository-connected.png
    ├── 02-before-initial-sync-outofsync.png
    ├── 03-initial-sync-panel.png
    ├── 04-initial-sync-success.png
    ├── 05-initial-two-replicas.png
    ├── 06-manual-scale-three-replicas.png
    ├── 07-drift-detected-outofsync.png
    ├── 08-drift-application-details.png
    ├── 09-exact-drift-diff-three-vs-two.png
    ├── 10-resync-success-synced-healthy.png
    └── 11-final-restored-two-replicas.png
```

## Implementation Steps

### Step 1: Verify Argo CD

```bash
kubectl get pods -n argocd
```

All seven Argo CD components were confirmed Running and Ready.

### Step 2: Create and Validate the Deployment

The Kubernetes manifest was created at:

`usecase-16/manifests/deployment.yaml`

It defined an Nginx deployment named `drift-demo` with two replicas.

```bash
kubectl apply --dry-run=client -f usecase-16/manifests/deployment.yaml
```

### Step 3: Create the Git Branch

```bash
git switch -c usecase-16
git add usecase-16/manifests/deployment.yaml
git commit -m "Use Case 16: Add Kubernetes configuration drift demo"
git push -u gitlab usecase-16
```

### Step 4: Configure Argo CD

Created `usecase-16/application.yaml` with:

- Application: `usecase16-drift-demo`
- Repository: `https://gitlab.com/midhtech-group4/3-tier-architecture.git`
- Branch: `usecase-16`
- Path: `usecase-16/manifests`
- Destination namespace: `default`
- Automatic synchronization: Disabled

```bash
kubectl apply --dry-run=client -f usecase-16/application.yaml
kubectl apply -f usecase-16/application.yaml
kubectl get applications -n argocd
```

### Step 5: Resolve GitLab Authentication

Argo CD initially reported `ComparisonError` because it could not authenticate to the private GitLab repository.

A GitLab deploy token with `read_repository` permission was created and configured in Argo CD under Settings → Repositories.

After refreshing, Argo CD successfully retrieved the Git configuration.

![Repository connected](usecase-16/screenshots/01-gitlab-repository-connected.png)

### Step 6: Initial Synchronization

Argo CD initially reported `OutOfSync` and `Missing` because the Deployment had not yet been created.

![Initial out-of-sync](usecase-16/screenshots/02-before-initial-sync-outofsync.png)

Manual synchronization was performed in the Argo CD UI, with automatic synchronization disabled.

![Initial sync panel](usecase-16/screenshots/03-initial-sync-panel.png)

![Initial sync success](usecase-16/screenshots/04-initial-sync-success.png)

### Step 7: Verify Desired State

```bash
kubectl get deployment drift-demo -n default
```

Result:

```text
NAME         READY   UP-TO-DATE   AVAILABLE
drift-demo   2/2     2            2
```

![Initial two replicas](usecase-16/screenshots/05-initial-two-replicas.png)

### Step 8: Introduce Manual Drift

The live Kubernetes deployment was intentionally scaled from two to three replicas.

```bash
kubectl scale deployment drift-demo --replicas=3 -n default
kubectl get deployment drift-demo -n default
```

Result: `3/3` replicas running.

No change was made to the approved GitLab manifest.

![Manual drift](usecase-16/screenshots/06-manual-scale-three-replicas.png)

### Step 9: Detect and Inspect Drift

Argo CD was refreshed and reported:

- Health: Healthy
- Sync: OutOfSync

![Drift detected](usecase-16/screenshots/07-drift-detected-outofsync.png)

![Application details](usecase-16/screenshots/08-drift-application-details.png)

The Deployment DIFF showed:

- Live Kubernetes: `replicas: 3`
- Approved Git configuration: `replicas: 2`

![Exact difference](usecase-16/screenshots/09-exact-drift-diff-three-vs-two.png)

### Step 10: Decide and Correct the Drift

The manual change was not approved through Git.

**Decision:** The GitLab desired state should win.

Argo CD manual synchronization was used to restore the Deployment to the approved configuration. No manual `kubectl scale` correction was used.

![Synchronization success](usecase-16/screenshots/10-resync-success-synced-healthy.png)

### Step 11: Verify Final Clean State

```bash
kubectl get deployment drift-demo -n default
```

Final output:

```text
NAME         READY   UP-TO-DATE   AVAILABLE
drift-demo   2/2     2            2
```

Argo CD reported **Synced** and **Healthy**.

![Final state](usecase-16/screenshots/11-final-restored-two-replicas.png)

## Troubleshooting

| Issue | Cause | Resolution |
|---|---|---|
| AWS credentials failed | Invalid or mismatched AWS authentication | Selected the Argo CD alternative permitted by the use case |
| Argo CD sync was Unknown | GitLab private repository authentication failed | Configured a read-only GitLab deploy token |
| Port 8080 unavailable | Local port already in use | Used another local port for Argo CD |
| Initial Argo CD password unavailable | Password not saved | Retrieved the initial administrator credential locally |
| Initial OutOfSync / Missing | Kubernetes Deployment did not exist | Performed initial Argo CD synchronization |
| Drift detected | Live replicas differed from Git | Inspected DIFF and manually synchronized Argo CD |

## Final Results

| Verification | Result |
|---|---|
| Desired Git replica count | 2 |
| Initial live replica count | 2 |
| Manual drift replica count | 3 |
| Drift detection | Successful |
| Exact difference inspection | Successful |
| Correction method | Argo CD manual Sync |
| Final replica count | 2 |
| Final application status | Synced / Healthy |

## Conclusion

Use Case 16 was completed successfully using GitLab, Kubernetes, and Argo CD.

The exercise demonstrated how unauthorized changes to a live Kubernetes environment can be detected, inspected, and repaired through the approved GitOps workflow.

GitLab remained the source of truth, and the final Kubernetes configuration matched the approved manifest.

## Next Use Case

- [Use Case 17: Build Backup and Restore Evidence](usecase-17/README.md)
