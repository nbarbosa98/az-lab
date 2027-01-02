# Setup

One-time steps to connect this repo to your subscription. Nothing here is automated on
purpose: these steps create the identities that the automation uses.

## Prerequisites

- Terraform `1.17.x`, Azure CLI, and `az login --tenant <tenant-id>` to the lab tenant
  (the `--tenant` flag matters: without it the CLI never triggers the MFA that Azure
  Resource Manager requires, and fails with `AADSTS50076`).
- On the subscription: **Owner** (role assignments, delete lock, custom role).
- In Entra ID: **Privileged Role Administrator** or **Global Administrator** (admin consent
  for the pipeline identities' Microsoft Graph permissions).

## 1. Bootstrap (local, once)

```bash
az login --tenant <tenant-id> --use-device-code
az account set --subscription <lab-subscription-id>
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

cd terraform/bootstrap
terraform init
terraform plan -out=tfplan     # review: no subscription-scope surprises
terraform apply tfplan
terraform output
```

This creates `rg-tfstate-sdc-01`, a storage account with versioning, soft delete and a
delete lock, the custom role `Lab VM Operator`, and two app registrations with federated
credentials:

| Identity | Trusted GitHub subjects | Azure roles | Graph |
| --- | --- | --- | --- |
| `app-azlab-github-plan` | `repo:nbarbosa98/az-lab:pull_request`, `repo:nbarbosa98/az-lab:ref:refs/heads/main` | Reader (subscription), Storage Blob Data Contributor (`tfstate` container) | Group.Read.All, User.Read.All, Application.Read.All |
| `app-azlab-github-apply` | `repo:nbarbosa98/az-lab:environment:lab` | Contributor, Resource Policy Contributor, RBAC Administrator that cannot grant Owner / UAA / RBAC Admin (subscription), Storage Blob Data Contributor (`tfstate` container) | Group.Create, Group.Read.All, User.Read.All, Application.Read.All |

Why `Group.Create` and not `Group.ReadWrite.All`: with ReadWrite.All the apply identity could
add itself to any group that holds a privileged Azure role and so bypass the ABAC condition.
With Group.Create it manages only the groups it created (and owns).

### Bootstrap state

Bootstrap starts with local state, because it creates the backend. Move it into its own
container right after the first apply, so the pipeline identities (scoped to `tfstate`)
cannot read or overwrite it:

```bash
cd terraform/bootstrap
cat > backend.tf <<'HCL'
terraform {
  backend "azurerm" {
    resource_group_name = "rg-tfstate-sdc-01"
    container_name      = "tfstate-bootstrap"
    key                 = "bootstrap.tfstate"
    use_azuread_auth    = true
  }
}
HCL
terraform init -migrate-state -backend-config="storage_account_name=$(terraform output -raw TFSTATE_STORAGE_ACCOUNT)"
terraform plan   # must say: No changes
rm terraform.tfstate terraform.tfstate.backup
```

If `init` fails with 403, your new Storage Blob Data Contributor role has not propagated
yet: wait a few minutes and retry. To rebuild everything from scratch later, delete
`backend.tf` first (the backend does not exist yet at that point).

## 2. GitHub secrets and variables

Settings → Secrets and variables → Actions. The repo and its workflow logs are public, and
GitHub prints each step's environment, so identifiers go in as secrets, which it masks.
`scripts/redact.py` also removes them from plan comments and drift issues.

**Secrets** (set these first):

| Secret | Value |
| --- | --- |
| `AZURE_TENANT_ID` | bootstrap output |
| `AZURE_SUBSCRIPTION_ID` | bootstrap output |
| `BUDGET_CONTACT_EMAILS` | JSON list, e.g. `["you@example.com"]` (budget and 04-operations alerts) |
| `GROUP_MEMBERS` | Optional. JSON map of Entra object IDs per team, e.g. `{"itops":["<your-object-id>"]}` |

Dependabot pull requests cannot read Actions secrets. For plans on those, add the same
secrets under Settings → Secrets and variables → Dependabot.

**Variables** (setting the `AZURE_CLIENT_ID_*` ones switches the pipeline on):

| Variable | Value |
| --- | --- |
| `AZURE_CLIENT_ID_PLAN` | bootstrap output |
| `AZURE_CLIENT_ID_APPLY` | bootstrap output |
| `TFSTATE_STORAGE_ACCOUNT` | bootstrap output |
| `ADMIN_SSH_PUBLIC_KEY` | Optional. OpenSSH **public** key for 03-compute-storage VMs |
| `AGENT_PRINCIPAL_ID` | Optional. Object ID of a single, separate agent identity (Reader + sandbox Contributor). Leave unset when you use `/azure-setup`, which gives each MCP server its own identity and role ([agent-and-mcp.md](agent-and-mcp.md)) |

Get your own object ID with `az ad signed-in-user show --query id -o tsv`.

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

Also create the label `drift` (Issues → Labels) for the nightly drift-detection workflow.

## 5. Applying the phases

Merging to `main` runs `terraform-apply` for every changed stack, one at a time, in number
order. Each stack is a separate job that waits for your approval in `lab`, so approve them
one by one and read each job's plan output before approving the next.

Order and dependencies:

| Stack | Needs |
| --- | --- |
| 00-guardrails | bootstrap |
| 01-identity | bootstrap (custom role) |
| 02-network | 01 |
| 03-compute-storage | 01, 02 |
| 04-operations | none (optional features need 03) |
| 05-containers | 01, 04 |
| 06-devops-maturity | none |

Until the earlier stacks exist, PR plans for later stacks fail on missing data sources
(for example `rg-swe-sdc-01 not found`). That is expected on the first rollout.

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
  `00-guardrails`). Destroy in reverse order: 05 before 04, 03 before 02, 02 before 01.
- Everything: destroy stacks from the highest number down, then, in `bootstrap`, remove the
  `prevent_destroy` lifecycle blocks and the delete lock and run `terraform destroy`.
