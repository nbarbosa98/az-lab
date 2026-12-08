# 4. Operations

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-104: Monitor and maintain Azure resources

## Tasks

- [ ] Central Log Analytics workspace, diagnostic settings via a DeployIfNotExists policy
- [ ] Saved KQL queries in docs/kql/
- [ ] Metric and log alerts with an action group
- [ ] Recovery Services vault, VM backup and a restore test
- [ ] Break-and-fix drills, each written up as a short incident note

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `04-operations.tfstate`.
