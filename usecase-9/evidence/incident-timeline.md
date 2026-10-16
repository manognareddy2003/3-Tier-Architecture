# Use Case 9 - Incident Timeline

## Incident
Controlled backend container outage.

## Detection
The claims-backend container was intentionally stopped.

Command:
docker compose stop backend

Observed:
Connection refused on localhost:5001.

## Impact
Backend HTTP requests could not reach the application.
Frontend and database containers remained running.

## Root Cause
Intentional shutdown of the backend container during
an isolated incident simulation.

## Recovery
Command:
docker compose start backend

## Verification
Endpoint: http://localhost:5001/api/health
HTTP Response: 200 OK
Application Status: healthy

## Lessons Learned
- Validate the correct health endpoint.
- Capture failure evidence before restarting.
- Verify application availability after recovery.
- Document the timeline and recovery procedure.
