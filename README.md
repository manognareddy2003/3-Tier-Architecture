**Use Case 18:** [Troubleshoot Logging Pipeline Failure](usecase-18/README.md)

# Use Case 17: Build Backup and Restore Evidence

## Objective

Create a backup of a small piece of application data, simulate controlled data loss, restore the backup, and verify recovery. This exercise uses an isolated PostgreSQL test database so existing Claims application records are not changed.

## Tools Used

- PostgreSQL, `pg_dump`, and `psql`
- Terminal for running commands and measuring time
- Git, GitHub, and GitLab for version control and documentation

Docker and `kubectl` were available, but were not used for this database recovery test. MinIO Client (`mc`) was not installed.

## Prerequisites

- PostgreSQL is installed and running.
- The PostgreSQL user `claimsuser` is available.
- The isolated test database `usecase17_lab` has been created.
- You have access to the `3-Tier-Architecture` project.

## Project Structure

```text
usecase-17/
├── README.md
├── backups/
│   └── backup_test.sql       # Local only; excluded from Git
└── evidence/
    ├── recovery-timing.txt
    └── rto-rpo-report.md
```

## Implementation Steps

### Step 1: Choose Safe Test Data

The existing Claims application database contained `public.claims` and `public.users`. A separate database was used to avoid changing application records.

```bash
createdb -U midhtech04 -O claimsuser usecase17_lab
```

Create the test table:

```bash
psql -U claimsuser -d usecase17_lab -c "CREATE TABLE IF NOT EXISTS backup_test (id INTEGER PRIMARY KEY, customer_name VARCHAR(100), amount NUMERIC(12,2), status VARCHAR(20));"
```

Insert and check one test record:

```bash
psql -U claimsuser -d usecase17_lab -c "INSERT INTO backup_test (id, customer_name, amount, status) VALUES (1, 'UseCase17_Test', 5000.00, 'Pending');"
psql -U claimsuser -d usecase17_lab -c "SELECT * FROM backup_test;"
```

**Result:** One test record was present.

### Step 2: Create a PostgreSQL Backup

```bash
mkdir -p usecase-17/backups
time pg_dump -U claimsuser -d usecase17_lab -t public.backup_test -f usecase-17/backups/backup_test.sql
```

Check the backup file and its contents:

```bash
ls -lh usecase-17/backups/backup_test.sql
grep 'UseCase17_Test' usecase-17/backups/backup_test.sql
```

**Result:** The backup was created. Observed backup command duration was approximately **0.093 seconds**.

### Step 3: Simulate Data Loss

Delete only the isolated test record:

```bash
psql -U claimsuser -d usecase17_lab -c "DELETE FROM public.backup_test WHERE id = 1 AND customer_name = 'UseCase17_Test' RETURNING *;"
psql -U claimsuser -d usecase17_lab -c "SELECT * FROM public.backup_test;"
```

**Result:** The table showed `0 rows`.

### Step 4: Restore from Backup

The SQL dump contains a `CREATE TABLE` statement. Remove the now-empty test table before restoring it:

```bash
psql -U claimsuser -d usecase17_lab -c "DROP TABLE public.backup_test;"
time psql -X -v ON_ERROR_STOP=1 -U claimsuser -d usecase17_lab -f usecase-17/backups/backup_test.sql
```

The restore output included `CREATE TABLE`, `ALTER TABLE`, and `COPY 1`.

**Result:** Observed restore command duration was approximately **0.023 seconds**.

### Step 5: Verify Recovery

```bash
psql -U claimsuser -d usecase17_lab -c "SELECT * FROM public.backup_test;"
```

The recovered record was:

| ID | Customer | Amount | Status |
|---|---|---:|---|
| 1 | UseCase17_Test | 5000.00 | Pending |

Database-level recovery succeeded. Application-level readability was not tested because the restore used an isolated lab database.

### Step 6: Measure Duration

| Operation | Observed command duration |
|---|---:|
| Backup | Approximately 0.093 seconds |
| Restore | Approximately 0.023 seconds |

These measurements cover command execution only, not complete service recovery.

### Step 7: Explain RTO and RPO

**RTO (Recovery Time Objective)** is the maximum acceptable time to restore a service after failure. The observed restore command took approximately 0.023 seconds; this is not a formal business RTO.

**RPO (Recovery Point Objective)** is the maximum acceptable amount of data loss, measured in time. The original test record was recovered with no loss of test records. This exercise does not establish a production RPO because backup schedules and writes between backups were not tested.

## Troubleshooting

### PostgreSQL role did not exist

The command using the `postgres` role returned:

```text
FATAL: role "postgres" does not exist
```

The existing PostgreSQL user `midhtech04` was used to connect.

### MinIO Client was unavailable

The terminal returned:

```text
zsh: command not found: mc
```

The exercise proceeded with PostgreSQL backup and restore. MinIO object-storage backup was not performed.

### Restore target

A plain SQL table dump can conflict with an existing table because it includes `CREATE TABLE`. The empty lab table was dropped before restoration. The restore command explicitly named `usecase17_lab` to identify the target database.

## Backup Artifact

The backup is stored locally at:

```text
usecase-17/backups/backup_test.sql
```

It contains only the isolated test table and should remain excluded from Git.

## Recovery Evidence

Keep evidence showing:

- The original test record
- The backup command and backup file
- The deleted record and `0 rows` result
- The restore command output
- The recovered test record
- The backup and restore timings
- The RTO/RPO explanation

## Final Result

The PostgreSQL backup and database-level restoration completed successfully. The exercise showed that a backup could be created, controlled data loss could be simulated, and the deleted test record could be recovered and verified.

Application-level recovery, MinIO backup, Kubernetes backup Jobs, and production RTO/RPO validation were not tested.
## Previous Use Case

- [Use Case 16: Detect and Fix Configuration Drift](usecase-16/README.md)
