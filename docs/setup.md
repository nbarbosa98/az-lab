# Setup

One-time steps to connect this repo to your subscription. Nothing here is automated on
purpose: these steps create the identities that the automation uses.

## Prerequisites

- Terraform `1.17.x`, Azure CLI, and `az login` to the lab tenant.
- On the subscription: **Owner** (to create role assignments and the delete lock).
- In Entra ID: **Privileged Role Administrator** or **Global Administrator** (to grant
  the Microsoft Graph permissions used by the pipeline identities).

## 1. Bootstrap (local, once)

```bash
az login --tenant <tenant-id>
az account set --subscription <lab-subscription-id>
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

cd terraform/bootstrap
terraform init
terraform apply
terraform output
```

This creates `rg-tfstate-weu-01`, a storage account with versioning, soft delete and a
delete lock, and two app registrations with federated credentials:

| Identity | Trusted GitHub subject | Azure roles |
| --- | --- | --- |
| `app-azlab-github-plan` | `repo:nbarbosa98/az-lab:pull_request` | Reader (subscription), Storage Blob Data Contributor (state) |
| `app-azlab-github-apply` | `repo:nbarbosa98/az-lab:environment:lab` | Contributor, Resource Policy Contributor, RBAC Administrator that cannot grant Owner / UAA / RBAC Admin, Storage Blob Data Contributor (state) |

The bootstrap state stays local in `terraform/bootstrap/terraform.tfstate` (ignored by
git). Keep a private backup of it, or migrate it into the new backend by adding a
`backend "azurerm"` block with key `bootstrap.tfstate` and running
`terraform init -migrate-state`.

## 2. GitHub repository variables

Settings → Secrets and variables → Actions → **Variables** (none of these are secrets):

| Variable | Value |
| --- | --- |
| `AZURE_TENANT_ID` | bootstrap output |
| `AZURE_SUBSCRIPTION_ID` | bootstrap output |
| `AZURE_CLIENT_ID_PLAN` | bootstrap output |
| `AZURE_CLIENT_ID_APPLY` | bootstrap output |
| `TFSTATE_STORAGE_ACCOUNT` | bootstrap output |
| `BUDGET_CONTACT_EMAILS` | JSON list, e.g. `["you@example.com"]` |
| `AGENT_PRINCIPAL_ID` | object ID of the agent's identity (optional; leave unset until you have one) |

## 3. GitHub environment `lab`

Settings → Environments → New environment `lab`:
- Required reviewers: yourself.
- Deployment branches: `main` only.

The apply identity's federated credential only trusts jobs in this environment, so no
apply can run without your approval.

## 4. Branch protection (public repo)

Settings → Branches → add a rule (or ruleset) for `main`:
- Require a pull request before merging.
- Require status checks: `fmt, tflint, checkov`, and `plan 00-guardrails` once it has run.
- Block force pushes and deletions.

## 5. First run

Open a PR that changes something small in `terraform/stacks/00-guardrails`, check the plan
comment, merge, and approve the `lab` deployment.

## Running a stack locally

```bash
cd terraform/stacks/00-guardrails
terraform init -backend-config="storage_account_name=<TFSTATE_STORAGE_ACCOUNT>"
TF_VAR_budget_contact_emails='["you@example.com"]' terraform plan
```

Your user needs **Storage Blob Data Contributor** on the state storage account; the
bootstrap grants it to whoever ran it.

## Teardown

- One phase: run the `terraform-destroy` workflow with the stack name (not allowed for
  `00-guardrails`).
- Everything: destroy stacks from the highest number down, then, in `bootstrap`, remove the
  `prevent_destroy` lifecycle blocks and the delete lock and run `terraform destroy`.
