# Use Case 13: Add Policy as Code for Kubernetes Deployments

## 1. Objective

Implement Policy as Code using Kyverno to prevent Kubernetes deployments that violate organizational security requirements.

The exercise demonstrates how unsafe Kubernetes deployments are rejected and how corrected deployments are successfully admitted.

## 2. Tools Used

- Kubernetes (Docker Desktop)
- kubectl
- Helm
- Kyverno
- Docker
- VS Code
- Nginx

## 3. Prerequisites

- Running Kubernetes cluster
- Working kubectl connection
- Helm installed
- Docker Desktop running
- Access to a terminal

## 4. Kyverno Installation

Add the Kyverno Helm repository:

```bash
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update
helm search repo kyverno/kyverno
```

Install Kyverno:

```bash
helm install kyverno kyverno/kyverno \
  --namespace kyverno \
  --create-namespace \
  --version 3.9.2
```

Verify installation:

```bash
kubectl get pods -n kyverno
helm list -n kyverno
```

## 5. Create Kubernetes Namespace

```bash
kubectl create namespace policy-lab
```

## 6. Create Kyverno Security Policy

Created `require-team-label.yaml` using the `NamespacedValidatingPolicy` resource.

The policy requires Deployments in `policy-lab` to contain a non-empty `team` label.

Validate and apply the policy:

```bash
kubectl apply --dry-run=server -f require-team-label.yaml
kubectl apply -f require-team-label.yaml
```

## 7. Test Unsafe Deployment

Created `unsafe-deployment.yaml` without the required `team` label.

Executed:

```bash
kubectl apply --dry-run=server -f unsafe-deployment.yaml
```

**Result: Rejected by Kyverno.**

Error:

```text
Policy require-team-label failed:
Deployment blocked: required 'team' label is missing.
```

## 8. Fix the Deployment

Added the required label:

```yaml
metadata:
  labels:
    app: unsafe-nginx
    team: devops
```

Retested:

```bash
kubectl apply --dry-run=server -f unsafe-deployment.yaml
```

**Result: Validation successful.**

## 9. Deploy the Corrected Application

```bash
kubectl apply -f unsafe-deployment.yaml
kubectl get deployments -n policy-lab
kubectl get pods -n policy-lab
```

**Result: Deployment and Pod reached Ready status.**

## 10. Verify Nginx Application

Started port forwarding:

```bash
kubectl port-forward -n policy-lab deployment/unsafe-nginx 8085:80
```

In another terminal:

```bash
curl -i http://127.0.0.1:8085
```

**Result: HTTP/1.1 200 OK**

Nginx returned the welcome page.

## 11. Verify Policy and Deployment

```bash
kubectl get deployment unsafe-nginx -n policy-lab --show-labels
kubectl get namespacedvalidatingpolicy -n policy-lab
kubectl rollout status deployment/unsafe-nginx -n policy-lab
```

Verification results:

- Required label: `team=devops`
- Policy: `require-team-label`
- Policy ready: `true`
- Deployment: Successfully rolled out

## 12. Troubleshooting

### Issue 1: Kyverno ImagePullBackOff

**Problem:** Kyverno controllers could not download container images.

**Error:** `unexpected EOF`

**Resolution:** Downloaded the required Kyverno images with Docker and restarted the affected controllers. Verified that all four controllers reached Running status.

### Issue 2: Kyverno Admission Controller Initialization Failure

**Problem:** Admission Controller initialization container failed to pull `kyvernopre:v1.19.2`.

**Resolution:** Downloaded the initialization image, restarted the Admission Controller Deployment, and verified successful rollout.

### Issue 3: wget Command Not Found

**Problem:** The Nginx container did not contain the `wget` executable.

**Resolution:** Used Kubernetes port forwarding and curl from the Mac terminal.

### Issue 4: Port 8080 Conflict

**Problem:** HTTP requests to port 8080 reached Jenkins and returned HTTP 403.

**Resolution:** Changed the local port-forwarding port to 8085.

**Result:** Nginx returned HTTP 200 OK.

## 13. Final Outcome

- Kyverno installed successfully.
- A namespaced Kubernetes security policy was created.
- Unsafe Deployment was rejected.
- Corrected Deployment was accepted.
- Nginx application deployed successfully.
- HTTP endpoint returned 200 OK.
- Required labels and policy readiness were verified.

**Conclusion:** Policy as Code was successfully demonstrated using Kyverno to prevent Deployments missing the required `team` label in the test namespace.
## 14. Screenshot Evidence

### 1. Kubernetes Prerequisites
![Kubernetes prerequisites](usecase-13/screenshots/01-prerequisites.png)

### 2. Kyverno Installation
![Kyverno installation](usecase-13/screenshots/02-kyverno-installation.png)

### 3. Security Policy Creation
![Policy creation](usecase-13/screenshots/03-policy-created.png)

### 4. Unsafe Deployment Rejected
![Unsafe deployment rejection](usecase-13/screenshots/04-unsafe-rejected.png)

### 5. Corrected Deployment Accepted
![Corrected deployment accepted](usecase-13/screenshots/05-corrected-accepted.png)

### 6. Deployment Running
![Deployment running](usecase-13/screenshots/06-deployment-running.png)

### 7. Nginx HTTP Verification
![Nginx HTTP 200 OK](usecase-13/screenshots/07-nginx-http-200.png)

### 8. Final Policy Verification
![Final verification](usecase-13/screenshots/08-final-verification.png)