# Use Case 10 — Troubleshoot Jenkins Agent Failure

## Overview

This use case demonstrates how to troubleshoot and recover a Jenkins CI/CD pipeline that cannot execute because of an unavailable agent label.

The implementation uses the existing 3-Tier-Architecture project and a dedicated Jenkins troubleshooting pipeline.

## Objectives

- Identify Jenkins agent scheduling failures.
- Verify Jenkins node availability and executor configuration.
- Reproduce a controlled agent-label mismatch.
- Diagnose the failure through Jenkins Console Output.
- Correct the agent configuration.
- Rerun the pipeline and verify successful execution.
- Document the root cause, recovery, and prevention measures.

## Tools Used

- Git and GitHub
- Jenkins
- Jenkins Built-In Node
- macOS
- VS Code

## Implementation

### Step 1 — Verify Jenkins Nodes

Opened **Manage Jenkins → Nodes** and inspected the Built-In Node.

Verified that the node was online with two configured executors.

### Step 2 — Create a Troubleshooting Pipeline

Created a separate Jenkins job:

`UseCase-10-Agent-Troubleshooting`

### Step 3 — Simulate Agent Failure

Configured an unavailable agent label:

```groovy
agent {
    label 'uc10-missing-agent'
}
```

Triggered Build #1 and observed the pipeline waiting for an available agent.

### Step 4 — Investigate the Failure

Jenkins Console Output showed:

```text
Still waiting to schedule task
'Jenkins' doesn't have label 'uc10-missing-agent'
```

The pipeline could not reach the test stage because no node matched the requested agent label.

### Step 5 — Correct the Agent Configuration

Updated the agent configuration to:

```groovy
agent {
    label 'built-in'
}
```

This allowed the pipeline to run on the available Built-In Node.

### Step 6 — Verify Recovery

Triggered Jenkins Build #3.

The console output confirmed:

```text
Running on Jenkins
Starting application test...
Application code is working
Test completed successfully
Finished: SUCCESS
```

The test stage used demonstration echo commands rather than real application unit tests.

## Failure and Recovery Evidence

### Agent Scheduling Failure — Build #1

![Jenkins Agent Failure](evidence/usecase-10/01-agent-failure.png)

### Successful Pipeline — Build #3

![Jenkins Pipeline Success](evidence/usecase-10/03-pipeline-success.png)

## Console Logs

- [Build #1 Failure Log](evidence/usecase-10/build-1-failure.txt)
- [Build #3 Success Log](evidence/usecase-10/build-3-success.txt)

## Root Cause

The Jenkins pipeline specified an unavailable agent label, preventing the scheduler from assigning the job to an eligible node.

This was an infrastructure scheduling problem, not an application code defect.

## Resolution and Prevention

- Corrected the Jenkins agent label to `built-in`.
- Verified that an eligible node could execute the pipeline.
- Confirmed successful execution after correcting the configuration.
- Recommended validating agent labels, node availability, and executor capacity before troubleshooting application code.

## Detailed Documentation

[View Complete Use Case 10 Evidence](USE_CASE_10_EVIDENCE.md)

## Final Outcome

**Use Case 10 — SUCCESS**

The controlled Jenkins agent scheduling failure was reproduced, diagnosed, corrected, and verified through a successful pipeline execution.