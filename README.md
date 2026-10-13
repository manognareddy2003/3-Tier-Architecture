# Use Case 7 — Automate Operations with Ansible and Vault

## Overview

This lab demonstrates repeatable server operations using Ansible
and secure secret management using HashiCorp Vault.

The implementation is built on the existing 3-Tier-Architecture
repository using a local macOS lab environment.

## Objectives

- Automate repeatable operational tasks using Ansible.
- Verify inventory and host connectivity.
- Execute an idempotent Ansible playbook.
- Validate changes using check mode.
- Securely retrieve application secrets from Vault.
- Rotate a Vault secret without exposing its value.
- Simulate an operational failure and demonstrate recovery.

## Tools Used

- Ansible
- HashiCorp Vault
- Python and hvac
- Git and GitHub
- macOS terminal

## Project Structure

```text
3-Tier-Architecture/
├── backend/
├── database/
├── frontend/
├── terraform/
├── inventory/
│   └── hosts.ini
├── playbooks/
│   ├── operations.yml
│   └── vault-secret.yml
├── evidence/
│   ├── connectivity.txt
│   ├── syntax-check.txt
│   ├── check-mode.txt
│   ├── idempotency.txt
│   ├── vault-masked.txt
│   ├── rotation-note.txt
│   └── failure-recovery.txt
└── README.md
