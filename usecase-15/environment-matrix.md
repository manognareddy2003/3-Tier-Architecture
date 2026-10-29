# Use Case 15 - Environment Configuration Matrix

| Setting | Dev | QA | Stage |
|---|---|---|---|
| Namespace | claims-dev | claims-qa | claims-stage |
| Replicas | 1 | 2 | 3 |
| Log Level | DEBUG | INFO | WARN |
| CPU Request | 100m | 200m | 300m |
| Memory Request | 128Mi | 256Mi | 512Mi |
| Approval | Automatic | Automatic | Manual |
| Image | Same digest | Same digest | Same digest |
| Secrets | Dev secrets | QA secrets | Stage secrets |
| Database | Dev DB | QA DB | Stage DB |
