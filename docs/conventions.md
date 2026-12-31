# Conventions

## Naming

Pattern: `<type>-<team or workload>-<purpose?>-<region>-<nn>`, lower case, following the
[CAF abbreviations](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-abbreviations).

| Resource | Example |
| --- | --- |
| Resource group | `rg-swe-sdc-01`, `rg-network-hub-sdc-01` |
| Virtual network | `vnet-hub-sdc-01`, `vnet-swe-sdc-01` |
| Subnet | `snet-app`, `AzureBastionSubnet` (fixed name) |
| NSG | `nsg-swe-app-sdc-01` |
| Storage account | `stswe<purpose>sdc01` (no dashes, 3-24 chars, globally unique) |
| Key Vault | `kv-swe-sdc-01` (globally unique) |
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

As implemented in 01-identity: every "Owner" cell is **Contributor**, because the apply
identity cannot grant Owner (ABAC condition in bootstrap). Teams can build in their resource
groups but cannot grant access to others, which is the tighter design. IT Ops' subscription
Owner stays a manual (ideally PIM-eligible) assignment. Details in
[01-identity/README.md](../terraform/stacks/01-identity/README.md).

## Terraform

- One stack per phase under `terraform/stacks/NN-name`, state key `NN-name.tfstate`.
- Pin providers with `~>` and commit `.terraform.lock.hcl`.
- No `*.tfvars` in git (the repo is public). Defaults live in `variables.tf`; personal
  values come from `TF_VAR_*` GitHub secrets and variables or a local, ignored `terraform.tfvars`.
- Every VM uses `terraform/modules/linux-vm`, which attaches `azurerm_dev_test_global_vm_shutdown_schedule`
  at 19:00. Scale sets cannot use it: they scale to 0 at 19:00 with an autoscale profile.
- Expensive resources sit behind `enable_*` variables that default to `false`.
- Session-only exceptions to a lint rule use an inline `# tflint-ignore: <rule> # <reason>`.
