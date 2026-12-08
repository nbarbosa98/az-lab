# 3. Compute and storage

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-104: Deploy and manage compute resources; Implement and manage storage

## Tasks

- [ ] Linux VM Scale Set behind a Standard Load Balancer, with cloud-init and auto-shutdown
- [ ] App Service with a deployment slot and a slot swap (Standard tier, short-lived)
- [ ] Storage account with lifecycle management rules
- [ ] Key Vault (RBAC mode) read by a managed identity
- [ ] Azure SQL Database on the free offer, reached through a Private Endpoint

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `03-compute-storage.tfstate`.
