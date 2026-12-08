# 6. DevOps maturity

Status: planned. No Terraform yet: you write it (see [docs/plan.md](../../../docs/plan.md)).

Exam objective: AZ-400: Design and implement processes, pipelines, security and compliance

## Tasks

- [ ] Extract repeated code into versioned modules in terraform/modules
- [ ] `terraform test` for modules
- [ ] Switch checkov to hard-fail and fix the findings
- [ ] Nightly drift detection (`plan -detailed-exitcode`) that opens an issue
- [ ] Custom policy definitions and an initiative in Terraform

## Starting point

Copy `versions.tf` from `00-guardrails` and change the backend `key` to `06-devops-maturity.tfstate`.
