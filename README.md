# Use Case 2 — Run the three-tier app with Docker Compose

This branch contains the shared claims application and the Docker setup for its three tiers: PostgreSQL, the Flask backend, and the React frontend served by Nginx.

## Main files

- `docker-compose.yml` — starts the database, backend, and frontend together.
- `Dockerfile` — builds the backend image.
- `frontend/Dockerfile` — builds and serves the frontend image.
- `backend/`, `frontend/`, and `database/` — shared application and database source.

For the local demo, run `docker compose up --build` from the repository root. The frontend is exposed on `http://localhost:5173` and the backend on `http://localhost:5001`. The Compose file contains demo database credentials; replace them before using this outside a local demo.
