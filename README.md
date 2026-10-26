# Use Case 11 — Fix ImagePullBackOff and Registry Access

## Objective
Diagnose and resolve a Kubernetes ImagePullBackOff error by investigating pod events, identifying an invalid image tag, and restoring a healthy deployment.

## Environment
- Project: 3-Tier-Architecture
- Kubernetes: Docker Desktop (kind)
- Kubernetes version: v1.36.1
- Tools: Docker Desktop, kubectl, VS Code
- Namespace: default
- Application: nginx
- Deployment: imagepull-demo

## Problem Statement
A Kubernetes deployment was deliberately configured with an invalid nginx image tag. Kubernetes could not download the image, resulting in ErrImagePull followed by ImagePullBackOff.

## Steps Performed

### 1. Verify Kubernetes
```bash
kubectl get nodes
kubectl cluster-info
```
Confirmed the Kubernetes cluster was reachable and the control-plane node was Ready.

### 2. Deploy an Invalid Image
Initially configured `deployment.yaml` with:

```yaml
image: nginx:usecase11-invalid-tag-20261026
imagePullPolicy: Always
```

Deployed the configuration:

```bash
kubectl apply -f usecase-11/deployment.yaml
```

### 3. Identify the Failure
```bash
kubectl get pods -l app=imagepull-demo
kubectl describe pods -l app=imagepull-demo
```
Observed ErrImagePull and ImagePullBackOff. Kubernetes events indicated that the requested image tag was not found.

### 4. Check Registry Authentication
```bash
kubectl get secrets -n default
kubectl get deployment imagepull-demo -o yaml | grep -A 5 imagePullSecrets
```
No secrets were found in the default namespace, and the deployment had no explicit imagePullSecrets. Because the test used a public nginx image, registry authentication was not the cause of failure.

### 5. Fix the Image Tag
Updated `deployment.yaml` to:

```yaml
image: nginx:stable
```

Applied the corrected deployment:

```bash
kubectl apply -f usecase-11/deployment.yaml
```

### 6. Verify Recovery
```bash
kubectl get pods -l app=imagepull-demo
kubectl rollout status deployment/imagepull-demo --timeout=120s
```
Result: Pod became 1/1 Running and the deployment successfully rolled out.

## Root Cause
The deployment referenced a nonexistent Docker Hub nginx image tag. Kubernetes was unable to retrieve the image manifest. This was an image-tag issue rather than an imagePullSecret or registry-permission issue.

## Resolution
Replaced the invalid nginx image tag with `nginx:stable`, applied the deployment, and verified that the replacement pod reached the Running state.

## Evidence
- [Failure pod description](usecase-11/evidence/pod-failure-description.txt)
- [Failure pod status](usecase-11/evidence/pod-failure-status.txt)
- [Success pod status](usecase-11/evidence/pod-success-status.txt)
- [Successful rollout](usecase-11/evidence/rollout-success.txt)
- [Deployment success details](usecase-11/evidence/deployment-success.txt)

## Scope Note
Private-registry authentication and imagePullSecret creation were reviewed conceptually but not tested in this exercise.

## Final Outcome
**SUCCESS — The controlled ImagePullBackOff scenario was reproduced, diagnosed using Kubernetes events, corrected, and verified through a successful deployment rollout.**