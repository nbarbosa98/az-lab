# 0. Guardrails

Status: **code ready**, first pipeline deployment in
[lesson 1](../../../docs/lessons/00-guardrails.md).

Deployed first, before anything that costs money. Applied locally by the subscription
Owner during setup; afterwards it changes only through PRs and `terraform-apply`.

- Monthly budget (€50) with email alerts at €10, €25, €50 actual spend and 100% forecast.
  Budgets alert; they do not stop spending.
- Azure Policy at subscription scope: allowed locations (`swedencentral`, `francecentral`, `global`), allowed
  locations for resource groups, allowed VM sizes, required tags on resource groups (5
  tags), tag inheritance from the resource group (Modify, with Tag Contributor for each
  assignment's identity).
- `rg-sandbox-sdc-01` and the agent's Reader / sandbox Contributor assignments
  (only when `AGENT_PRINCIPAL_ID` is set).

Allowed VM sizes: `Standard_B2ats_v2`, `Standard_B2als_v2`, `Standard_B2as_v2`,
`Standard_B2s_v2`, `Standard_D2s_v5`, `Standard_D2as_v5`. Sweden Central does not offer the
B-series v1 sizes (B1s, B2s) to this subscription.

Inputs from GitHub: secret `BUDGET_CONTACT_EMAILS` (required, JSON list), variable
`AGENT_PRINCIPAL_ID` (optional).

Side effects to know:
- The required-tags policy denies resource groups that Azure services create on their own
  without tags (`NetworkWatcherRG`, AKS node groups). 02-network owns its Network Watcher
  for this reason; see 05-containers for AKS.
- The subscription also has a manually created budget `standard_budget` (€25, alert at 90%)
  that Terraform does not manage.
