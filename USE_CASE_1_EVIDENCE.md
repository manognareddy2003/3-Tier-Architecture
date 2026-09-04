# Use Case 1 - Build, Test, Scan, and Publish

The feature/registry-publish code change was processed through Jenkins Build #14.

The pipeline successfully completed:
- Unit Tests
- SonarQube Analysis
- Docker Image Build
- Trivy Security Scan
- Harbor Image Publish

Docker Image Tag:
3-tier-backend:ci-14

Harbor Repository:
demo.goharbor.io/midhtech-3-tier/3-tier-backend

Immutable Image Digest:
sha256:fb1d6f76152478ee0a0c90dec06670870b50ec55255f9fdadb4f5f5d491d2b54

Flow:
Commit → Jenkins Pipeline → SonarQube → Docker Build → Trivy Scan → Harbor Image → Immutable Digest