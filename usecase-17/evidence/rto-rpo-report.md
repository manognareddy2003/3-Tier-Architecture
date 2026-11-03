# Use Case 17 - RTO and RPO Report

## Recovery Test
Database: usecase17_lab
Table: public.backup_test

## Backup and Restore Measurements
- Backup command duration: 0.093 seconds
- Restore command duration: 0.023 seconds
- Original test records: 1
- Records after deletion: 0
- Records after restoration: 1

## RTO - Recovery Time Objective
RTO means the maximum acceptable time for restoring a service after failure.

Observed restore command duration: 0.023 seconds.

This is a database restore measurement, not an agreed business RTO.
End-to-end application recovery time was not measured.

## RPO - Recovery Point Objective
RPO means the maximum acceptable amount of data loss, expressed in time.

In this controlled test, the original test record was recovered successfully.
Observed test record loss after recovery: 0 records.

This test does not establish a production RPO.
The potential data loss depends on backup frequency and when the last backup was taken.

## Recovery Evidence
Before deletion: 1 record
After deletion: 0 records
After restoration: 1 record

Recovered customer: UseCase17_Test
Recovered amount: 5000.00
Recovered status: Pending

## Conclusion
PostgreSQL backup creation and database-level restoration succeeded.
The original test record was recovered and verified.

Application-level verification and production RTO/RPO targets
remain outside the measurements performed in this lab.
