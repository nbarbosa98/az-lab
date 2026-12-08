# 1. Identity and governance

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-104: Manage Azure identities and governance

## Tasks

- [ ] Entra groups per team (itops, ai, swe, sec, devops, common) with the azuread provider
- [ ] One resource group per team plus rg-common-weu-01
- [ ] RBAC from the team model in docs/conventions.md, at subscription, resource group and resource scope
- [ ] One custom role definition
- [ ] Management groups: create by hand, then `terraform import`, and move the policy baseline to management group scope
- [ ] PIM eligible assignments if the tenant has Entra ID P2, otherwise document the design

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `01-identity.tfstate`.
