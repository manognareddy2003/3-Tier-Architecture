# Use Case 3 — Jenkins deployment automation

This branch contains the shared three-tier claims application and the Jenkins pipeline that builds, checks, deploys, and verifies the application with Docker Compose.

## Main files

- `Jenkinsfile` — unit tests, SonarQube analysis, backend and frontend image builds, Trivy scans, Docker Compose deployment, and a backend health check.
- `docker-compose.yml` — the stack updated by the deployment stage.
- `Dockerfile` and `frontend/Dockerfile` — the images built by Jenkins.
- `backend/`, `frontend/`, and `database/` — shared application and database source.

The pipeline's deployment stage runs `docker compose -p 3-tier-architecture up -d --build` and verifies `http://127.0.0.1:5001/api/health`. GitLab webhook configuration is external to this repository; configure it in GitLab and Jenkins if you want commits to trigger the pipeline automatically.
