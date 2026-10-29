# Use Case 14: Implement Blue-Green Deployment

## Objective
Implement a controlled Blue-Green deployment for the Claims backend application using Kubernetes, test the new version, simulate failure, and demonstrate rollback.

## Prerequisites
- Docker Desktop
- Kubernetes cluster
- kubectl CLI
- Claims backend Docker images
- Working Claims application

## Tools Used
- Docker
- Kubernetes
- kubectl
- Harbor Container Registry
- VS Code
- curl

## Implementation Steps

### Step 1: Verify Prerequisites
Verified Docker, kubectl, Kubernetes nodes, and existing deployments.

### Step 2: Deploy Blue Version
Created the usecase-14 namespace and deployed the stable Claims backend using the ci-16 image.

Verified that the Blue pod was running and the health endpoint returned HTTP 200.

### Step 3: Deploy Green Version
Imported the ci-17 Docker image into the Kubernetes node.

Created claims-green and verified its health endpoint returned HTTP 200.

### Step 4: Switch Traffic
Created the claims-active Kubernetes Service.

Initially routed traffic to Blue, then updated the Service selector to claims-green.

Verified Green routing using EndpointSlice and the application health endpoint.

### Step 5: Simulate Failure and Roll Back
Scaled the Green deployment to zero replicas to simulate unavailability.

Changed the claims-active Service selector back to claims-blue.

Verified that application traffic returned to the stable Blue version.

### Step 6: Verify Recovery
Confirmed:
- Blue deployment: 1/1 Ready
- Green deployment: 0/0 (intentionally stopped)
- Active Service selector: app=claims-blue
- Application health: HTTP 200 OK
- Backend logs: No startup errors observed

### Step 7: Collect Evidence
Saved deployment status, pod information, Service configuration, backend logs, and EndpointSlice information.

## Troubleshooting
1. ErrImagePull caused by incorrect image registry references.
2. Harbor registry returned an internal server error.
3. Used locally cached and imported Docker images.
4. Resolved port-forward conflicts by using another available local port.

## Final Result
Successfully demonstrated Blue-Green deployment, controlled traffic switching, failure simulation, rollback, and application recovery.

Note: This lab did not measure production traffic percentages, latency, error rates, or SLO burn rates.

## Evidence
- [Deployment Status](evidence/deployments.txt)
- [Pod Status](evidence/pods.txt)
- [Service Configuration](evidence/claims-active-service.yaml)
- [Blue Application Logs](evidence/blue-logs.txt)
- [Endpoint Information](evidence/endpoints.txt)

## Screenshots
Execution screenshots are stored in the screenshots directory when added.

---

## Use Case 14 Project Files

[View Use Case 14 Documentation and Evidence](usecase-14/README.md)

---

## Use Case 15: Design Multi-Environment Promotion

Designed and deployed separate Dev, QA, and Stage environments using Helm and Kubernetes.

- Shared immutable SHA256 container image across environments
- Environment-specific replicas, CPU, memory, and log levels
- Separate Kubernetes namespaces
- Manual Stage deployment approval
- Successful rollback and restoration across Dev, QA, and Stage
- 33 hands-on evidence screenshots

### Use Case 15 Documentation and Evidence

[View Use Case 15 Documentation and Screenshots](usecase-15/README.md)

