# az-lab

A hands-on Azure lab, built entirely with **Terraform** and deployed through
**GitHub Actions with OIDC** (no stored cloud secrets). It models a small IT
organisation with several teams sharing one Azure subscription, and grows in
phases from cost guardrails to containers.

Target path: **AZ-104 (Azure Administrator) → AZ-400 (DevOps Engineer)**.

| | |
| --- | --- |
| Cloud | Azure only, one Pay-As-You-Go subscription |
| Region | Sweden Central (`swedencentral`, short code `sdc`) |
| IaC | Terraform `~> 1.17`, azurerm `~> 5.16`, azuread `~> 3.10` |
| State | Azure Storage, Entra ID auth, one state file per stack |
| CI/CD | PR: fmt, tflint, checkov, plan comment. Main: apply after manual approval |
| Budget | €50/month with alerts at €10, €25, €50 and a forecast alert. Defaults cost ~€15/month: see [docs/cost.md](docs/cost.md) |

## Phases

| # | Stack | What you learn | Status |
| --- | --- | --- | --- |
| 0 | [`00-guardrails`](terraform/stacks/00-guardrails) | Budgets, Azure Policy (regions, tags, VM sizes), sandbox for the agent | Code ready |
| 1 | [`01-identity`](terraform/stacks/01-identity) | Entra groups per team, RBAC at several scopes, custom role, management groups (optional), PIM design | Code ready |
| 2 | [`02-network`](terraform/stacks/02-network) | Hub-and-spoke, NSGs, VNet flow logs, private DNS, Bastion and Firewall (session toggles) | Code ready |
| 3 | [`03-compute-storage`](terraform/stacks/03-compute-storage) | VMSS + Load Balancer, App Service + slots, Storage lifecycle, Key Vault + managed identity, Azure SQL, Private Endpoints | Code ready |
| 4 | [`04-operations`](terraform/stacks/04-operations) | Log Analytics + KQL, DINE diagnostics policies, alerts, Backup, [break-and-fix drills](docs/drills) | Code ready |
| 5 | [`05-containers`](terraform/stacks/05-containers) | ACR, Container Apps, app CI/CD with OIDC, AKS (session toggle) | Code ready |
| 6 | [`06-devops-maturity`](terraform/stacks/06-devops-maturity) | Versioned module + `terraform test`, nightly drift detection, custom policy initiative | Code ready |

"Code ready" means validated (`fmt`, `validate`, `tflint`, mocked plans) but not yet applied.
Live status is in each stack's README.

The full plan, with the reasoning behind each decision, is in [docs/plan.md](docs/plan.md).

## Repository layout

```
terraform/
  bootstrap/            one-off, run locally: state storage + GitHub OIDC identities
  stacks/NN-<phase>/    one root module and one state file per phase
  modules/              reusable modules shared by stacks
.github/workflows/      terraform-ci (PR), terraform-apply (main), terraform-destroy (manual),
                        drift-detection (nightly), app-build (apps/hello -> ACR -> Container Apps)
apps/hello/             sample container app for phase 5
scripts/                helper scripts used by the workflows
docs/                   plan, setup, cost, conventions, architecture, agent rules, drills
```

## Getting started

Follow [docs/setup.md](docs/setup.md): run the bootstrap once, copy its outputs into
GitHub secrets and variables, create the `lab` environment, then open a PR that touches
`00-guardrails` to see the pipeline work end to end. Then prove the agent and guardrails
with [docs/agent-smoke-test.md](docs/agent-smoke-test.md).

## How the agent fits in

Claude Code with the **azure-orchestrator** and the **azure-\*** MCP servers from
[claude-ecosystem](https://github.com/nbarbosa98/claude-ecosystem) does the lab work: `/azure-lab`
writes Terraform and opens the pull request (CI plans, you approve the apply), the servers read
the subscription to discover and verify, and `/azure-orchestrate` prototypes in
`rg-sandbox-sdc-01`. The agent never applies, merges or approves. Setup is five steps:
[docs/agent-and-mcp.md](docs/agent-and-mcp.md).
