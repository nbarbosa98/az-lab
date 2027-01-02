# Lessons: building the landing zone

A landing zone is the foundation you build before any application: guardrails, access,
network and logging. These lessons deploy it one stack at a time and explain each step.

| # | Lesson | You learn | Status |
| --- | --- | --- | --- |
| 0 | [Connect the pipeline](#lesson-0-connect-the-pipeline) | State, service principals, OIDC | To do |
| 1 | [Guardrails](00-guardrails.md) | Scopes, Azure Policy, budgets, tags | To do |
| 2 | Identity (`01-identity`) | RBAC, inheritance, custom roles | To do |
| 3 | Network (`02-network`) | CIDR, hub and spoke, peering, NSGs, private DNS | To do |
| 4 | Operations (`04-operations`) | Log Analytics, KQL, policy remediation, alerts | To do |
| 5 | Convert the network to Azure Verified Modules | Modules, state migration | Later |

## The loop

1. **Read** the stack's `main.tf` with the lesson page.
2. **Predict** what the plan will create. Write it down first.
3. **Plan:** the pull request shows the real plan. Compare.
4. **Deploy:** merge, then approve the `lab` environment.
5. **Inspect** each resource in the portal.
6. **Break and fix** something, and repair it through Terraform.
7. **Record** what surprised you.

## How Terraform works

You describe the end result, and Terraform works out the steps. Each plan compares three things:

| | What it is | Where it is stored |
| --- | --- | --- |
| Code | What you want | This repository |
| State | What Terraform remembers building | `rg-tfstate-sdc-01`, one file per stack |
| Reality | What exists now | Azure |

| Command | Does | Who runs it here |
| --- | --- | --- |
| `init` | Downloads providers and connects to the state | CI |
| `plan` | Shows a preview: `+` create, `~` change, `-` destroy, `-/+` replace | CI, on the pull request |
| `apply` | Makes the changes | CI, after you approve |

| File in a stack | Holds |
| --- | --- |
| `versions.tf` | Terraform and provider versions, where the state is stored |
| `variables.tf` | Inputs and their defaults |
| `main.tf` | The resources |
| `outputs.tf` | Results shown after an apply |
| `.terraform.lock.hcl` | Exact provider versions and checksums |

Words you will meet in the code:

| Word | Meaning |
| --- | --- |
| `resource` | One kind of thing Terraform creates and owns |
| `data` | A lookup of something that already exists |
| `variable` / `local` / `output` | Input / internal value / result |
| `for_each`, `count` | Create several copies, or none |
| `module` | A reusable package of resources |
| provider | The plugin that talks to an API (`azurerm` for Azure, `azuread` for Entra ID) |

## Lesson 0: connect the pipeline

GitHub needs an identity in Azure, and Terraform needs somewhere to keep its state. Neither can
be created by the pipeline that depends on them, so you create them once from your own
machine. This is the bootstrap. Follow [setup.md](../setup.md), sections 1 to 4, with this page
next to it.

**Predict the plan.** In `terraform/bootstrap`, `terraform plan -out=tfplan` should end with
**28 to add, 0 to change, 0 to destroy**. Find each group before you apply:

| Group | Count | Purpose |
| --- | --- | --- |
| Random suffix, resource group, storage account, 2 containers, delete lock | 6 | Protected home for Terraform state |
| Your own access to that storage | 1 | Lets you create the containers |
| 2 apps, 2 service principals, 3 OIDC trusts | 7 | The `plan` and `apply` identities, with no passwords |
| Microsoft Graph permissions | 7 | Read the directory; `apply` may also create groups |
| Azure role assignments for the two identities | 6 | `plan` reads; `apply` changes, but can never grant Owner |
| Custom role `Lab VM Operator` | 1 | Used in lesson 2 |

**If the containers fail with a 403,** your new storage role has not taken effect yet. Wait a few
minutes, then plan and apply again. Terraform continues where it stopped, because the state
records what already exists.

**Set the secrets without showing them.** Run these in `terraform/bootstrap`. The values go
straight from Terraform to GitHub:

```bash
gh secret set AZURE_TENANT_ID --repo nbarbosa98/az-lab --body "$(terraform output -raw AZURE_TENANT_ID)"
```

```bash
gh secret set AZURE_SUBSCRIPTION_ID --repo nbarbosa98/az-lab --body "$(terraform output -raw AZURE_SUBSCRIPTION_ID)"
```

Set the `AZURE_CLIENT_ID_*` variables last: they switch the pipeline on.

What to understand on the way:

- **Service principal:** an identity for software, not a person. There are two: `plan` can only
  read your Azure resources, `apply` can change them.
- **OIDC:** GitHub gives each job a short-lived signed token, and Azure trusts it only for this
  repository. There is no stored password to leak or rotate.
- **Why `apply` is limited:** Azure trusts it only for jobs in the `lab` environment, which waits
  for your approval. It also cannot grant Owner to anyone, itself included.
- **State protection:** state can hold sensitive values, and losing it means Terraform forgets
  what it owns. Hence Entra-only access, versioning, soft delete and a delete lock.

Check yourself:

1. Why can a pull request not change your Azure resources, even if its code is malicious?
2. What would happen if you deleted a stack's state file and ran a plan?

<details><summary>Answers</summary>

1. Pull request jobs can only use the `plan` identity, which is Reader on the subscription. It can
   still write to the state container (needed for state locks), so review pull requests anyway.
2. Terraform would plan to create everything again. The apply would then fail, because most of
   the names already exist.

</details>

## Azure and AWS side by side

These are the closest equivalents, not exact matches.

| Azure | AWS | Main difference |
| --- | --- | --- |
| Subscription | Account | Both are the main billing and isolation boundary |
| Management group | Organizational unit | |
| Resource group | No direct equivalent | Every Azure resource lives in exactly one, and is deleted with it |
| Entra ID | IAM Identity Center | Entra ID is a full directory, separate from Azure permissions |
| RBAC role assignment | IAM policy attachment | Azure permissions are inherited down the scopes |
| Azure Policy | SCPs and AWS Config | Azure Policy can also change or deploy resources |
| Service principal, managed identity | IAM role | |
| VNet | VPC | An Azure subnet spans all zones in the region; an AWS subnet sits in one |
| NSG | Security group and network ACL | An NSG is stateful and can also deny |
| VNet peering | VPC peering | Neither is transitive |
| Private DNS zone | Route 53 private hosted zone | |
| Log Analytics | CloudWatch Logs | Queried with KQL |
| Storage account | S3 | One account holds many containers |
