# Lab plan

## Goal

Build one realistic, multi-team Azure environment in stages, each stage adding a skill
that cloud engineering interviews test for. Everything is Terraform from day one, so the
IaC and CI/CD practice (the strongest hiring signal) runs through every phase instead of
being a late rebuild.

Track: AZ-104 first, then AZ-400. Phases 0 and 6 (pipeline, modules, testing) and phase 5
(containers) therefore go deeper than a pure administrator lab would.

## Decisions

| Topic | Decision | Why / trade-off |
| --- | --- | --- |
| Scope | Azure only | M365 is out of scope; Terraform coverage of M365 is thin |
| Subscription | One Pay-As-You-Go subscription | Real billing makes the guardrails matter |
| Region | Sweden Central only | Single region keeps cost down. West Europe was the first choice, but it rejected new resources for this subscription ("region not accepting new customers", Dec 2026) and B-series v1 VMs are not offered to it. Sweden Central keeps data in the EU; check prices in the calculator. A second region (for DR drills) can be added in phase 4 |
| Environments | One `lab` environment | dev/prod copies would double cost and mostly repeat the same skill |
| IaC | Terraform, one root module ("stack") per phase | Each phase has its own state and can be destroyed alone. Cost: cross-stack values go through `terraform_remote_state` or data sources |
| State | Azure Storage, Entra ID auth only, versioning + soft delete + delete lock | No storage keys to leak; accidental state deletion is recoverable |
| CI/CD | GitHub Actions + OIDC federated credentials | No client secrets anywhere |
| Identities | `plan` (Reader, PRs) and `apply` (Contributor + constrained RBAC admin, `lab` environment only) | A PR from a branch cannot change Azure. Apply needs your approval |
| Agent access | One service principal per MCP server (`/azure-setup`): readers, plus an `azure-resources` writer limited to listed types and an approval page per write, used only in `rg-sandbox-sdc-01` | The agent writes Terraform PRs, explores, verifies and troubleshoots; lasting changes are PRs that CI applies after approval |
| Naming / tags | CAF-style names, tags `team`, `env`, `phase`, `owner`, `managed-by` | Enforced by Azure Policy from phase 0 |
| Owner grants | Implemented as Contributor | The apply identity cannot grant Owner (ABAC condition); teams build but cannot grant access |
| Custom role | Defined in bootstrap, assigned in 01 | Role definitions need Owner; giving the pipeline `roleDefinitions/write` would let it escape the ABAC condition |
| Graph rights | `Group.Create`, not `Group.ReadWrite.All` | The pipeline manages only groups it owns, so it cannot join a privileged group |
| Azure SQL | Basic tier, not the free offer | azurerm 5.16 cannot request the free offer (needs azapi); Basic is ~€4.5/month and predictable |
| Expensive services | Boolean toggles, default off | Firewall, Bastion Basic, VMSS + LB, App Service S1, Private Endpoints, AKS, VM backup: see [cost.md](cost.md) |

## Cost guardrails

- Budget €50/month, emails at €10, €25 and €50 actual spend, plus a 100% forecast alert.
  Budgets **alert only**; they do not stop resources.
- Azure Policy allows only `swedencentral` and `francecentral` (+ `global`) and a short list of small VM sizes
  (B-series v2 and D2 v5).
- Every VM gets an auto-shutdown schedule (19:00) in its module.
- Expensive resources are deployed for a study session and then destroyed with the
  `terraform-destroy` workflow: Azure Firewall, VPN gateway, AKS, App Service Standard
  plans, Bastion Basic/Standard. Use Bastion Developer where it is enough.
- Each phase lives in its own resource groups so it can be removed in one step.

Prices change; check the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/)
before deploying anything billed per hour.

## Phases

### 0. Guardrails (`00-guardrails`)
- Monthly budget and alerts.
- Policy: allowed locations, allowed locations for resource groups, allowed VM sizes,
  required tags on resource groups, tag inheritance from resource group.
- `rg-sandbox-sdc-01` and the agent's role assignments.

### 1. Identity and governance (`01-identity`)
- Entra security groups per team: `itops`, `ai`, `swe`, `sec`, `devops`, `common`.
- One resource group per team plus `rg-common-sdc-01`.
- RBAC from the team model in [conventions.md](conventions.md#team-model), at subscription,
  resource-group and resource scope. One custom role.
- Management groups (`mg-azlab` → `platform`, `landing-zones`, `sandbox`) and move the
  policy baseline there. Creating management groups needs tenant-level rights: do this
  part by hand first, then import it into Terraform (a good `terraform import` exercise).
- PIM eligible assignments if your tenant has Entra ID P2; otherwise document the design.
- Owner assignments are deliberately **not** in Terraform: the apply identity cannot grant
  Owner, User Access Administrator or RBAC Administrator.

### 2. Networking (`02-network`)
- Hub VNet and two spokes (e.g. `swe`, `ai`), peering, NSGs and VNet flow logs (NSG flow logs are being retired).
- Private DNS zones linked to the hub.
- Bastion (Developer SKU if offered in Sweden Central), Azure Firewall Basic with a route table, deployed and
  destroyed in one session.
- Private Endpoints for storage and SQL from phase 3.

### 3. Compute and storage (`03-compute-storage`)
- Linux VM Scale Set behind a Standard Load Balancer, auto-shutdown, cloud-init.
- App Service with a deployment slot and slot swap (slots need Standard tier: short-lived).
- Storage account with lifecycle rules; Key Vault (RBAC mode) read by a managed identity.
- Azure SQL Database, Basic tier (the free offer needs the azapi provider).

### 4. Operations (`04-operations`)
- Central Log Analytics workspace, diagnostic settings via policy (`DeployIfNotExists`).
- KQL queries saved in the repo, metric and log alerts, action group.
- Recovery Services vault, VM backup and a restore test.
- Break-and-fix drills: NSG rule blocks traffic, Key Vault access removed, VM stopped by
  shutdown schedule. Write each up as a short incident note.

### 5. Containers (`05-containers`)
- Azure Container Registry (Basic), Container Apps (consumption plan).
- A sample app built and pushed by GitHub Actions with OIDC.
- AKS free tier with a small node pool, then destroyed.

### 6. DevOps maturity (`06-devops-maturity`)
- Extract repeated code into versioned modules under `terraform/modules`.
- `terraform test` for modules; checkov switched to hard-fail.
- Scheduled drift detection (nightly `plan -detailed-exitcode`) that opens an issue.
- Policy as code: custom policy definitions and initiatives in Terraform.

## Working method

1. Read the phase issue and the docs for the service.
2. Build it by hand in the portal or CLI once if it is new to you.
3. Write the Terraform yourself, or with `/azure-lab`; use the agent to review, explain errors, verify and troubleshoot.
4. Open a PR, read the plan comment, merge, approve the apply.
5. Update the diagram and the phase README with what you learnt.
