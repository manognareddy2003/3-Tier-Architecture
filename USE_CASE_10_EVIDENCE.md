# Use Case 10 — Troubleshoot Jenkins Agent Failure

## Objective

Troubleshoot a Jenkins pipeline that cannot execute because no available Jenkins node matches the requested agent label.

## Environment

- Project: 3-Tier-Architecture
- CI/CD Tool: Jenkins
- Jenkins Job: UseCase-10-Agent-Troubleshooting
- Jenkins URL: http://localhost:8080
- Operating System: macOS
- Execution Node: Built-In Node
- Configured Executors: 2

## Problem Description

The Jenkins pipeline was configured with the unavailable agent label `uc10-missing-agent`.

When Build #1 was triggered, Jenkins could not schedule the pipeline on an available node.

## Observed Error

```text
Still waiting to schedule task
'Jenkins' doesn't have label 'uc10-missing-agent'
```

The pipeline remained waiting without executing the application test stage.

## Root Cause

The pipeline required an agent label that did not match any available Jenkins node.

This was a CI/CD infrastructure scheduling issue rather than an application code failure.

## Troubleshooting Steps

1. Opened Jenkins dashboard.
2. Navigated to Manage Jenkins → Nodes.
3. Verified the Built-In Node was available.
4. Checked the node's executor and label configuration.
5. Opened Build #1 Console Output.
6. Identified the unavailable agent label.
7. Aborted the waiting build after recording the failure.
8. Corrected the pipeline's agent label.
9. Triggered a new pipeline run.

## Resolution

Updated the Jenkins pipeline configuration from:

```groovy
agent {
    label 'uc10-missing-agent'
}
```

To:

```groovy
agent {
    label 'built-in'
}
```

This allowed Jenkins to execute the pipeline on its available Built-In Node.

## Recovery Verification

Jenkins Build #3 executed successfully.

Console output:

```text
Running on Jenkins
Starting application test...
Application code is working
Test completed successfully
Finished: SUCCESS
```

The test stage contained demonstration echo commands rather than real application unit tests.

## Evidence

- [Build #1 Failure Screenshot](evidence/usecase-10/01-agent-failure.png)
- [Build #3 Success Screenshot](evidence/usecase-10/03-pipeline-success.png)
- [Build #1 Console Log](evidence/usecase-10/build-1-failure.txt)
- [Build #3 Console Log](evidence/usecase-10/build-3-success.txt)

## Prevention

- Verify Jenkins agent labels before executing jobs.
- Check agent availability and executor configuration.
- Inspect Jenkins queue messages when a job is stuck.
- Separate infrastructure failures from application failures.
- Validate the pipeline with a successful rerun after correcting configuration.

## Final Outcome

The Jenkins agent scheduling failure was reproduced, diagnosed, corrected, and verified through a successful pipeline execution.

**Use Case 10 Result: SUCCESS — Controlled Agent Scheduling Failure and Recovery.**