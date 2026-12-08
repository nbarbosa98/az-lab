# Conventions

## Naming

Pattern: `<type>-<team or workload>-<purpose?>-<region>-<nn>`, lower case, following the
[CAF abbreviations](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-abbreviations).

| Resource | Example |
| --- | --- |
| Resource group | `rg-swe-weu-01`, `rg-network-hub-weu-01` |
| Virtual network | `vnet-hub-weu-01`, `vnet-swe-weu-01` |
| Subnet | `snet-app`, `AzureBastionSubnet` (fixed name) |
| NSG | `nsg-swe-app-weu-01` |
| Storage account | `stswe<purpose>weu01` (no dashes, 3-24 chars, globally unique) |
| Key Vault | `kv-swe-weu-01` (globally unique) |
| Entra group | `grp-azlab-<team>` |

## Tags

Required on every resource group (Azure Policy denies without them) and inherited by
resources inside it.

| Tag | Values |
| --- | --- |
| `team` | `itops`, `ai`, `swe`, `sec`, `devops`, `common` |
| `env` | `lab` |
| `phase` | stack name, e.g. `02-network`, or `sandbox` |
| `owner` | `nelson` |
| `managed-by` | `terraform`, or `manual` / `agent` for sandbox experiments |

## Team model

The lab simulates an IT organisation where IT Operations runs the platform.

| Team | Subscription | `rg-common` | Own resource group | Other teams' RGs |
| --- | --- | --- | --- | --- |
| IT Ops (`itops`) | Owner (manual, via PIM if available) | Owner | Owner | Owner |
| AI (`ai`) | Reader | Contributor | Owner | Reader |
| Software Eng. (`swe`) | Reader | Contributor | Owner | Reader |
| DevOps (`devops`) | Contributor | Contributor | Owner | Contributor |
| Security (`sec`) | Contributor | Contributor | Owner | Contributor |

Note for phase 1: "Owner" on a team's own resource group lets that team grant access to
others. A tighter design gives Contributor plus a constrained RBAC Administrator role
instead. Implement the table, then write down which design you would ship and why.

## Terraform

- One stack per phase under `terraform/stacks/NN-name`, state key `NN-name.tfstate`.
- Pin providers with `~>` and commit `.terraform.lock.hcl`.
- No `*.tfvars` in git (the repo is public). Defaults live in `variables.tf`; personal
  values come from `TF_VAR_*` GitHub variables or a local, ignored `terraform.tfvars`.
- Every VM module attaches `azurerm_dev_test_global_vm_shutdown_schedule` at 19:00.
