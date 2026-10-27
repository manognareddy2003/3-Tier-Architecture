# Use Case 12: Rotate Secrets Without Breaking the App

## 1. Objective

Rotate a Kubernetes application Secret safely, restart the application, verify successful loading of the new Secret, monitor application health, simulate a configuration failure, and restore the application.

## 2. Tools and Technologies

- Kubernetes — Container orchestration
- kubectl — Kubernetes command-line tool
- Docker Desktop Kubernetes — Local Kubernetes cluster
- Nginx — Demo application
- Kubernetes Secrets — Sensitive configuration storage
- VS Code — Documentation
- Git and GitHub — Version control and evidence storage

## 3. Prerequisites

Before starting, the following prerequisites were verified:

- kubectl installed successfully
- Kubernetes cluster accessible
- Control-plane node in Ready status
- Existing workloads running
- Separate namespace available for the lab

Verification commands:

```bash
kubectl version --client
kubectl get nodes
kubectl get pods -A
```

**Result:** Prerequisites verified successfully.

## 4. Create a Namespace

A dedicated namespace was created to isolate the lab from other applications.

```bash
kubectl create namespace usecase-12
kubectl get namespace usecase-12
```

**Result:** Namespace `usecase-12` created and Active.

## 5. Create a Kubernetes Secret

Created a dummy application password using a Kubernetes Secret.

```bash
kubectl create secret generic app-secret \
  --from-literal=password='DemoPass123' \
  -n usecase-12
```

Verified its existence:

```bash
kubectl get secrets -n usecase-12
```

**Result:** `app-secret` created successfully with one data field.

**Security note:** Passwords used in this lab are dummy values. Production passwords must never be committed, included in screenshots, or exposed in command histories.

## 6. Deploy the Application

Created an Nginx Deployment named `secret-demo`.

The deployment reads its password through the environment variable `APP_PASSWORD`, using the Kubernetes Secret `app-secret`.

Relevant configuration:

```yaml
env:
  - name: APP_PASSWORD
    valueFrom:
      secretKeyRef:
        name: app-secret
        key: password
```

A readiness probe was configured on HTTP port 80.

Verification:

```bash
kubectl get pods -n usecase-12
kubectl rollout status deployment/secret-demo -n usecase-12
```

**Result:** Application deployed successfully, pod Running and Ready (1/1).

## 7. Verify Baseline Application Health

Checked deployment availability:

```bash
kubectl get deployment secret-demo -n usecase-12
```

Checked application logs:

```bash
kubectl logs deployment/secret-demo \
  -n usecase-12 --tail=20
```

Verified HTTP health:

```bash
kubectl exec -n usecase-12 deployment/secret-demo \
  -- wget -q -O /dev/null http://127.0.0.1/ \
  && echo "Application HTTP check: PASS"
```

**Result:** HTTP health check passed. Nginx returned HTTP 200 responses.

## 8. Rotate the Kubernetes Secret

Updated the dummy password from `DemoPass123` to `DemoPass456`.

```bash
kubectl patch secret app-secret \
  -n usecase-12 --type=merge \
  -p '{"stringData":{"password":"DemoPass456"}}'
```

Verified the Secret metadata:

```bash
kubectl get secret app-secret -n usecase-12
kubectl get secret app-secret -n usecase-12 \
  -o jsonpath='{.metadata.resourceVersion}'
```

**Result:** Secret patched successfully.

The observed Kubernetes resource version after updating the Secret was `359013`.

## 9. Restart the Application

Because the application consumes the Secret through an environment variable, the running container must be replaced to load the updated Secret.

```bash
kubectl rollout restart deployment/secret-demo \
  -n usecase-12
```

Verified the rollout:

```bash
kubectl rollout status deployment/secret-demo \
  -n usecase-12 --timeout=120s

kubectl get pods -n usecase-12
```

**Result:** Deployment rolled out successfully, and the replacement pod reached Ready status.

## 10. Verify the Rotated Secret

Verified that the application container loaded the rotated dummy password without printing its environment variable value.

```bash
kubectl exec -n usecase-12 deployment/secret-demo \
  -- sh -c 'if [ "$APP_PASSWORD" = "DemoPass456" ]; then
    echo "Secret rotation verification: PASS"
  else
    echo "Secret rotation verification: FAIL"
    exit 1
  fi'
```

Checked HTTP health again:

```bash
kubectl exec -n usecase-12 deployment/secret-demo \
  -- wget -q -O /dev/null http://127.0.0.1/ \
  && echo "Application health after rotation: PASS"
```

Checked Deployment readiness:

```bash
kubectl get deployment secret-demo -n usecase-12
```

**Results:**
- Secret rotation verification: PASS
- Application HTTP health: PASS
- Deployment availability: 1/1

## 11. Controlled Failure Simulation

Simulated a configuration failure by changing the Deployment's Secret reference from `app-secret` to `missing-demo-secret`.

```bash
kubectl patch deployment secret-demo \
  -n usecase-12 --type=json \
  -p='[{"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/secretKeyRef/name","value":"missing-demo-secret"}]'
```

Checked pod status and Kubernetes events:

```bash
kubectl get pods -n usecase-12

kubectl get events -n usecase-12 \
  --sort-by=.lastTimestamp
```

**Observed error:**

```text
Warning Failed
Error: secret "missing-demo-secret" not found
```

### Root Cause

The Deployment referenced a Kubernetes Secret that did not exist in the namespace.

As a result, Kubernetes could not inject the required environment variable into the replacement pod.

## 12. Troubleshooting and Recovery

Restored the correct Secret reference:

```bash
kubectl patch deployment secret-demo \
  -n usecase-12 --type=json \
  -p='[{"op":"replace","path":"/spec/template/spec/containers/0/env/0/valueFrom/secretKeyRef/name","value":"app-secret"}]'
```

Verified successful rollout:

```bash
kubectl rollout status deployment/secret-demo \
  -n usecase-12 --timeout=120s
```

Checked pods:

```bash
kubectl get pods -n usecase-12
```

Verified application recovery:

```bash
kubectl exec -n usecase-12 deployment/secret-demo \
  -- wget -q -O /dev/null http://127.0.0.1/ \
  && echo "Application recovery: PASS"
```

**Recovery result:**
- Valid Secret reference restored
- Deployment rollout successful
- Pod Running and Ready (1/1)
- Application recovery: PASS


## 13. Screenshot Evidence

### 1. Kubernetes Prerequisites
![Kubernetes prerequisites](usecase-12/screenshots/01-prerequisites.png)

### 2. Namespace Creation
![Namespace creation](usecase-12/screenshots/02-namespace.png)

### 3. Kubernetes Secret Creation
![Secret creation](usecase-12/screenshots/03-secret-created.png)

### 4. Application Deployment
![Application deployment](usecase-12/screenshots/04-deployment.png)

### 5. Baseline Application Health
![Baseline health](usecase-12/screenshots/05-baseline-health.png)

### 6. Secret Rotation
![Secret rotation](usecase-12/screenshots/06-secret-rotation.png)

### 7. Deployment Restart and Rollout
![Deployment rollout](usecase-12/screenshots/07-rollout.png)

### 8. Post-Rotation Verification
![Post-rotation verification](usecase-12/screenshots/08-post-rotation.png)

### 9. Controlled Failure and Troubleshooting
![Missing Secret failure](usecase-12/screenshots/09-failure.png)

### 10. Successful Application Recovery
![Application recovery](usecase-12/screenshots/10-recovery.png)
  
## 14. Limitations

This exercise used a demonstration Nginx application.

Nginx successfully loaded the Secret into an environment variable, but did not authenticate against a database, API, or other dependent service using that password.

Therefore:

- Kubernetes Secret injection was tested.
- Secret update and rollout were tested.
- HTTP availability was tested.
- Missing Secret troubleshooting and recovery were tested.
- Actual dependent-service authentication was not tested.
- Vault and external secret synchronization were not tested.
- A production secret rotation was not performed.

The controlled failure tested a missing Secret reference rather than an invalid password rejected by a dependent service.

## 15. Key Learnings

- Kubernetes Secrets can separate sensitive configuration from application manifests.
- Environment-variable-based Secret consumers require a container restart to load updated values.
- Rollout