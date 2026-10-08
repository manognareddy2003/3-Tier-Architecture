# Use Case 1 — Build, test, scan, and publish

This branch contains the shared three-tier application and the CI pipeline for Use Case 1. The pipeline tests the backend, runs SonarQube analysis, builds a Docker image, scans it with Trivy, and publishes it to Harbor.

## Main files

- `Jenkinsfile` — CI stages for tests, analysis, image build, scan, and publish.
- `Dockerfile` — backend image built by the pipeline.
- `backend/` and `frontend/` — shared application source.
- `USE_CASE_1_EVIDENCE.md` — recorded pipeline run and published image details.

The evidence file documents Jenkins Build #14 and its published image digest. Configure Jenkins, SonarQube, Docker, Trivy, and Harbor in your environment before running the pipeline.
